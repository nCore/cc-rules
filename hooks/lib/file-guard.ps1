# Guard: blocks recursive file search (find, rg, tree, grep -r, ls -R, dir /s,
# Get-ChildItem -Recurse) and writing files from the shell (redirects, sed -i, tee, Set-Content,
# [IO.File]::Write* ...). The command line is split by command-scanner.ps1.
# Dot-sourced by pretooluse-shell.ps1; entry point is Get-FileGuardMessage.
# Known limits: "case ... find", watch "find .", [[ a > b ]], python open(...) false positives,
# scripts run from files (python x.py), dir /s only as a separate switch, PowerShell
# assignments with array types or without spaces ([string[]]$x = ..., $x=gci -r).
# Error handling (exceptions allow the command) lives in pretooluse-shell.ps1.

. (Join-Path $PSScriptRoot 'command-scanner.ps1')

$MaxNestingDepth = 3
$SearchHint = 'To search files and content use the Glob and Grep tools (git-and-commands.md).'
$WriteHint = 'Write and change files only with the Write and Edit tools (git-and-commands.md). The only allowed heredoc is a commit message.'

# Wrappers: the real command follows (after their flags, numbers and signal names).
$WrapperCommands = @('&', 'command', 'builtin', 'exec', 'time', 'sudo', 'nohup', 'xargs', 'env', 'nice', 'call', 'timeout', 'stdbuf', 'watch', '!', '{', 'then', 'do', 'else', 'if', 'elif', 'while', 'until')
$WrapperValueFlags = @{ 'xargs' = '^-[IdnLPEsa]$'; 'env' = '^-[uSC]$'; 'sudo' = '^-[ugCphRDT]$'; 'nice' = '^-n$'; 'watch' = '^-[ndw]$'; 'timeout' = '^-[sk]$' }
$WrapperArgPattern = '^(-.*|\d+(\.\d+)?[smhd]?|KILL|TERM|INT|HUP|SIG\w+)$'
$EnvAssignmentPattern = '^\w+='
$VariablePattern = '^(\[[^\]]+\])*\$[\w:]+$'
$AssignmentWithEqualsPattern = '^(\[[^\]]+\])*\$[\w:]+[+\-*/]?=$'
$AssignmentOperatorPattern = '^[+\-*/]?=$'
$CommandLookupFlag = '^-[vV]$'

$PlainSearchCommands = @{ 'find' = 'find'; 'rg' = 'rg'; 'tree' = 'tree' }
$GrepCommands = @('grep', 'egrep', 'fgrep')
$ListCommands = @('ls', 'dir')
$PsListCommands = @('gci', 'get-childitem')
$SedCommands = @('sed', 'gsed')
$AlwaysWriteCommands = @('set-content', 'out-file', 'add-content', 'export-csv', 'export-clixml')
$PsAliasWriteCommands = @('sc', 'ac')
$NewItemCommands = @('new-item', 'ni')
$InterpreterCommands = @('node', 'nodejs', 'python', 'python3', 'py', 'bun', 'deno')

# Shells that run code from an argument or a heredoc: how to find that code.
$PosixShell = @{ Flag = '^-[a-zA-Z]*c$'; JoinRest = $false; IsPs = $false }
$PsShell = @{ Flag = '^-c(o|om|omm|omma|omman|ommand)?$'; JoinRest = $true; IsPs = $true }
$NestedShells = @{ 'bash' = $PosixShell; 'sh' = $PosixShell; 'zsh' = $PosixShell; 'pwsh' = $PsShell; 'powershell' = $PsShell; 'cmd' = @{ Flag = '^/[ck]$'; JoinRest = $true; IsPs = $false } }

