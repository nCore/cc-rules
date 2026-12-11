# Isolation test for ../pretooluse-shell.ps1: a missing guard library must not disable the other
# guard and must never give exit 1. Works on a temp copy of the hook with one library removed.
# Run: pwsh -NoProfile -File guard-isolation.tests.ps1

$SourceHooksDir = Join-Path $PSScriptRoot '..'
$ExitBlock = 2
$ExitAllow = 0
$FindCommand = 'find . -name x'
$PushCommand = 'git push origin main'
$HarmlessCommand = 'git status'

# (library to hide, command, expected exit)
$cases = @(
    @('push-guard.ps1', $FindCommand, $ExitBlock),
    @('push-guard.ps1', $PushCommand, $ExitAllow),
    @('push-guard.ps1', $HarmlessCommand, $ExitAllow),
    @('file-guard.ps1', $PushCommand, $ExitBlock),
    @('file-guard.ps1', $FindCommand, $ExitAllow),
    @('file-guard.ps1', $HarmlessCommand, $ExitAllow),
    @('command-scanner.ps1', $PushCommand, $ExitBlock),
    @('command-scanner.ps1', $FindCommand, $ExitAllow)
)

function Get-HookExitCode([string]$hookPath, [string]$command) {
    $payload = @{ tool_name = 'Bash'; tool_input = @{ command = $command }; cwd = 'D:\x' } | ConvertTo-Json -Compress
    $payload | pwsh -NoProfile -ExecutionPolicy Bypass -File $hookPath 2>$null | Out-Null

    return $LASTEXITCODE
}

# Copy of the hook and its libraries in a temp dir; the real files are never touched.
function New-HookCopy([string]$missingLibrary) {
    $copyDir = Join-Path ([System.IO.Path]::GetTempPath()) "guard-isolation-$([guid]::NewGuid())"
    New-Item -ItemType Directory -Path $copyDir | Out-Null
    Copy-Item (Join-Path $SourceHooksDir 'pretooluse-shell.ps1') $copyDir
    Copy-Item (Join-Path $SourceHooksDir 'lib') $copyDir -Recurse
    Remove-Item (Join-Path $copyDir "lib\$missingLibrary")

    return $copyDir
}

$failures = @()

foreach ($case in $cases) {
    $library, $command, $expected = $case
    $copyDir = New-HookCopy $library

    try {
        $code = Get-HookExitCode (Join-Path $copyDir 'pretooluse-shell.ps1') $command
    }
    finally {
        Remove-Item -Recurse -Force $copyDir
    }

    if ($code -ne $expected) {
        $failures += "[without $library] got exit $code, expected $expected for: $command"
    }
}

Write-Output "Cases: $($cases.Count), passed: $($cases.Count - $failures.Count), failed: $($failures.Count)"
$failures | ForEach-Object { Write-Output "FAIL $_" }

exit $(if ($failures.Count -eq 0) { 0 } else { 1 })
