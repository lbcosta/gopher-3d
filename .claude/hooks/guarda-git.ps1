# Trava do git: barra, antes de rodar, os comandos que o CLAUDE.md proíbe.
#
# Lê o comando como texto, então não é uma barreira de segurança: um script ou
# uma variável escapam dela. A garantia forte é a proteção de branch no GitHub.
# Também só vê os comandos do Claude, não o que o AGY roda por conta própria.
#
# Este arquivo precisa do BOM: sem ele, o PowerShell 5.1 estraga os acentos.

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false

$ProtectedBranches = @('main', 'develop')
$Shells = @('bash', 'sh', 'powershell', 'pwsh', 'cmd')
$Prefixes = @('&', '!', 'sudo', 'env', 'command', 'exec', 'time', 'then', 'do', 'else')
$GitOptionsWithValue = @('-C', '-c', '--git-dir', '--work-tree', '--namespace')
$PushOptionsWithValue = @('-o', '--push-option', '--repo', '--receive-pack', '--exec')

function Stop-Call([string]$reason) {
    @{
        hookSpecificOutput = @{
            hookEventName            = 'PreToolUse'
            permissionDecision       = 'deny'
            permissionDecisionReason = "guarda-git: $reason"
        }
    } | ConvertTo-Json -Compress
    exit 0
}

# Separa o texto em comandos, e cada comando em palavras, respeitando aspas.
# É o que evita barrar um commit cuja mensagem só cita um comando proibido.
function Split-Commands([string]$text) {
    # O corpo de heredocs e here-strings é dado, não comando.
    $text = [regex]::Replace($text, "(?s)<<-?\s*(['""]?)(\w+)\1([^\n]*)\n.*?\n\s*\2[ \t]*(?=\r?\n|\)|$)", '$3')
    $text = [regex]::Replace($text, "(?s)@(['""])[ \t]*\r?\n.*?\n\1@", 'TEXTO')
    $text = [regex]::Replace($text, '[\\`]\r?\n', ' ')

    $commands = New-Object System.Collections.Generic.List[object]
    $words = New-Object System.Collections.Generic.List[string]
    $word = New-Object System.Text.StringBuilder
    $inWord = $false
    $quote = [char]0

    foreach ($ch in $text.ToCharArray()) {
        if ($quote -ne [char]0) {
            if ($ch -eq $quote) { $quote = [char]0 } else { [void]$word.Append($ch) }
            continue
        }
        if ($ch -eq "'" -or $ch -eq '"') { $quote = $ch; $inWord = $true; continue }
        $isBreak = ";|&(){}`n".IndexOf($ch) -ge 0
        if ($isBreak -or [char]::IsWhiteSpace($ch)) {
            if ($inWord) { $words.Add($word.ToString()); [void]$word.Clear(); $inWord = $false }
            if ($isBreak -and $words.Count) {
                $commands.Add($words.ToArray())
                $words.Clear()
            }
            continue
        }
        [void]$word.Append($ch)
        $inWord = $true
    }
    if ($inWord) { $words.Add($word.ToString()) }
    if ($words.Count) { $commands.Add($words.ToArray()) }
    return , $commands
}

function Resolve-Folder([string]$base, [string]$path) {
    if ($path -match '^/([a-zA-Z])(/.*)?$') { $path = "$($Matches[1]):$($Matches[2])/" }
    if ([System.IO.Path]::IsPathRooted($path)) { return $path }
    return [System.IO.Path]::Combine($base, $path)
}

function Get-CurrentBranch([string]$folder) {
    if ($script:switchedTo) { return $script:switchedTo }
    if (-not (Test-Path -LiteralPath $folder)) { return '' }
    $ErrorActionPreference = 'Continue'
    return [string](& git -C $folder branch --show-current 2>$null)
}