# Flags (regex) that decide a verdict.
$GrepRecursiveFlag = '^(-[a-zA-Z]*[rR][a-zA-Z]*|--recursive|--dereference-recursive)$'
$GrepValueFlag = '^(-[a-zA-Z]*[ef]|--regexp|--file)$'
$LsRecursiveFlag = '^(-[a-zA-Z]*R[a-zA-Z]*|--recursive)$'
$PsRecurseFlag = '^-r(e|ec|ecu|ecur|ecurs|ecurse)?(:.*)?$'
$PsDepthFlag = '^-de(p|pt|pth)?(:.*)?$'
$WindowsRecurseSwitch = '^/s$'
$SedInPlaceFlag = '^(-[nEerszu]*i.*|--in-place.*)$'
$PerlInPlaceFlag = '^-[plnasw]*i'
$NewItemValueFlag = '^-va(l|lu|lue)?(:.*)?$'
$TeeVariableFlag = '^-va(r|ri|ria|riab|riabl|riable)?(:.*)?$'
$InlineCodeFlag = '^(-e|-c|-p|--eval|--command|-)$'

# Inline code that writes a file: node fs.*, python open(..., 'w') / mode='w' / pathlib.
$FileWritePattern = 'writeFile|appendFile|createWriteStream|write_text|write_bytes|open\s*\(.*(,|mode\s*=)\s*(mode\s*=\s*)?[''"][wax][+bt]*[''"]'
$DotNetFileWriteToken = '^(\[void\])?\[(system\.)?io\.file\]::(write|append)'

# Redirect targets that are not files.
$AllowedRedirectTarget = '^(/dev/(null|stdout|stderr|tty)|\$null|nul)$'
$FileDescriptorTarget = '^(\d+|-)$'

function New-Reason([string]$what, [string]$hint) {
    return @{ What = $what; Hint = $hint }
}

function Test-AnyMatch([string[]]$items, [string]$pattern, [bool]$caseSensitive = $false) {
    foreach ($item in $items) {
        if ($caseSensitive -and $item -cmatch $pattern) {
            return $true
        }

        if (-not $caseSensitive -and $item -match $pattern) {
            return $true
        }
    }

    return $false
}

# Command name without directory and .exe, lower case (/usr/bin/find, FIND.EXE → find).
function Get-CommandName([string]$token) {
    $name = ($token -split '[\\/]')[-1].ToLowerInvariant()

    if ($name.EndsWith('.exe')) {
        $name = $name.Substring(0, $name.Length - 4)
    }

    return $name
}

# Index of the real command in a segment: skips env assignments and wrappers with their arguments.
function Find-CommandIndex([string[]]$tokens) {
    $i = 0

    while ($i -lt $tokens.Count) {
        $assignment = Get-AssignmentLength $tokens $i
        $wrapper = $tokens[$i].ToLowerInvariant()

        if ($assignment -gt 0) {
            $i += $assignment
        }
        elseif ($tokens[$i] -match $EnvAssignmentPattern) {
            $i++
        }
        elseif ($wrapper -eq 'command' -and $i + 1 -lt $tokens.Count -and $tokens[$i + 1] -cmatch $CommandLookupFlag) {
            return $tokens.Count
        }
        elseif ($WrapperCommands -contains $wrapper) {
            $i = Skip-WrapperArgs $tokens ($i + 1) $WrapperValueFlags[$tokens[$i].ToLowerInvariant()]
        }
        else {
            break
        }
    }

    return $i
}

# Index after a wrapper's flags (and the values of its value flags), numbers and signal names.
function Skip-WrapperArgs([string[]]$tokens, [int]$start, [string]$valueFlag) {
    $i = $start

    while ($i -lt $tokens.Count) {
        if ($valueFlag -and $tokens[$i] -cmatch $valueFlag) {
            $i += 2
        }
        elseif ($tokens[$i] -cmatch $WrapperArgPattern) {
            $i++
        }
        else {
            break
        }
    }

    return $i
}

# Returns @{ Name; Args } for the real command of a segment, or $null.
function Get-CommandParts([string[]]$tokens) {
    $i = Find-CommandIndex $tokens

    if ($i -ge $tokens.Count) {
        return $null
    }

    return @{
        Name  = Get-CommandName $tokens[$i]
        IsExe = $tokens[$i].EndsWith('.exe', [System.StringComparison]::OrdinalIgnoreCase)
        Args  = @($tokens | Select-Object -Skip ($i + 1))
    }
}

# Tokens taken by a PowerShell assignment prefix ($x = , $x += , [int]$x =), 0 when there is none.
function Get-AssignmentLength([string[]]$tokens, [int]$i) {
    if ($tokens[$i] -match $AssignmentWithEqualsPattern) {
        return 1
    }

    $hasOperatorNext = $i + 1 -lt $tokens.Count -and $tokens[$i + 1] -match $AssignmentOperatorPattern

    if ($hasOperatorNext -and $tokens[$i] -match $VariablePattern) {
        return 2
    }

    return 0
}

