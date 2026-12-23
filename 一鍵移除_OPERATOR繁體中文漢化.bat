@echo off
chcp 65001 >nul
title OPERATOR zh-TW Uninstaller
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0uninstall_operator_zhTW.ps1"
if errorlevel 1 (
    echo.
    echo [ERROR] Uninstall exited with an error. Check messages above.
    pause
)
