@echo off
rem Testes sem tela. Sem argumentos, roda tudo; com "-a arquivo", so os arquivos dados.
setlocal
cd /d "%~dp0.."
set "ALVOS=%*"
if not defined ALVOS set "ALVOS=-a tests"
rem O gdUnit4 sai com 0 quando o arquivo nao existe, o que passaria por aprovacao.
for %%A in (%ALVOS%) do if not "%%~A"=="-a" if not exist "%%~A" (
    echo Arquivo de teste nao encontrado: %%~A
    exit /b 2
)
rem O import registra as classes novas; sem ele, um class_name recem-criado nao existe.
if not exist .godot mkdir .godot
call tools\godot.cmd --headless --path . --import > .godot\import.log 2>&1
if errorlevel 1 (
    type .godot\import.log
    exit /b 1
)
rem A porta 0 nunca atende: e so para um erro de script nao abrir o depurador e travar.
call tools\godot.cmd --headless --path . -s -d --remote-debug tcp://127.0.0.1:0 res://addons/gdUnit4/bin/GdUnitCmdTool.gd --ignoreHeadlessMode -c -rd .godot/relatorios %ALVOS%
exit /b %ERRORLEVEL%
