@echo off
chcp 65001 >nul
title Build KL3D-Auto
cd /d "%~dp0"

set CSC=C:\Windows\Microsoft.NET\Framework\v4.0.30319\csc.exe
set VCVARS=C:\Program Files (x86)\Microsoft Visual Studio\2019\BuildTools\VC\Auxiliary\Build\vcvars32.bat

if not exist "%CSC%" (
    echo [LOI] Khong tim thay csc.exe tai %CSC%
    pause
    exit /b 1
)

if not exist "%~dp0bin" mkdir "%~dp0bin"

echo [1/3] Dang kiem tra / build KL3DAuto.Core.dll (C++ x86)...
set SKIP_CORE=0
if exist "%~dp0bin\KL3DAuto.Core.dll" (
    2>nul (>>"%~dp0bin\KL3DAuto.Core.dll" call ) || set SKIP_CORE=1
)
if "%SKIP_CORE%"=="1" (
    echo [INFO] KL3DAuto.Core.dll dang duoc game su dung, giu nguyen ban hien tai va tiep tuc build GUI...
) else if exist "%VCVARS%" (
    call "%VCVARS%" >nul
    cl /nologo /O2 /LD /MT "%~dp0src\KL3DAuto.Core\dllmain.cpp" user32.lib /Fe:"%~dp0bin\KL3DAuto.Core.dll" /Fo:"%~dp0bin\dllmain.obj"
    if errorlevel 1 (
        echo [LOI] Build KL3DAuto.Core.dll that bai!
        pause
        exit /b 1
    )
    del /q "%~dp0bin\dllmain.obj" "%~dp0bin\KL3DAuto.Core.lib" "%~dp0bin\KL3DAuto.Core.exp" 2>nul
) else (
    echo [CANH BAO] Khong tim thay vcvars32.bat, bo qua build KL3DAuto.Core.dll
)

echo [2/3] Dang build KL3DAuto.Bridge.exe (x86, Admin)...
"%CSC%" /nologo /platform:x86 /target:exe /win32manifest:"%~dp0src\app.manifest" /out:"%~dp0bin\KL3DAuto.Bridge.exe" "%~dp0src\KL3DAuto.Bridge\KL3DMemory.cs" "%~dp0src\KL3DAuto.Bridge\Program.cs"
if errorlevel 1 (
    echo [LOI] Build KL3DAuto.Bridge.exe that bai!
    pause
    exit /b 1
)

echo [3/3] Dang build KL3DAuto.Gui.exe (x86, Admin)...
"%CSC%" /nologo /platform:x86 /target:winexe /win32manifest:"%~dp0src\app.manifest" /win32icon:"%~dp0src\LinhNXAuto.ico" /resource:"%~dp0src\LinhNXAuto.ico",LinhNXAuto.ico /r:System.Drawing.dll /r:System.Windows.Forms.dll /r:System.Management.dll /r:System.Security.dll /out:"%~dp0bin\KL3DAuto.Gui.exe" "%~dp0src\KL3DAuto.Gui\MainForm.cs" "%~dp0src\KL3DAuto.Gui\AccountContext.cs" "%~dp0src\KL3DAuto.Gui\LoginProfiles.cs" "%~dp0src\KL3DAuto.Gui\GLogin.cs" "%~dp0src\KL3DAuto.Bridge\KL3DMemory.cs"
if errorlevel 1 (
    echo [LOI] Build KL3DAuto.Gui.exe that bai!
    pause
    exit /b 1
)

echo [OK] Build hoan tat trong thu muc "%~dp0bin"
exit /b 0
