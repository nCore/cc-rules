# PreToolUse hook for the reviewer subagent: allows only read-only git calls.
# Exit 0 = allow, exit 2 = block (stderr goes to the model). Fail-closed: bad input blocks.

$AllowedSubcommands = @('diff', 'log', 'show', 'status', 'blame', 'rev-parse', 'ls-files', 'merge-base')
$WritingOptionSubcommands = @('diff', 'log', 'show')
$WritingOptionPattern = '^(--ou[^=]*|-o.*)(=.*)?$'
$DirOption = '-C'
$NoPagerOption = '--no-pager'
$GitExecutablePattern = '^git(\.exe)?$'
$ForbiddenPattern = '&|\||;|<|>|`|\$\(|\r|\n'
$TokenPattern = '"[^"]*"|''[^'']*''|\S+'
$BlockHint = 'the reviewer only reads: allowed git diff/log/show/status/blame/rev-parse/ls-files/merge-base'

function Read-HookCommand {
    $raw = [Console]::In.ReadToEnd()

    if ([string]::IsNullOrWhiteSpace($raw)) {
        return $null
    }

    $hookInput = $raw | ConvertFrom-Json -ErrorAction Stop

    return "$($hookInput.tool_input.command)".Trim()
}

function Split-Tokens([string]$command) {
    $found = [regex]::Matches($command, $TokenPattern)

    return @($found | ForEach-Object { $_.Value.Trim('"', "'") })
}

# Returns the index of the git subcommand, or -1 when a global option is not allowed.
function Find-SubcommandIndex([string[]]$tokens) {
    $i = 1

    while ($i -lt $tokens.Count -and $tokens[$i].StartsWith('-')) {
        if ($tokens[$i] -ceq $DirOption) {
            $i += 2
            continue
        }

        if ($tokens[$i] -ne $NoPagerOption) {
            return -1
        }

        $i++
    }

    return $i
}

function Test-WritingOption([string]$subcommand, [string[]]$subcommandArgs) {
    if ($WritingOptionSubcommands -notcontains $subcommand) {
        return $false
    }

    foreach ($arg in $subcommandArgs) {
        if ($arg -cmatch $WritingOptionPattern) {
            return $true
        }
    }

    return $false
}

function Test-ReadOnlyGit([string]$command) {
    if (-not $command -or $command -match $ForbiddenPattern) {
        return $false
    }

    $tokens = Split-Tokens $command

    if ($tokens.Count -lt 2 -or $tokens[0] -notmatch $GitExecutablePattern) {
        return $false
    }

    $index = Find-SubcommandIndex $tokens

    if ($index -lt 0 -or $index -ge $tokens.Count) {
        return $false
    }

    $subcommand = $tokens[$index]

    if ($AllowedSubcommands -notcontains $subcommand) {
        return $false
    }

    $subcommandArgs = @($tokens | Select-Object -Skip ($index + 1))

    return -not (Test-WritingOption $subcommand $subcommandArgs)
}

try {
    $command = Read-HookCommand
    $allowed = Test-ReadOnlyGit $command
}
catch {
    $allowed = $false
}

if ($allowed) {
    exit 0
}

[Console]::Error.WriteLine("Blocked: $BlockHint.")
exit 2