function Test-Push([string[]]$rest, [string]$folder) {
    $positional = @()
    $deletes = $false
    for ($i = 0; $i -lt $rest.Count; $i++) {
        $item = $rest[$i]
        if ($item -match '^\d*>{1,2}$') { $i++; continue }
        if ($item -match '^\d*[<>]') { continue }
        if ($PushOptionsWithValue -ccontains $item) { $i++; continue }
        if ($item -like '--force*' -or $item -cmatch '^-[a-zA-Z]*f') {
            Stop-Call 'force-push é proibido neste projeto (CLAUDE.md, seção Git).'
        }
        if (@('--mirror', '--all', '--branches') -ccontains $item) {
            Stop-Call "git push $item também empurra a main e o develop. Faça push só do branch da issue."
        }
        if ($item -ceq '--delete' -or $item -cmatch '^-[a-zA-Z]*d') { $deletes = $true; continue }
        if ($item -like '-*') { continue }
        $positional += $item
    }

    $refs = @($positional | Select-Object -Skip 1)
    if (-not $refs.Count) { $refs = @('HEAD') }
    foreach ($ref in $refs) {
        if ($ref.StartsWith('+')) {
            Stop-Call "o '+' em '$ref' é um force-push, proibido neste projeto (CLAUDE.md, seção Git)."
        }
        $target = ($ref -split ':')[-1] -replace '^refs/heads/', ''
        if ($target -eq 'HEAD' -or $target -eq '@') { $target = Get-CurrentBranch $folder }
        if ($ProtectedBranches -contains $target) {
            $action = if ($deletes) { 'apagar' } else { 'fazer push direto em' }
            Stop-Call "não é permitido $action '$target'. Use um branch feature/ e um PR (CLAUDE.md, seção Git)."
        }
    }
}

function Test-Command([string]$text, [string]$folder, [int]$depth) {
    foreach ($words in (Split-Commands $text)) {
        $start = 0
        while ($start -lt $words.Count -and
            ($Prefixes -contains $words[$start] -or $words[$start] -match '^\w+=')) { $start++ }
        if ($start -ge $words.Count) { continue }
        $name = ($words[$start] -split '[\\/]')[-1] -replace '\.(exe|cmd)$', ''
        $rest = @($words | Select-Object -Skip ($start + 1))

        if ($Shells -contains $name) {
            # Comando dentro de comando, como bash -c "git push -f".
            if ($depth -lt 3) {
                foreach ($inner in $rest) { if ($inner -match '\s') { Test-Command $inner $folder ($depth + 1) } }
            }
        }
        elseif (@('cd', 'pushd', 'Set-Location', 'Push-Location') -contains $name) {
            $path = @($rest | Where-Object { $_ -notlike '-*' })[0]
            if ($path) { $folder = Resolve-Folder $folder $path }
        }
        elseif (@('agy', 'claude') -contains $name) {
            if ($rest -contains '--dangerously-skip-permissions') {
                Stop-Call '--dangerously-skip-permissions é proibido (docs/processo/agy.md). Use --mode auto.'
            }
        }
        elseif ($name -eq 'gh') {
            if ($rest[0] -eq 'pr' -and $rest[1] -eq 'merge' -and $rest -contains '--admin') {
                Stop-Call 'gh pr merge --admin pula a proteção do branch. Espere o CI passar.'
            }
        }
        elseif ($name -eq 'git') {
            $gitFolder = $folder
            $i = 0
            while ($i -lt $rest.Count -and $rest[$i] -like '-*') {
                if ($rest[$i] -ceq '-C' -and $i + 1 -lt $rest.Count) {
                    $gitFolder = Resolve-Folder $gitFolder $rest[$i + 1]
                }
                if ($GitOptionsWithValue -ccontains $rest[$i]) { $i++ }
                $i++
            }
            if ($i -ge $rest.Count) { continue }
            $gitArgs = @($rest | Select-Object -Skip ($i + 1))
            if ($rest[$i] -eq 'push') { Test-Push $gitArgs $gitFolder }
            elseif (@('switch', 'checkout') -contains $rest[$i]) {
                # "git switch develop; git push" ainda não trocou de branch agora.
                $branch = @($gitArgs | Where-Object { $_ -notlike '-*' })[0]
                if ($branch) { $script:switchedTo = $branch }
            }
        }
    }
}

$reader = New-Object System.IO.StreamReader ([Console]::OpenStandardInput()), ([System.Text.Encoding]::UTF8)
$call = $null
try { $call = $reader.ReadToEnd() | ConvertFrom-Json } catch { }
if ($null -eq $call) { Stop-Call 'não consegui ler a chamada, então ela foi barrada.' }

$script:switchedTo = ''
Test-Command ([string]$call.tool_input.command) ([string]$call.cwd) 0
exit 0
