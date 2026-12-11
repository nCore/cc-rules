# Guard: blocks force pushes and pushes to protected branches.
# Dot-sourced by pretooluse-shell.ps1; entry point is Get-PushGuardMessage.

$ProtectedBranches = @('main', 'master')
$ForceFlags = @('--force', '-f', '--force-if-includes', '--mirror')
$ForceFlagPrefix = '--force-with-lease'
$AllBranchesFlags = @('--all', '--branches')
$DeleteFlags = @('--delete', '-d')
$OptionsWithValue = @('-o', '--push-option', '--repo', '--receive-pack', '--exec')
$GitGlobalOptionsWithValue = @('-c', '--git-dir', '--work-tree', '--namespace')
$CdCommands = @('cd', 'Set-Location', 'sl', 'pushd', 'Push-Location')
$SegmentSeparator = '&&|\|\||;|\||\r?\n'
$TokenPattern = '"[^"]*"|''[^'']*''|\S+'
$HeadsPrefix = 'refs/heads/'
$BlockHint = 'Push to main/master or force push is done by the owner (! git push ...). The agent pushes only to feat/<plan>.'

function Split-Tokens([string]$segment) {
    $found = [regex]::Matches($segment, $TokenPattern)

    return @($found | ForEach-Object { $_.Value.Trim('"', "'") })
}

function Resolve-Dir([string]$baseDir, [string]$dir) {
    if ([System.IO.Path]::IsPathRooted($dir)) {
        return $dir
    }

    return Join-Path $baseDir $dir
}

function Get-CurrentBranch([string]$dir) {
    $branch = git -C $dir symbolic-ref --short HEAD 2>$null

    if ($LASTEXITCODE -ne 0) {
        return $null
    }

    return "$branch".Trim()
}

function Test-ProtectedRef([string]$ref) {
    $name = $ref

    if ($name.StartsWith($HeadsPrefix)) {
        $name = $name.Substring($HeadsPrefix.Length)
    }

    return $ProtectedBranches -contains $name
}

function Test-ForceFlag([string]$token) {
    if ($ForceFlags -contains $token -or $token.StartsWith($ForceFlagPrefix)) {
        return $true
    }

    return $token -cmatch '^-[a-zA-Z]*f[a-zA-Z]*$'
}

# Returns @{ Dir; Args } when tokens are a "git [global opts] push ..." call, else $null.
function Find-GitPush([string[]]$tokens, [string]$cwd) {
    if ($tokens.Count -eq 0 -or $tokens[0] -notmatch '^git(\.exe)?$') {
        return $null
    }

    $dir = $cwd
    $i = 1

    while ($i -lt $tokens.Count -and $tokens[$i].StartsWith('-')) {
        if ($tokens[$i] -eq '-C') {
            $dir = Resolve-Dir $cwd $tokens[$i + 1]
            $i++
        }
        elseif ($GitGlobalOptionsWithValue -contains $tokens[$i]) {
            $i++
        }

        $i++
    }

    if ($i -ge $tokens.Count -or $tokens[$i] -ne 'push') {
        return $null
    }

    return @{ Dir = $dir; Args = @($tokens | Select-Object -Skip ($i + 1)) }
}

# Returns a block reason for one push call, or $null when it is safe.
function Get-PushBlockReason($push) {
    $positional = @()
    $isDelete = $false

    for ($i = 0; $i -lt $push.Args.Count; $i++) {
        $arg = $push.Args[$i]

        if (Test-ForceFlag $arg) {
            return "force push ($arg)"
        }

        if ($AllBranchesFlags -contains $arg) {
            return "push of all branches ($arg)"
        }

        if ($DeleteFlags -contains $arg) {
            $isDelete = $true
        }
        elseif ($OptionsWithValue -contains $arg) {
            $i++
        }
        elseif (-not $arg.StartsWith('-')) {
            $positional += $arg
        }
    }

    $refspecs = @($positional | Select-Object -Skip 1)

    if ($refspecs.Count -eq 0) {
        return Get-ImplicitTargetReason $push.Dir
    }

    foreach ($refspec in $refspecs) {
        $reason = Get-RefspecReason $refspec $push.Dir $isDelete

        if ($reason) {
            return $reason
        }
    }

    return $null
}

function Get-ImplicitTargetReason([string]$dir) {
    $branch = Get-CurrentBranch $dir

    if ($branch -and ($ProtectedBranches -contains $branch)) {
        return "push without a target from branch $branch"
    }

    return $null
}

function Get-RefspecReason([string]$refspec, [string]$dir, [bool]$isDelete) {
    if ($refspec.StartsWith('+')) {
        return "force push (refspec $refspec)"
    }

    $target = $refspec

    if (-not $isDelete -and $refspec.Contains(':')) {
        $target = $refspec.Substring($refspec.IndexOf(':') + 1)
    }

    if ($target -eq 'HEAD') {
        return Get-ImplicitTargetReason $dir
    }

    if (Test-ProtectedRef $target) {
        return "push to $target"
    }

    return $null
}

function Get-PushCommandReason([string]$command, [string]$cwd) {
    $dir = $cwd

    foreach ($segment in ($command -split $SegmentSeparator)) {
        $tokens = Split-Tokens $segment

        if ($tokens.Count -ge 2 -and ($CdCommands -contains $tokens[0])) {
            $dir = Resolve-Dir $dir $tokens[1]
            continue
        }

        $push = Find-GitPush $tokens $dir

        if (-not $push) {
            continue
        }

        $reason = Get-PushBlockReason $push

        if ($reason) {
            return $reason
        }
    }

    return $null
}

# Returns the block message for a command, or $null when it is allowed.
function Get-PushGuardMessage([string]$command, [string]$cwd) {
    if ($command -notmatch '\bpush\b') {
        return $null
    }

    $reason = Get-PushCommandReason $command $cwd

    if (-not $reason) {
        return $null
    }

    return "Blocked git push: $reason. $BlockHint"
}
