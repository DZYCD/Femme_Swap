@echo off
chcp 65001 >nul
title femme_swap - restore save
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0restore_save.ps1" %*
echo.
pause
