@echo off
setlocal
cd /d "%~dp0.."
set "PATH=%PATH%;%USERPROFILE%\.local\bin"
gdlint src tests
exit /b %ERRORLEVEL%
