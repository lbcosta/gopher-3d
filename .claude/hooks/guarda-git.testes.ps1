# Testes da trava do git. Rode depois de mexer nela:
#   powershell -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/guarda-git.testes.ps1
# Nenhum comando daqui é executado: a trava só recebe o texto.

$guard = Join-Path $PSScriptRoot 'guarda-git.ps1'
$sandbox = Join-Path ([System.IO.Path]::GetTempPath()) "guarda-git-$PID"
foreach ($branch in 'develop', 'feature') {
    & git init -q -b $branch (Join-Path $sandbox $branch)
}
$OutputEncoding = New-Object System.Text.UTF8Encoding $false

$cases = @(
    # barra?, pasta, comando
    @($true, 'feature', 'git push --force'),
    @($true, 'feature', 'git push -f origin feature/1-x'),
    @($true, 'feature', 'git push -uf origin feature/1-x'),
    @($true, 'feature', 'git push --force-with-lease origin feature/1-x'),
    @($true, 'feature', 'git push origin +feature/1-x'),
    @($true, 'feature', 'git push origin main'),
    @($true, 'feature', 'git push origin HEAD:develop'),
    @($true, 'feature', 'git push origin HEAD:refs/heads/main'),
    @($true, 'feature', 'git push origin --delete develop'),
    @($true, 'feature', 'git push origin :main'),
    @($true, 'feature', 'git push --all'),
    @($true, 'develop', 'git push'),
    @($true, 'develop', 'git push origin 2>&1'),
    @($true, 'develop', 'git push -u origin HEAD'),
    @($true, 'feature', 'git switch develop; git push'),
    @($true, 'feature', 'git -C ../develop push'),
    @($true, 'feature', 'cd ../develop && git push'),
    @($true, 'feature', 'git -c push.default=current push origin main'),
    @($true, 'feature', '& "C:\Program Files\Git\cmd\git.exe" push origin main'),
    @($true, 'feature', 'bash -c "git push -f"'),
    @($true, 'feature', 'if ($ok) { git push origin main }'),
    @($true, 'feature', "git commit -m @'`nit's`n'@`ngit push -f"),
    @($true, 'feature', "git push origin ```n  main"),
    @($true, 'feature', 'agy -p "Leia" --dangerously-skip-permissions'),
    @($true, 'feature', 'gh pr merge 3 --merge --admin'),
    @($false, 'feature', 'git push'),
    @($false, 'feature', 'git push -u origin feature/1-x'),
    @($false, 'feature', 'git push origin feature/main-menu'),
    @($false, 'feature', 'git push origin --delete feature/1-x'),
    @($false, 'develop', 'git switch -c feature/2-y; git push -u origin HEAD'),
    @($false, 'develop', 'git pull origin develop'),
    @($false, 'feature', 'git commit -m "docs: proíbe git push --force; git push origin main"'),
    @($false, 'feature', "git commit -m @'`ngit push --force`n'@"),
    @($false, 'feature', "git commit -F - <<'EOF_'`ngit push origin main`nEOF_"),
    @($false, 'feature', 'grep -rn -- --dangerously-skip-permissions docs'),
    @($false, 'feature', 'agy -p "Leia" --mode auto'),
    @($false, 'feature', 'gh pr merge 3 --merge'),
    @($false, 'feature', 'Get-ChildItem | Select-Object Name')
)

$failures = 0
foreach ($case in $cases) {
    $json = @{ cwd = (Join-Path $sandbox $case[1]); tool_input = @{ command = $case[2] } } | ConvertTo-Json
    $output = $json | & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $guard | Out-String
    $blocked = $output -match '"permissionDecision":"deny"'
    if ($LASTEXITCODE -ne 0 -or $blocked -ne $case[0]) {
        $failures++
        "FALHOU (esperava barrar=$($case[0]), saída $LASTEXITCODE): $($case[2])"
    }
}
Remove-Item -LiteralPath $sandbox -Recurse -Force
"$($cases.Count - $failures) de $($cases.Count) casos certos"
exit [int]($failures -gt 0)
