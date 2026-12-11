# Splits a Bash or PowerShell command line into segments (one per simple command): tokens, redirects
# and heredoc body. Respects quotes, $( ) substitutions, here-strings and heredocs.
# Dot-source this file, then call Get-CommandSegments.

class CommandScanner {
    static [string] $WhitespacePattern = '\s'
    static [string] $FdPrefixPattern = '^(\d+|\*|&)$'
    static [string] $DelimiterEndPattern = '[\s;|&<>()]'
    static [string] $BashEscapable = ' ;|&<>()$"''\`#'
    static [string] $BashDoubleQuoteEscapable = '$`"\'
    static [string] $SingleQuote = "'"
    static [string] $DoubleQuote = '"'
    static [string] $Backtick = '`'
    static [string] $LineFeed = "`n"
    static [string] $CarriageReturn = "`r"

    [string]$Text
    [int]$Pos
    [bool]$IsPowerShell
    [bool]$StopAtCloseParen
    [System.Collections.Generic.List[hashtable]]$Segments
    [hashtable]$Segment
    [System.Text.StringBuilder]$Word
    [bool]$InWord
    [bool]$RedirectPending
    [bool]$RedirectIsDup
    [System.Collections.Generic.List[hashtable]]$PendingHeredocs

    CommandScanner([string]$text, [int]$pos, [bool]$isPowerShell, [bool]$stopAtCloseParen) {
        $this.Text = $text
        $this.Pos = $pos
        $this.IsPowerShell = $isPowerShell
        $this.StopAtCloseParen = $stopAtCloseParen
        $this.Segments = [System.Collections.Generic.List[hashtable]]::new()
        $this.Word = [System.Text.StringBuilder]::new()
        $this.PendingHeredocs = [System.Collections.Generic.List[hashtable]]::new()
        $this.StartSegment()
    }

    [System.Collections.Generic.List[hashtable]] Scan() {
        while ($this.Pos -lt $this.Text.Length) {
            if ($this.ScanNext()) {
                break
            }
        }

        $this.EndWord()

        return $this.Segments
    }

    # Returns $true when the closing paren of a substitution was reached.
    [bool] ScanNext() {
        $c = $this.PeekChar(0)

        if ($c -eq ')') {
            $this.EndWord()
            $this.Pos++

            return $this.StopAtCloseParen
        }

        if ($this.TryScanQuoted($c) -or $this.TryScanSubstitution($c) -or $this.TryScanOperator($c) -or $this.TryScanEscape($c)) {
            return $false
        }

        if ($c -match [CommandScanner]::WhitespacePattern) {
            $this.EndWord()
            $this.Pos++

            return $false
        }

        $this.AppendCurrent()

        return $false
    }

    [bool] TryScanQuoted([string]$c) {
        if ($c -eq [CommandScanner]::SingleQuote) {
            $this.ReadSingleQuoted()

            return $true
        }

        if ($c -eq [CommandScanner]::DoubleQuote) {
            $this.ReadDoubleQuoted()

            return $true
        }

        return $c -eq '@' -and $this.IsPowerShell -and -not $this.InWord -and $this.TryReadHereString()
    }

    [bool] TryScanSubstitution([string]$c) {
        $openLength = 0

        if ($c -eq '(') {
            $openLength = 1
        }
        elseif ($c -eq '$' -and $this.PeekChar(1) -eq '(') {
            $openLength = 2
        }

        if ($openLength -eq 0) {
            return $false
        }

        if (-not $this.IsPowerShell -and $this.PeekChar($openLength) -eq '(') {
            $this.SkipArithmetic($openLength)

            return $true
        }

        $this.ReadSubstitution($openLength, $false)

        return $true
    }

    [bool] TryScanOperator([string]$c) {
        if ($c -eq '>') { $this.StartRedirect(); return $true }
        if ($c -eq '<') { $this.ReadInputOperator(); return $true }

        if ($c -eq '&' -and $this.PeekChar(1) -eq '>') {
            $this.EndWord()
            $this.Pos++
            $this.StartRedirect()

            return $true
        }

        if ($c -eq ';' -or $c -eq '|' -or $c -eq '&') { $this.ReadSeparator($c); return $true }
        if ($c -eq [CommandScanner]::LineFeed) { $this.ReadNewline(); return $true }

        return $false
    }

