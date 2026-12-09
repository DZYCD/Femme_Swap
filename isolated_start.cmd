@echo off
chcp 65001 >nul
title femme_swap - isolated start
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0isolated_start.ps1" %*
echo.
pause
