@echo off
rem Formata o codigo. Sem argumentos, src e tests; com argumentos, so os caminhos dados.
setlocal
cd /d "%~dp0.."
set "PATH=%PATH%;%USERPROFILE%\.local\bin"
set "ALVOS=%*"
if not defined ALVOS set "ALVOS=src tests"
gdformat %ALVOS%
exit /b %ERRORLEVEL%
