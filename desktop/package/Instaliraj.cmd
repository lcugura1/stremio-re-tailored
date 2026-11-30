@echo off
rem Installs or updates "Stremio (moj)" for the current user.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0desktop\install.ps1"
echo.
pause
