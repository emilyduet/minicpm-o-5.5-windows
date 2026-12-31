@echo off
title MiniCPM-o 5.5
cd /d "%~dp0"
if not exist "runtime\python\python.exe" (echo Please run the installer first. & pause & exit /b 1)
"runtime\python\python.exe" -X utf8 start.py %*
echo.
pause