    [bool] TryScanEscape([string]$c) {
        if ($c -eq '`') { $this.ReadBacktick(); return $true }
        if ($c -eq '\') { $this.ReadBackslash(); return $true }
        if ($c -eq '#' -and -not $this.InWord) { $this.SkipComment(); return $true }

        if ($this.IsPowerShell -and ($c -eq '{' -or $c -eq '}')) {
            $this.EndSegment()
            $this.Pos++

            return $true
        }

        return $false
    }

    [string] PeekChar([int]$offset) {
        $index = $this.Pos + $offset

        if ($index -ge $this.Text.Length) {
            return ''
        }

        return [string]$this.Text[$index]
    }

    [void] AppendCurrent() {
        [void]$this.Word.Append($this.Text[$this.Pos])
        $this.InWord = $true
        $this.Pos++
    }

    [void] StartSegment() {
        $this.Segment = @{
            Tokens    = [System.Collections.Generic.List[string]]::new()
            Redirects = [System.Collections.Generic.List[hashtable]]::new()
            Heredoc   = ''
        }
        $this.Segments.Add($this.Segment)
    }

    [void] EndWord() {
        if (-not $this.InWord) {
            return
        }

        $finished = $this.Word.ToString()
        [void]$this.Word.Clear()
        $this.InWord = $false

        if ($this.RedirectPending) {
            $this.Segment.Redirects.Add(@{ Target = $finished; IsDup = $this.RedirectIsDup })
            $this.RedirectPending = $false

            return
        }

        $this.Segment.Tokens.Add($finished)
    }

    [void] EndSegment() {
        $this.EndWord()
        $this.RedirectPending = $false
        $this.StartSegment()
    }

    [void] ReadSingleQuoted() {
        $this.InWord = $true
        $this.Pos++

        while ($this.Pos -lt $this.Text.Length) {
            $c = $this.PeekChar(0)
            $this.Pos++

            if ($c -eq [CommandScanner]::SingleQuote) {
                return
            }

            [void]$this.Word.Append($c)
        }
    }

    [void] ReadDoubleQuoted() {
        $this.InWord = $true
        $this.Pos++

        while ($this.Pos -lt $this.Text.Length) {
            $c = $this.PeekChar(0)

            if ($this.ReadEscapeInQuotes($c)) {
                continue
            }

            if ($c -eq [CommandScanner]::DoubleQuote) {
                $this.Pos++

                return
            }

            if ($c -eq '$' -and $this.PeekChar(1) -eq '(') {
                $this.ReadSubstitution(2, $true)
                continue
            }

            if ($c -eq [CommandScanner]::Backtick -and -not $this.IsPowerShell) {
                $this.ReadBacktickInQuotes()
                continue
            }

            $this.AppendCurrent()
        }
    }

    # Bash `cmd` inside double quotes: scanned like $( ).
    [void] ReadBacktickInQuotes() {
        $end = $this.Text.IndexOf([CommandScanner]::Backtick, $this.Pos + 1)

        if ($end -lt 0) {
            $this.AppendCurrent()

            return
        }

        $inner = [CommandScanner]::new($this.Text.Substring($this.Pos + 1, $end - $this.Pos - 1), 0, $false, $false)
        $this.Segments.AddRange($inner.Scan())
        $this.Pos = $end + 1
    }

    # Escapes inside double quotes: bash \" \\ \$ \`, PowerShell `x and "".
    [bool] ReadEscapeInQuotes([string]$c) {
        $next = $this.PeekChar(1)
        $isEscape = $false

        if ($this.IsPowerShell) {
            $isEscape = ($c -eq '`' -and $next -ne '') -or ($c -eq [CommandScanner]::DoubleQuote -and $next -eq [CommandScanner]::DoubleQuote)
        }
        else {
            $isEscape = $c -eq '\' -and $next -ne '' -and [CommandScanner]::BashDoubleQuoteEscapable.Contains($next)
        }

        if ($isEscape) {
            $this.Pos++
            $this.AppendCurrent()
        }

        return $isEscape
    }

    # PowerShell here-string @' ... '@ or @" ... "@.
    [bool] TryReadHereString() {
        $quote = $this.PeekChar(1)

        if ($quote -ne [CommandScanner]::SingleQuote -and $quote -ne [CommandScanner]::DoubleQuote) {
            return $false
        }

        $bodyStart = $this.Text.IndexOf([CommandScanner]::LineFeed, $this.Pos)

        if ($bodyStart -lt 0 -or $this.Text.Substring($this.Pos + 2, $bodyStart - $this.Pos - 2).Trim() -ne '') {
            return $false
        }

        $this.InWord = $true
        $end = $this.Text.IndexOf("`n$quote@", $bodyStart)

        if ($end -lt 0) {
            $this.Pos = $this.Text.Length

            return $true
        }

        [void]$this.Word.Append($this.Text.Substring($bodyStart + 1, $end - $bodyStart - 1))
        $this.Pos = $end + 3

        return $true
    }

    [void] ReadSubstitution([int]$openLength, [bool]$keepWord) {
        if (-not $keepWord) {
            $this.EndWord()
        }

        $this.Pos += $openLength
        $inner = [CommandScanner]::new($this.Text, $this.Pos, $this.IsPowerShell, $true)
        $found = $inner.Scan()
        $this.Pos = $inner.Pos
        $this.Segments.AddRange($found)
    }

    # Bash (( a > b )) and $(( a > b )): skipped, so ">" is not taken for a redirect.
    [void] SkipArithmetic([int]$openLength) {
        $this.Pos += $openLength
        $depth = 0

        while ($this.Pos -lt $this.Text.Length) {
            $c = $this.PeekChar(0)
            $this.Pos++

            if ($c -eq '(') {
                $depth++
            }
            elseif ($c -eq ')') {
                $depth--
            }

            if ($depth -lt 0) {
                return
            }
        }
    }

    # Bash: backtick substitution boundary. PowerShell: escape character.
    [void] ReadBacktick() {
        if (-not $this.IsPowerShell) {
            $this.EndSegment()
            $this.Pos++

            return
        }

        $this.Pos++

        if ($this.PeekChar(0) -eq [CommandScanner]::CarriageReturn -or $this.PeekChar(0) -eq [CommandScanner]::LineFeed) {
            $this.SkipLineBreak()
        }
        elseif ($this.Pos -lt $this.Text.Length) {
            $this.AppendCurrent()
        }
    }

    # Bash: backslash escapes the next special char or continues the line. PowerShell: plain char.
    [void] ReadBackslash() {
        $next = $this.PeekChar(1)

        if (-not $this.IsPowerShell -and ($next -eq [CommandScanner]::CarriageReturn -or $next -eq [CommandScanner]::LineFeed)) {
            $this.Pos++
            $this.SkipLineBreak()

            return
        }

        if (-not $this.IsPowerShell -and $next -ne '' -and [CommandScanner]::BashEscapable.Contains($next)) {
            $this.Pos++
        }

        $this.AppendCurrent()
    }

    [void] SkipLineBreak() {
        if ($this.PeekChar(0) -eq [CommandScanner]::CarriageReturn) {
            $this.Pos++
        }

        if ($this.PeekChar(0) -eq [CommandScanner]::LineFeed) {
            $this.Pos++
        }
    }

    [void] SkipComment() {
        while ($this.Pos -lt $this.Text.Length -and $this.PeekChar(0) -ne [CommandScanner]::LineFeed) {
            $this.Pos++
        }
    }

    [void] ReadSeparator([string]$c) {
        $this.EndSegment()
        $this.Pos++

        if (($c -eq '|' -or $c -eq '&') -and $this.PeekChar(0) -eq $c) {
            $this.Pos++
        }
    }

    [void] ReadNewline() {
        $this.EndSegment()
        $this.Pos++
        $this.SkipHeredocBodies()
    }

    # Redirect operator: [fd]> >> >| >& &>. The next word becomes the redirect target.
    [void] StartRedirect() {
        if ($this.InWord -and $this.Word.ToString() -match [CommandScanner]::FdPrefixPattern) {
            [void]$this.Word.Clear()
            $this.InWord = $false
        }
        else {
            $this.EndWord()
        }

        $this.Pos++
        $this.RedirectIsDup = $false

        if ($this.PeekChar(0) -eq '>') {
            $this.Pos++
        }

        if ($this.PeekChar(0) -eq '|') {
            $this.Pos++
        }

        if ($this.PeekChar(0) -eq '&') {
            $this.Pos++
            $this.RedirectIsDup = $true
        }

        $this.RedirectPending = $true
    }

    # Input operator: < file, << heredoc, <<< here-string.
    [void] ReadInputOperator() {
        $this.EndWord()

        if ($this.PeekChar(1) -ne '<') {
            $this.Pos++

            return
        }

        if ($this.PeekChar(2) -eq '<') {
            $this.Pos += 3

            return
        }

        $this.Pos += 2
        $this.StartHeredoc()
    }

    [void] StartHeredoc() {
        $stripTabs = $this.PeekChar(0) -eq '-'

        if ($stripTabs) {
            $this.Pos++
        }

        while ($this.PeekChar(0) -eq ' ' -or $this.PeekChar(0) -eq "`t") {
            $this.Pos++
        }

        $delimiter = $this.ReadDelimiter()

        if ($delimiter -ne '') {
            $this.PendingHeredocs.Add(@{ Delimiter = $delimiter; StripTabs = $stripTabs; Segment = $this.Segment })
        }
    }

    [string] ReadDelimiter() {
        $quote = $this.PeekChar(0)
        $isQuoted = $quote -eq [CommandScanner]::SingleQuote -or $quote -eq [CommandScanner]::DoubleQuote
        $builder = [System.Text.StringBuilder]::new()

        if ($isQuoted) {
            $this.Pos++
        }

        while ($this.Pos -lt $this.Text.Length -and $this.IsDelimiterChar($isQuoted, $quote)) {
            [void]$builder.Append($this.PeekChar(0))
            $this.Pos++
        }

        if ($isQuoted) {
            $this.Pos++
        }

        return $builder.ToString().Replace('\', '')
    }

    [bool] IsDelimiterChar([bool]$isQuoted, [string]$quote) {
        if ($isQuoted) {
            return $this.PeekChar(0) -ne $quote
        }

        return $this.PeekChar(0) -notmatch [CommandScanner]::DelimiterEndPattern
    }

    [void] SkipHeredocBodies() {
        foreach ($pending in $this.PendingHeredocs) {
            $pending.Segment.Heredoc += $this.ReadHeredocBody($pending)
        }

        $this.PendingHeredocs.Clear()
    }

    [string] ReadHeredocBody([hashtable]$pending) {
        $lines = [System.Collections.Generic.List[string]]::new()

        while ($this.Pos -lt $this.Text.Length) {
            $line = $this.ReadLine()

            if ($pending.StripTabs) {
                $line = $line.TrimStart("`t")
            }

            if ($line -ceq $pending.Delimiter) {
                break
            }

            $lines.Add($line)
        }

        return ($lines -join [CommandScanner]::LineFeed)
    }

    [string] ReadLine() {
        $eol = $this.Text.IndexOf([CommandScanner]::LineFeed, $this.Pos)

        if ($eol -lt 0) {
            $eol = $this.Text.Length
        }

        $line = $this.Text.Substring($this.Pos, $eol - $this.Pos).TrimEnd([CommandScanner]::CarriageReturn)
        $this.Pos = [Math]::Min($eol + 1, $this.Text.Length)

        return $line
    }
}

function Get-CommandSegments([string]$command, [bool]$isPs) {
    $scanner = [CommandScanner]::new($command, 0, $isPs, $false)

    return $scanner.Scan()
}
