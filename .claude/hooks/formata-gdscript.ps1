# Formata com gdformat cada .gd que o Claude edita, para os testes dele já
# nascerem limpos. O código do AGY não passa por aqui: quem o confere é a
# skill verificar-entrega.
#
# Este arquivo precisa do BOM: sem ele, o PowerShell 5.1 estraga os acentos.

[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false
$reader = New-Object System.IO.StreamReader ([Console]::OpenStandardInput()), ([System.Text.Encoding]::UTF8)
$call = $reader.ReadToEnd() | ConvertFrom-Json
$file = [string]$call.tool_input.file_path

if ($file -notlike '*.gd' -or -not (Test-Path -LiteralPath $file)) { exit 0 }
# Antes da E0 o gdtoolkit ainda não existe, e isso não é um erro.
if (-not (Get-Command gdformat -ErrorAction SilentlyContinue)) { exit 0 }

$output = & gdformat $file 2>&1 | Out-String
if ($LASTEXITCODE -ne 0) {
    # A saída 2 devolve a mensagem ao Claude; em geral é erro de sintaxe no .gd.
    [Console]::Error.WriteLine("gdformat falhou em ${file}:`n$output")
    exit 2
}
exit 0
