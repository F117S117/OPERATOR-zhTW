@echo off
chcp 65001 >nul
title OPERATOR zh-TW Installer
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install_operator_zhTW.ps1"
if errorlevel 1 (
    echo.
    echo [ERROR] Installation exited with an error. Check messages above.
    pause
)
