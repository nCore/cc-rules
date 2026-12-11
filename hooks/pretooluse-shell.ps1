# PreToolUse hook for Bash and PowerShell: one process runs every shell guard
# (git push guard, file search / file write guard). First block reason wins.
# Exit 0 = allow, exit 2 = block (stderr goes to the model).
# Every guard is isolated: a missing library or an exception in one guard counts as allow
# for that guard only; the other guard still runs, and the call never exits with 1.

try { . (Join-Path $PSScriptRoot 'lib\push-guard.ps1') } catch { }
try { . (Join-Path $PSScriptRoot 'lib\file-guard.ps1') } catch { }

$PowerShellToolName = 'PowerShell'

function Read-HookInput {
    $raw = [Console]::In.ReadToEnd()

    if ([string]::IsNullOrWhiteSpace($raw)) {
        return $null
    }

    return $raw | ConvertFrom-Json
}

# Runs one guard; any exception counts as "no objection".
function Invoke-Guard([scriptblock]$guard) {
    try {
        return & $guard
    }
    catch {
        return $null
    }
}

try {
    $hookInput = Read-HookInput
    $shellCommand = "$($hookInput.tool_input.command)"
    $cwd = "$($hookInput.cwd)"
    $isPowerShell = "$($hookInput.tool_name)" -eq $PowerShellToolName

    if ([string]::IsNullOrWhiteSpace($shellCommand)) {
        exit 0
    }

    if (-not $cwd) {
        $cwd = (Get-Location).Path
    }
}
catch {
    exit 0
}

$message = Invoke-Guard { Get-PushGuardMessage $shellCommand $cwd }

if (-not $message) {
    $message = Invoke-Guard { Get-FileGuardMessage $shellCommand $isPowerShell }
}

if (-not $message) {
    exit 0
}

[Console]::Error.WriteLine($message)
exit 2
