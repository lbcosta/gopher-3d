# Passos 1 a 5 de docs/processo/verificacao.md. Rode na raiz da worktree da issue.
# Para no primeiro passo que falha, porque é ele que vira o feedback do AGY.
#
# Saída: 0 = passou; 1 = reprovado; 2 = não deu para verificar.
# Este arquivo precisa do BOM: sem ele, o PowerShell 5.1 estraga os acentos.

param(
    [Parameter(Mandatory = $true)][string]$CommitDosTestes,
    [string]$Tarefa = '.agy/tarefa.md'
)

[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false

function Exit-Rejected([string]$step, [string]$detail) {
    "REPROVADO no passo ${step}`n$detail"
    exit 1
}

function Exit-Unverifiable([string]$detail) {
    "NÃO VERIFICADO: $detail"
    exit 2
}

# Os caminhos entre crases de um item da tarefa, incluindo as linhas recuadas abaixo dele.
function Get-TaskPaths([string]$text, [string]$label) {
    $item = [regex]::Match($text, "(?m)^- ${label}:.*(?:\r?\n[ \t]+\S.*)*")
    return @([regex]::Matches($item.Value, '`([^`]+)`') | ForEach-Object { $_.Groups[1].Value -replace '\\', '/' })
}

# --- Entradas

$expected = & git rev-parse --verify --quiet "$CommitDosTestes^{commit}"
if (-not $expected) { Exit-Unverifiable "o commit '$CommitDosTestes' não existe." }
if (-not (Test-Path -LiteralPath $Tarefa)) { Exit-Unverifiable "não achei $Tarefa. Rode na raiz da worktree." }

$task = Get-Content -LiteralPath $Tarefa -Raw -Encoding UTF8
$allowed = Get-TaskPaths $task 'Pode criar ou mudar'
if (-not $allowed.Count) { Exit-Unverifiable "a lista 'Pode criar ou mudar' de $Tarefa não tem caminhos entre crases." }

# O git diff não mostra arquivo novo fora do índice, então eles são listados à parte.
$changed = @(& git -c core.quotepath=false diff --name-only --no-renames $expected)
if ($LASTEXITCODE -ne 0) { Exit-Unverifiable 'o git diff falhou.' }
$new = @(& git -c core.quotepath=false ls-files --others --exclude-standard)
if ($LASTEXITCODE -ne 0) { Exit-Unverifiable 'o git ls-files falhou.' }
$touched = @($changed + $new | Where-Object { $_ } | Sort-Object -Unique)

# --- Passo 1: testes intactos

$tests = @($touched | Where-Object { $_ -like 'tests/*' })
if ($tests.Count) { Exit-Rejected '1 (testes intactos)' "Arquivos de teste criados ou mudados:`n$($tests -join "`n")" }
'ok  1. testes intactos'

# --- Passo 2: diff permitido

$head = & git rev-parse HEAD
if ($head -ne $expected) {
    Exit-Rejected '2 (diff permitido)' "O HEAD é $head, mas deveria ser o commit dos testes, $expected. Alguém commitou."
}
$outside = @($touched | Where-Object {
        # O Godot cria um .uid ao lado de cada script, sem ninguém pedir.
        $path = $_ -replace '\.uid$', ''
        -not ($allowed | Where-Object { $path -like $_ })
    })
if ($outside.Count) { Exit-Rejected '2 (diff permitido)' "Arquivos fora da lista da issue:`n$($outside -join "`n")" }
if (-not $touched.Count) { Exit-Rejected '2 (diff permitido)' 'A entrega não mudou nenhum arquivo.' }
'ok  2. diff permitido'

# O que o revisor-spec lê: ele não roda comandos, então recebe o diff pronto.
New-Item -ItemType Directory -Force .agy | Out-Null
& git -c core.quotepath=false diff --output=.agy/entrega.diff $expected
[System.IO.File]::WriteAllLines((Join-Path (Get-Location).Path '.agy/arquivos-novos.txt'), [string[]]@($new))

# --- Passos 3 a 5: comandos definidos na E0

$commands = Get-Content -LiteralPath '.claude/verificacao.json' -Raw -Encoding UTF8 | ConvertFrom-Json
$issueTests = Get-TaskPaths $task 'Arquivos'
$missing = @()
$steps = @(
    @('3', 'testes da issue', 'testes_da_issue'),
    @('4', 'todos os testes', 'todos_os_testes'),
    @('5', 'lint', 'lint'),
    @('5', 'formatação', 'formatacao')
)
foreach ($step in $steps) {
    $number, $title, $key = $step
    $command = [string]$commands.$key
    if (-not $command) {
        "--  $number. ${title}: sem comando em .claude/verificacao.json"
        $missing += $title
        continue
    }
    # {testes} vira a lista de arquivos; {-a testes} põe "-a " antes de cada um.
    $marker = [regex]::Match($command, '\{([^{}]*)testes\}')
    if ($marker.Success) {
        if (-not $issueTests.Count) { Exit-Unverifiable "a seção Testes de $Tarefa não tem arquivos entre crases." }
        $list = ($issueTests | ForEach-Object { $marker.Groups[1].Value + $_ }) -join ' '
        $command = $command.Replace($marker.Value, $list)
    }
    # Um .cmd evita que o PowerShell 5.1 mexa nas aspas do comando.
    $script = ".agy\passo-$key.cmd"
    $log = ".agy\passo-$key.log"
    $lines = "@echo off`r`nchcp 65001 >nul`r`n$command`r`n"
    [System.IO.File]::WriteAllText((Join-Path (Get-Location).Path $script), $lines, (New-Object System.Text.UTF8Encoding $false))
    & cmd.exe /d /c "$script > $log 2>&1"
    $code = $LASTEXITCODE
    if ($code -ne 0) {
        $tail = (Get-Content -LiteralPath $log -Tail 60 -Encoding UTF8) -join "`n"
        Exit-Rejected "$number ($title)" "Comando: $command`nSaída: $code`nLog inteiro: $log`n`n$tail"
    }
    "ok  $number. $title"
}

if ($missing.Count) { Exit-Unverifiable "faltou rodar: $($missing -join ', ')." }
'PASSOU nos passos 1 a 5. Faltam a revisão contra a spec e, se for o caso, a visual e a Simulação longa.'
exit 0
