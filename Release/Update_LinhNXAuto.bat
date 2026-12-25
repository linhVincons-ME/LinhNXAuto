@echo off
chcp 65001 >nul
setlocal EnableExtensions
title Cap nhat & Tu Build LinhNXAuto

rem ============================================================================
rem  Update_LinhNXAuto.bat
rem    Update_LinhNXAuto.bat          : Tu tai ban moi & tu build LinhNXAuto.exe
rem    Update_LinhNXAuto.bat /thu     : Chi kiem tra co ban moi hay khong
rem    Update_LinhNXAuto.bat /force   : Ep tai lai & build lai
rem ============================================================================

set "APP_DIR=%~dp0"
if "%APP_DIR:~-1%"=="\" set "APP_DIR=%APP_DIR:~0,-1%"
set "PS_SRC=%APP_DIR%\Update_LinhNXAuto.ps1"

if not exist "%PS_SRC%" (
    echo [LOI] Khong tim thay file Update_LinhNXAuto.ps1 cung thu muc!
    pause
    exit /b 1
)

rem Chep script sang %TEMP% de khi cap nhat khong bi khoa chinh no
set "PS_TMP=%TEMP%\LinhNXAuto_Update_%RANDOM%.ps1"
copy /y "%PS_SRC%" "%PS_TMP%" >nul

set "PS_ARGS="
if /i "%~1"=="/thu" set "PS_ARGS=-CheckOnly"
if /i "%~1"=="/dry" set "PS_ARGS=-CheckOnly"
if /i "%~1"=="/force" set "PS_ARGS=-Force"
if /i "%~2"=="/force" set "PS_ARGS=-Force"

powershell -NoProfile -ExecutionPolicy Bypass -File "%PS_TMP%" -AppDir "%APP_DIR%" %PS_ARGS%
set "ERR=%ERRORLEVEL%"
del /q "%PS_TMP%" 2>nul

echo.
if not "%ERR%"=="0" (
    echo [LOI] Cap nhat that bai (ma loi %ERR%).
)
pause
exit /b %ERR%
