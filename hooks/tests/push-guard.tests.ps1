# Behavior tests for the git push guard (lib/push-guard.ps1) through ../pretooluse-shell.ps1.
# Each case = (expected, command, cwd). Two throwaway repos supply the "current branch":
# one on main, one on feat/x. Run: pwsh -NoProfile -File push-guard.tests.ps1

$HookPath = Join-Path $PSScriptRoot '..\pretooluse-shell.ps1'
$ExitBlock = 2
$ExitAllow = 0
$RepoRoot = Join-Path ([System.IO.Path]::GetTempPath()) "push-guard-tests-$PID"
$MainRepo = Join-Path $RepoRoot 'on-main'
$FeatRepo = Join-Path $RepoRoot 'on-feat'
$NotRepo = Join-Path $RepoRoot 'plain'

function New-BranchRepo([string]$path, [string]$branch) {
    New-Item -ItemType Directory -Path $path | Out-Null
    git -C $path init -q -b $branch 2>$null | Out-Null
}

New-BranchRepo $MainRepo 'main'
New-BranchRepo $FeatRepo 'feat/x'
New-Item -ItemType Directory -Path $NotRepo | Out-Null

$cases = @(
    # --- block ---
    @('block', 'git push origin main', $FeatRepo),
    @('block', 'git push origin master', $FeatRepo),
    @('block', 'git push origin HEAD:main', $FeatRepo),
    @('block', 'git push origin feat/x:main', $FeatRepo),
    @('block', 'git push origin refs/heads/main', $FeatRepo),
    @('block', 'git push --force origin feat/x', $FeatRepo),
    @('block', 'git push -f origin feat/x', $FeatRepo),
    @('block', 'git push --force-with-lease origin feat/x', $FeatRepo),
    @('block', 'git push origin +feat/x', $FeatRepo),
    @('block', 'git push --all origin', $FeatRepo),
    @('block', 'git push --mirror', $FeatRepo),
    @('block', 'git push origin --delete main', $FeatRepo),
    @('block', 'git push', $MainRepo),
    @('block', 'git push origin HEAD', $MainRepo),
    @('block', "git -C $MainRepo push", $NotRepo),
    @('block', "cd $MainRepo && git push", $NotRepo),
    @('block', 'git status && git push origin main', $FeatRepo),
    # --- allow ---
    @('allow', 'git push origin feat/x', $MainRepo),
    @('allow', 'git push -u origin feat/plan', $FeatRepo),
    @('allow', 'git push', $FeatRepo),
    @('allow', 'git push origin HEAD', $FeatRepo),
    @('allow', 'git push origin feat/x:feat/x', $FeatRepo),
    @('allow', "git -C $FeatRepo push", $MainRepo),
    @('allow', 'git commit -m "docs: push to main"', $MainRepo),
    @('allow', 'echo "git push --force"', $FeatRepo),
    @('allow', 'git log --grep=push', $MainRepo),
    @('allow', 'git pull origin main', $FeatRepo),
    @('allow', 'git push', $NotRepo)
)

$failures = @()

foreach ($case in $cases) {
    $expected, $command, $cwd = $case
    $payload = @{ tool_name = 'Bash'; tool_input = @{ command = $command }; cwd = $cwd } | ConvertTo-Json -Compress
    $payload | pwsh -NoProfile -ExecutionPolicy Bypass -File $HookPath 2>$null | Out-Null
    $expectedCode = if ($expected -eq 'block') { $ExitBlock } else { $ExitAllow }

    if ($LASTEXITCODE -ne $expectedCode) {
        $failures += "[$expected] got exit $LASTEXITCODE for: $command (cwd $cwd)"
    }
}

Remove-Item -Recurse -Force $RepoRoot

$passed = $cases.Count - $failures.Count
Write-Output "Cases: $($cases.Count), passed: $passed, failed: $($failures.Count)"
$failures | ForEach-Object { Write-Output "FAIL $_" }

exit $(if ($failures.Count -eq 0) { 0 } else { 1 })