# Arguments that look like flags, up to a bare "--". Values of flags matching $valueFlag are skipped.
function Get-FlagArgs([string[]]$cmdArgs, [string]$valueFlag) {
    $flags = @()
    $skipNext = $false

    foreach ($arg in $cmdArgs) {
        if ($skipNext) {
            $skipNext = $false
            continue
        }

        if ($arg -eq '--') {
            break
        }

        if (-not $arg.StartsWith('-')) {
            continue
        }

        $flags += $arg
        $skipNext = $valueFlag -and ($arg -cmatch $valueFlag)
    }

    return $flags
}

function Test-RecursiveListing([string]$name, [string[]]$cmdArgs, [string[]]$flags, [bool]$isPs) {
    if ($PsListCommands -contains $name) {
        return (Test-AnyMatch $flags $PsRecurseFlag) -or (Test-AnyMatch $flags $PsDepthFlag)
    }

    if ($name -eq 'findstr' -or $name -eq 'dir') {
        if (Test-AnyMatch $cmdArgs $WindowsRecurseSwitch) {
            return $true
        }
    }

    if ($ListCommands -notcontains $name) {
        return $false
    }

    if (Test-AnyMatch $flags $LsRecursiveFlag $true) {
        return $true
    }

    return $isPs -and ((Test-AnyMatch $flags $PsRecurseFlag) -or (Test-AnyMatch $flags $PsDepthFlag))
}

function Get-SearchReason([string]$name, [string[]]$cmdArgs, [string[]]$flags, [bool]$isPs) {
    if ($PlainSearchCommands.ContainsKey($name)) {
        return $PlainSearchCommands[$name]
    }

    if ($GrepCommands -contains $name -and (Test-AnyMatch $flags $GrepRecursiveFlag $true)) {
        return "$name -r"
    }

    if (Test-RecursiveListing $name $cmdArgs $flags $isPs) {
        return "$name (recursive listing)"
    }

    return $null
}

function Test-TeeWritesFile([string[]]$cmdArgs) {
    foreach ($arg in $cmdArgs) {
        if (-not $arg.StartsWith('-') -and $arg -ne '/dev/null') {
            return $true
        }
    }

    return $false
}

function Get-EditorReason([string]$name, [string[]]$flags) {
    if ($SedCommands -contains $name -and (Test-AnyMatch $flags $SedInPlaceFlag $true)) {
        return "$name -i"
    }

    if ($name -eq 'perl' -and (Test-AnyMatch $flags $PerlInPlaceFlag $true)) {
        return 'perl -i'
    }

    return $null
}

function Get-FileCommandReason([string]$name, [string[]]$cmdArgs, [string[]]$flags, [bool]$isPs) {
    $isTeeObject = $name -eq 'tee-object' -or ($isPs -and $name -eq 'tee')

    if ($isTeeObject -and -not (Test-AnyMatch $flags $TeeVariableFlag)) {
        return 'Tee-Object to a file'
    }

    if ($name -eq 'tee' -and -not $isPs -and (Test-TeeWritesFile $cmdArgs)) {
        return 'tee to a file'
    }

    if ($AlwaysWriteCommands -contains $name -or ($isPs -and $PsAliasWriteCommands -contains $name)) {
        return $name
    }

    if ($NewItemCommands -contains $name -and (Test-AnyMatch $flags $NewItemValueFlag)) {
        return "$name -Value"
    }

    return $null
}

function Get-InterpreterReason([string]$name, [string[]]$cmdArgs, [string]$heredoc) {
    if ($InterpreterCommands -notcontains $name) {
        return $null
    }

    $hasInlineCode = (Test-AnyMatch $cmdArgs $InlineCodeFlag $true) -or -not [string]::IsNullOrEmpty($heredoc)

    if ($hasInlineCode -and "$($cmdArgs -join ' ') $heredoc" -match $FileWritePattern) {
        return "$name writing a file"
    }

    return $null
}

