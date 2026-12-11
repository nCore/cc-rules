# Behavior tests for the file guard (lib/file-guard.ps1) through ../pretooluse-shell.ps1.
# Each case = (expected, tool, command). The command goes to the hook as JSON on stdin,
# the exit code is checked: block = 2, allow = 0. Run: pwsh -NoProfile -File file-guard.tests.ps1

$HookPath = Join-Path $PSScriptRoot '..\pretooluse-shell.ps1'
$ExitBlock = 2
$ExitAllow = 0

$nodeWrite = @'
node -e "require('fs').writeFileSync('a','b')"
'@

$pythonWrite = @'
python -c "open('a','w').write('x')"
'@

$pythonPathWrite = @'
python3 -c "from pathlib import Path; Path('a').write_text('x')"
'@

$pythonHeredocWrite = @'
python - <<'EOF'
open('a','w').write('x')
EOF
'@

$heredocToFile = @'
cat <<EOF > f.txt
line
EOF
'@

$redirectBeforeHeredoc = @'
cat > f.txt <<'EOF'
line
EOF
'@

$heredocIntoTee = @'
cat <<'EOF' | tee f.txt
x
EOF
'@

$commitHeredoc = @'
git commit -m "$(cat <<'EOF'
fix: find . and grep -r with "quotes" > not a redirect
find at the start of a line
EOF
)"
'@

$commitHeredocFindInside = @'
git add -A && git commit -m "$(cat <<'EOF'
docs: sed -i and tee > file
EOF
)"
'@

$pythonRead = @'
python -c "print(open('a').read())"
'@

$nodeCompare = @'
node -e "console.log(1 > 2)"
'@

$psCommitHereString = @"
git commit -m @'
fix: find . and "quotes" > x; Set-Content a
'@
"@

