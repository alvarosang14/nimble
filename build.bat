@echo off
rem automatization for build
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\build.ps1" -Installer %*
pause
