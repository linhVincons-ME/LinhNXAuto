@echo off
chcp 65001 >nul
title KL3D-Auto Launcher
cd /d "%~dp0"

if not exist "%~dp0bin\KL3DAuto.Gui.exe" (
    echo [INFO] Chua thay KL3DAuto.Gui.exe, dang tien hanh build...
    call "%~dp0Build_Auto.bat"
)

start "" "%~dp0bin\KL3DAuto.Gui.exe"
exit /b 0