$cases = @(
    # --- search: block ---
    @('block', 'Bash', 'find . -name x'),
    @('block', 'Bash', 'find.exe . -type f'),
    @('block', 'Bash', '/usr/bin/find . -maxdepth 1'),
    @('block', 'Bash', 'cd x; find .'),
    @('block', 'Bash', 'git status && find . -name ''*.ts'''),
    @('block', 'Bash', 'FOO=1 find .'),
    @('block', 'Bash', 'sudo find /'),
    @('block', 'Bash', 'echo $(find .)'),
    @('block', 'Bash', 'echo "$(find .)"'),
    @('block', 'Bash', 'git log; ls -R'),
    @('block', 'Bash', 'grep -r foo src'),
    @('block', 'Bash', 'grep -rn foo src'),
    @('block', 'Bash', 'grep -Rl foo .'),
    @('block', 'Bash', 'grep --recursive foo .'),
    @('block', 'Bash', 'grep foo -r .'),
    @('block', 'Bash', 'ls -R'),
    @('block', 'Bash', 'ls -laR'),
    @('block', 'Bash', 'ls --recursive'),
    @('block', 'Bash', 'bash -c "find . -name x"'),
    @('block', 'Bash', 'pwsh -Command "Get-ChildItem -Recurse"'),
    @('block', 'PowerShell', 'Get-ChildItem -Recurse'),
    @('block', 'PowerShell', 'gci . -r'),
    @('block', 'PowerShell', 'dir -Recurse'),
    @('block', 'PowerShell', 'ls -r'),
    @('block', 'PowerShell', 'Get-ChildItem -Path x -Recurse -Filter *.ts'),
    @('block', 'PowerShell', 'Get-ChildItem (Join-Path a b) -Recurse'),
    @('block', 'Bash', 'if grep -rq x .; then echo y; fi'),
    @('block', 'Bash', 'while find . -name x; do echo y; done'),
    @('block', 'Bash', 'git status && until find . -name x; do :; done'),
    @('block', 'Bash', 'echo "`find .`"'),
    @('block', 'Bash', 'xargs -I {} sed -i s/a/b/ {}'),
    @('block', 'Bash', 'env -u VAR find .'),
    @('block', 'Bash', 'sudo -u root find /'),
    @('block', 'PowerShell', 'Get-ChildItem -Depth 2'),
    @('block', 'PowerShell', 'gci . -Dep 1'),
    @('block', 'PowerShell', 'Get-Process | tee out.txt'),
    @('block', 'PowerShell', '$f = Get-ChildItem -Recurse'),
    @('block', 'PowerShell', '$r = gci -Depth 2'),
    @('block', 'PowerShell', '[int]$n += (1); $f = find .'),
    @('block', 'PowerShell', '$f= gci -r'),
    @('block', 'Bash', 'rg foo src'),
    @('block', 'Bash', 'tree .'),
    @('block', 'Bash', 'timeout 10 find .'),
    @('block', 'Bash', 'timeout -s KILL 10 find .'),
    @('block', 'Bash', 'stdbuf -oL find .'),
    @('block', 'Bash', 'watch find .'),
    @('block', 'Bash', 'cmd /c dir /s'),
    @('block', 'Bash', 'dir /s /b'),
    @('block', 'Bash', 'findstr /s foo *.ts'),
    @('block', 'PowerShell', 'if ($true) { Get-ChildItem -Recurse }'),
    @('block', 'PowerShell', 'foreach ($x in 1) { gci -r }'),
    @('block', 'PowerShell', 'Get-Process | ForEach-Object { Set-Content a.txt hi }'),
    @('block', 'PowerShell', '1 | % { find . }'),
    @('block', 'PowerShell', 'Get-Item x | Where-Object { $true } | Out-File a.txt'),
    @('block', 'PowerShell', '[IO.File]::WriteAllText(''a'', ''b'')'),
    @('block', 'PowerShell', '[System.IO.File]::AppendAllText(''a'', ''b'')'),
    @('block', 'PowerShell', '$null = [System.IO.File]::WriteAllLines(''a'', @(''b''))'),
    @('block', 'PowerShell', 'Get-Process | Export-Csv a.csv'),
    @('block', 'PowerShell', 'Get-Process | Export-Clixml a.xml'),
    @('block', 'Bash', 'pwsh -Command "[IO.File]::WriteAllText(''a'',''b'')"'),
    @('block', 'Bash', 'pwsh -Command "Get-Process | Export-Csv a.csv"'),
    @('block', 'Bash', 'python -c "open(str(''a''),''w'').write(''x'')"'),
    @('block', 'Bash', 'python -c "open(os.path.join(a,b),''w'')"'),
    @('block', 'Bash', 'python -c "open(''a'', mode=''w'')"'),
    # --- write: block ---
    @('block', 'Bash', 'sed -i ''s/a/b/'' f.txt'),
    @('block', 'Bash', 'sed --in-place s/a/b/ f'),
    @('block', 'Bash', 'sed -ni ''s/a/b/p'' f'),
    @('block', 'Bash', 'perl -pi -e ''s/a/b/'' f'),
    @('block', 'Bash', 'perl -i.bak -pe 1 f'),
    @('block', 'Bash', 'echo x | tee out.txt'),
    @('block', 'Bash', 'echo x | tee -a log.txt'),
    @('block', 'Bash', 'echo hi > f.txt'),
    @('block', 'Bash', 'echo hi >> f.txt'),
    @('block', 'Bash', 'echo hi 1> f.txt'),
    @('block', 'Bash', 'echo hi>f.txt'),
    @('block', 'Bash', $heredocToFile),
    @('block', 'Bash', $redirectBeforeHeredoc),
    @('block', 'Bash', $heredocIntoTee),
    @('block', 'Bash', $nodeWrite),
    @('block', 'Bash', $pythonWrite),
    @('block', 'Bash', $pythonPathWrite),
    @('block', 'Bash', $pythonHeredocWrite),
    @('block', 'PowerShell', 'Set-Content -Path a.txt -Value hi'),
    @('block', 'PowerShell', '''hi'' | Out-File a.txt'),
    @('block', 'PowerShell', 'Add-Content a.txt hi'),
    @('block', 'PowerShell', 'sc a.txt hi'),
    @('block', 'PowerShell', 'New-Item -ItemType File -Path a.txt -Value hi'),
    @('block', 'PowerShell', 'Write-Output hi > a.txt'),
    @('block', 'PowerShell', 'Tee-Object -FilePath x.txt'),
    # --- allow ---
    @('allow', 'Bash', 'grep -n foo file.txt'),
    @('allow', 'Bash', 'git log --oneline | grep fix'),
    @('allow', 'Bash', 'grep -c error log.txt | head'),
    @('allow', 'Bash', 'grep -e foo -n bar.txt'),
    @('allow', 'Bash', 'git grep -n foo'),
    @('allow', 'Bash', $commitHeredoc),
    @('allow', 'Bash', $commitHeredocFindInside),
    @('allow', 'Bash', 'git commit -m "fix: find . > x; grep -r"'),
    @('allow', 'Bash', 'echo "find . > out"'),
    @('allow', 'Bash', 'echo ''sed -i x'''),
    @('allow', 'Bash', 'echo "a; find . && b"'),
    @('allow', 'Bash', 'echo hi # find . > x'),
    @('allow', 'Bash', 'dotnet build 2>&1'),
    @('allow', 'Bash', 'git fetch > /dev/null 2>&1'),
    @('allow', 'Bash', 'git fetch 2>/dev/null'),
    @('allow', 'Bash', 'echo "x" 1>&2'),
    @('allow', 'Bash', 'ls -la'),
    @('allow', 'Bash', 'ls -r'),
    @('allow', 'Bash', 'ls -l --color'),
    @('allow', 'Bash', 'sed -n 1,5p file'),
    @('allow', 'Bash', 'sed -e ''s/a/b/'' file'),
    @('allow', 'Bash', 'perl -Mstrict -e ''print 1'''),
    @('allow', 'Bash', 'echo x | tee /dev/null'),
    @('allow', 'Bash', 'python -c "print(1)"'),
    @('allow', 'Bash', $pythonRead),
    @('allow', 'Bash', $nodeCompare),
    @('allow', 'Bash', 'sc query x'),
    @('allow', 'Bash', 'curl -o file.zip https://example.com/a.zip'),
    @('allow', 'Bash', 'pwsh -File x.ps1'),
    @('allow', 'Bash', 'bash -c "echo hi"'),
    @('allow', 'Bash', 'git add -A && git status'),
    @('allow', 'Bash', 'git push origin feat/x'),
    @('allow', 'Bash', 'mkdir -p a/b'),
    @('allow', 'Bash', 'cat file.txt'),
    @('allow', 'PowerShell', 'git fetch 2>$null'),
    @('allow', 'PowerShell', 'git fetch > $null'),
    @('allow', 'PowerShell', 'Get-Process *>$null'),
    @('allow', 'PowerShell', 'Get-Process | Out-Null'),
    @('allow', 'PowerShell', 'Start-Process -FilePath x -RedirectStandardOutput log.txt -RedirectStandardError err.txt'),
    @('allow', 'PowerShell', 'Invoke-WebRequest https://example.com -OutFile a.zip'),
    @('allow', 'PowerShell', 'Get-ChildItem -Path x'),
    @('allow', 'PowerShell', 'New-Item -ItemType Directory -Path x'),
    @('allow', 'PowerShell', 'Tee-Object -Variable v'),
    @('allow', 'PowerShell', 'Get-Content a.txt'),
    @('allow', 'PowerShell', 'Get-Process | tee -Variable v'),
    @('allow', 'PowerShell', 'Get-ChildItem -Directory'),
    @('allow', 'Bash', 'if grep -q x f; then echo y; fi'),
    @('allow', 'Bash', 'echo "`date`"'),
    @('allow', 'Bash', 'xargs -I {} echo {}'),
    @('allow', 'Bash', 'env -u VAR printenv'),
    @('allow', 'PowerShell', 'sc.exe query x'),
    @('allow', 'PowerShell', '$x = git log'),
    @('allow', 'PowerShell', '[string]$x = Get-Content a.txt'),
    @('allow', 'Bash', 'command -v find'),
    @('allow', 'Bash', 'command -V rg'),
    @('block', 'Bash', 'command find .'),
    @('allow', 'Bash', 'grep -e -error log'),
    @('allow', 'Bash', 'grep -f pats.txt log'),
    @('allow', 'Bash', 'timeout 10 grep x f'),
    @('allow', 'Bash', 'echo $(( 3 > 2 ))'),
    @('allow', 'Bash', '(( a > b )) && echo x'),
    @('allow', 'Bash', 'pnpm run build 2>&1 | tail'),
    @('allow', 'Bash', 'git diff --stat'),
    @('allow', 'Bash', 'node script.mjs'),
    @('allow', 'Bash', 'taskkill /PID 1 /T /F'),
    @('allow', 'Bash', 'rmdir x'),
    @('allow', 'Bash', 'curl -sSL -o f https://example.com/x'),
    @('allow', 'Bash', 'dir /b'),
    @('allow', 'PowerShell', 'Get-Process | Select-Object Name'),
    @('allow', 'PowerShell', 'git log | Select-String fix'),
    @('allow', 'PowerShell', 'Select-String -Path x -Pattern y'),
    @('allow', 'PowerShell', '((Get-ChildItem).Count)'),
    @('allow', 'PowerShell', 'Get-Process | Where-Object { $_.Id -gt 5 }'),
    @('allow', 'PowerShell', $psCommitHereString)
)

$failures = @()

foreach ($case in $cases) {
    $expected, $tool, $command = $case
    $payload = @{ tool_name = $tool; tool_input = @{ command = $command }; cwd = 'D:\x' } | ConvertTo-Json -Compress
    $payload | pwsh -NoProfile -ExecutionPolicy Bypass -File $HookPath 2>$null | Out-Null
    $expectedCode = if ($expected -eq 'block') { $ExitBlock } else { $ExitAllow }

    if ($LASTEXITCODE -ne $expectedCode) {
        $failures += "[$expected/$tool] got exit $LASTEXITCODE for: $command"
    }
}

$passed = $cases.Count - $failures.Count
Write-Output "Cases: $($cases.Count), passed: $passed, failed: $($failures.Count)"
$failures | ForEach-Object { Write-Output "FAIL $_" }

exit $(if ($failures.Count -eq 0) { 0 } else { 1 })