function Get-WriteReason([string]$name, [string[]]$cmdArgs, [string[]]$flags, [string]$heredoc, [bool]$isPs) {
    $reason = Get-EditorReason $name $flags

    if (-not $reason) {
        $reason = Get-FileCommandReason $name $cmdArgs $flags $isPs
    }

    if (-not $reason) {
        $reason = Get-InterpreterReason $name $cmdArgs $heredoc
    }

    return $reason
}

function Get-RedirectReason($redirects) {
    foreach ($redirect in $redirects) {
        if ($redirect.IsDup -and $redirect.Target -match $FileDescriptorTarget) {
            continue
        }

        if ($redirect.Target -match $AllowedRedirectTarget) {
            continue
        }

        return "redirect to a file ($($redirect.Target))"
    }

    return $null
}

# .NET file writes can sit anywhere in a PowerShell line ($x = [IO.File]::WriteAllText(...)).
function Get-DotNetWriteReason([string[]]$tokens) {
    if (Test-AnyMatch $tokens $DotNetFileWriteToken) {
        return '[IO.File]::Write/Append'
    }

    return $null
}

# Code passed to a nested shell: bash -c "...", pwsh -Command ..., cmd /c ..., or a heredoc.
function Get-NestedShellTexts($shell, [string[]]$cmdArgs, [string]$heredoc) {
    $texts = @()

    if ($heredoc) {
        $texts += $heredoc
    }

    for ($i = 0; $i -lt $cmdArgs.Count - 1; $i++) {
        if ($cmdArgs[$i] -notmatch $shell.Flag) {
            continue
        }

        $rest = @($cmdArgs | Select-Object -Skip ($i + 1))
        $texts += $(if ($shell.JoinRest) { $rest -join ' ' } else { $rest[0] })
        break
    }

    return $texts
}

function Get-NestedReason([string]$name, [string[]]$cmdArgs, [string]$heredoc, [int]$depth) {
    if (-not $NestedShells.ContainsKey($name) -or $depth -ge $MaxNestingDepth) {
        return $null
    }

    $shell = $NestedShells[$name]

    foreach ($text in (Get-NestedShellTexts $shell $cmdArgs $heredoc)) {
        $reason = Get-CommandBlockReason $text $shell.IsPs ($depth + 1)

        if ($reason) {
            return $reason
        }
    }

    return $null
}

function Get-CommandReason($command, [string]$heredoc, [bool]$isPs, [int]$depth) {
    $valueFlag = if ($GrepCommands -contains $command.Name) { $GrepValueFlag } else { '' }
    $flags = Get-FlagArgs $command.Args $valueFlag
    $isPs = $isPs -and -not $command.IsExe
    $search = Get-SearchReason $command.Name $command.Args $flags $isPs

    if ($search) {
        return New-Reason $search $SearchHint
    }

    $write = Get-WriteReason $command.Name $command.Args $flags $heredoc $isPs

    if ($write) {
        return New-Reason $write $WriteHint
    }

    return Get-NestedReason $command.Name $command.Args $heredoc $depth
}

# Returns @{ What; Hint } for one segment, or $null when it is allowed.
function Get-SegmentReason($segment, [bool]$isPs, [int]$depth) {
    $writeReason = Get-RedirectReason $segment.Redirects

    if (-not $writeReason) {
        $writeReason = Get-DotNetWriteReason $segment.Tokens
    }

    if ($writeReason) {
        return New-Reason $writeReason $WriteHint
    }

    $command = Get-CommandParts $segment.Tokens

    if (-not $command) {
        return $null
    }

    return Get-CommandReason $command $segment.Heredoc $isPs $depth
}

function Get-CommandBlockReason([string]$command, [bool]$isPs, [int]$depth) {
    foreach ($segment in (Get-CommandSegments $command $isPs)) {
        $reason = Get-SegmentReason $segment $isPs $depth

        if ($reason) {
            return $reason
        }
    }

    return $null
}

# Returns the block message for a command, or $null when it is allowed.
function Get-FileGuardMessage([string]$command, [bool]$isPs) {
    $reason = Get-CommandBlockReason $command $isPs 0

    if (-not $reason) {
        return $null
    }

    return "Blocked $($reason.What). $($reason.Hint)"
}
