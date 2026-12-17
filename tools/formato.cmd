@echo off
setlocal
cd /d "%~dp0.."
set "PATH=%PATH%;%USERPROFILE%\.local\bin"
gdformat --check src tests
exit /b %ERRORLEVEL%
