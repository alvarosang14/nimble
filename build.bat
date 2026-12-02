@echo off
rem Doble clic: compila Nimble y genera el instalador (out\NimbleSetup-*.exe)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\build.ps1" -Installer %*
pause
