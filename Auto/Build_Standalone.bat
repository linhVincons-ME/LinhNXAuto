@echo off
chcp 65001 >nul
title Build LinhNXAuto Standalone (.exe duy nhat)
cd /d "%~dp0"

set "CSC=%SystemRoot%\Microsoft.NET\Framework\v4.0.30319\csc.exe"
set "OUT_DIR=%~dp0..\Release"
set "OUT_EXE=%OUT_DIR%\LinhNXAuto.exe"
set "PAYLOAD=%TEMP%\LinhNXAuto.payload.gz"

if not exist "%CSC%" (
    echo [LOI] Khong tim thay csc.exe tai %CSC%
    pause
    exit /b 1
)

if not exist "%~dp0bin\KL3DAuto.Core.dll" (
    echo [INFO] Chua co bin\KL3DAuto.Core.dll, chay Build_Auto.bat truoc...
    call "%~dp0Build_Auto.bat"
    if errorlevel 1 exit /b 1
)

if not exist "%OUT_DIR%" mkdir "%OUT_DIR%"

echo [1/2] Dang dong goi KL3DAuto.Core.dll va toan bo thu muc lua/ vao payload...
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "$root = '%~dp0'; $out = '%PAYLOAD%';" ^
    "$items = @();" ^
    "$items += [pscustomobject]@{ Rel = 'KL3DAuto.Core.dll'; Full = (Join-Path $root 'bin\KL3DAuto.Core.dll') };" ^
    "$fl = Join-Path $root 'bin\fashion_list.txt';" ^
    "if (Test-Path $fl) { $items += [pscustomobject]@{ Rel = 'fashion_list.txt'; Full = $fl } };" ^
    "$luaRoot = Join-Path $root 'lua';" ^
    "Get-ChildItem -Path $luaRoot -Recurse -File -Filter '*.lua' | ForEach-Object {" ^
    "  $rel = 'lua\' + $_.FullName.Substring($luaRoot.Length + 1);" ^
    "  $items += [pscustomobject]@{ Rel = $rel; Full = $_.FullName };" ^
    "};" ^
    "$luaData = Join-Path $luaRoot 'data';" ^
    "if (Test-Path $luaData) {" ^
    "  Get-ChildItem -Path $luaData -File -Filter '*.txt' | ForEach-Object {" ^
    "    $rel = 'lua\data\' + $_.Name;" ^
    "    $items += [pscustomobject]@{ Rel = $rel; Full = $_.FullName };" ^
    "  };" ^
    "};" ^
    "$fs = [System.IO.File]::Create($out);" ^
    "$gz = New-Object System.IO.Compression.GZipStream($fs, [System.IO.Compression.CompressionMode]::Compress);" ^
    "$bw = New-Object System.IO.BinaryWriter($gz, [System.Text.Encoding]::UTF8);" ^
    "$bw.Write([int]$items.Count);" ^
    "foreach ($it in $items) { $bytes = [System.IO.File]::ReadAllBytes($it.Full); $bw.Write([string]$it.Rel); $bw.Write([int]$bytes.Length); $bw.Write($bytes); }" ^
    "$bw.Flush(); $bw.Close(); $gz.Close(); $fs.Close();" ^
    "Write-Host ('[INFO] Da dong goi ' + $items.Count + ' file (' + (Get-Item $out).Length + ' bytes).')"
if errorlevel 1 (
    echo [LOI] Dong goi payload that bai!
    pause
    exit /b 1
)

echo [2/2] Dang build 1 file .exe duy nhat: "%OUT_EXE%" ...
"%CSC%" /nologo /optimize+ /platform:x86 /target:winexe ^
    /win32manifest:"%~dp0src\app.manifest" ^
    /win32icon:"%~dp0src\LinhNXAuto.ico" ^
    /resource:"%~dp0src\LinhNXAuto.ico",LinhNXAuto.ico ^
    /resource:"%PAYLOAD%",LinhNXAuto.payload.gz ^
    /r:System.Drawing.dll /r:System.Windows.Forms.dll /r:System.Management.dll /r:System.Security.dll /r:System.IO.Compression.dll ^
    /out:"%OUT_EXE%" ^
    "%~dp0src\KL3DAuto.Gui\MainForm.cs" ^
    "%~dp0src\KL3DAuto.Gui\MainForm.Hotkey.cs" ^
    "%~dp0src\KL3DAuto.Gui\Hotkeys.cs" ^
    "%~dp0src\KL3DAuto.Gui\AccountContext.cs" ^
    "%~dp0src\KL3DAuto.Gui\IdleGuard.cs" ^
    "%~dp0src\KL3DAuto.Gui\ErrorLog.cs" ^
    "%~dp0src\KL3DAuto.Gui\LogPack.cs" ^
    "%~dp0src\KL3DAuto.Gui\LoginProfiles.cs" ^
    "%~dp0src\KL3DAuto.Gui\GLogin.cs" ^
    "%~dp0src\KL3DAuto.Gui\ShutdownGuard.cs" ^
    "%~dp0src\KL3DAuto.Gui\EmbeddedRuntime.cs" ^
    "%~dp0src\KL3DAuto.Bridge\KL3DMemory.cs"
set "ERR=%ERRORLEVEL%"
del /q "%PAYLOAD%" 2>nul
if not "%ERR%"=="0" (
    echo [LOI] Build LinhNXAuto.exe that bai!
    pause
    exit /b 1
)

if exist "%~dp0Update_LinhNXAuto.bat" copy /y "%~dp0Update_LinhNXAuto.bat" "%OUT_DIR%\Update_LinhNXAuto.bat" >nul
if exist "%~dp0Update_LinhNXAuto.ps1" copy /y "%~dp0Update_LinhNXAuto.ps1" "%OUT_DIR%\Update_LinhNXAuto.ps1" >nul
if exist "%~dp0update_config.example.ini" copy /y "%~dp0update_config.example.ini" "%OUT_DIR%\update_config.example.ini" >nul

echo [OK] Da xuat phan mem doc lap tai: "%OUT_EXE%"
echo [OK] Da kem file cap nhat trong: "%OUT_DIR%"
exit /b 0
