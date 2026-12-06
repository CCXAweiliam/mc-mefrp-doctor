@echo off
chcp 65001 >nul
title MC Java x ME Frp V5 联机排错一键体检
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0mc-mefrp-doctor.ps1"
echo.
pause
