@echo off
rem Acha o Godot: GODOT_BIN vence, para o CI e outras maquinas; senao, o que o winget instalou.
if not defined GODOT_BIN set "GODOT_BIN=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe"
"%GODOT_BIN%" %*
exit /b %ERRORLEVEL%
