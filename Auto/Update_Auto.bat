@echo off
chcp 65001 >nul
rem git pull co the ghi de chinh file nay khi dang chay => chay ban sao trong %TEMP%.
if not defined LNX_UPD_ROOT (
    set "LNX_UPD_ROOT=%~dp0"
    copy /y "%~f0" "%TEMP%\LinhNXAuto_Update.bat" >nul
    "%TEMP%\LinhNXAuto_Update.bat" %*
)
setlocal EnableExtensions EnableDelayedExpansion
title Cap nhat LinhNXAuto
cd /d "%LNX_UPD_ROOT%"

rem ============================================================================
rem  Update_Auto.bat - cap nhat LinhNXAuto ban moi nhat tu GitHub (origin/main)
rem    Update_Auto.bat        : cap nhat that
rem    Update_Auto.bat /thu   : chi xem co gi moi, KHONG thay doi gi
rem  (ban sao chay o %TEMP%\LinhNXAuto_Update.bat, thu muc Auto nam trong bien LNX_UPD_ROOT)
rem  Quy trinh:
rem    1. Kiem tra git, lay thong tin moi (git fetch).
rem    2. Sua doi ma nguon chua commit: hoi truoc, chi cat tam (git stash) khi dong y.
rem    3. Dong Auto dang chay (dong binh thuong de Auto tu luu cau hinh).
rem    4. Sao luu exe/dll cu thanh *.prev; Core dang bi game giu thi doi ten de khong chan cap nhat.
rem    5. git pull --ff-only (khong ep, khong xoa gi).
rem    6. Build lai (Build_Auto.bat), mo lai Auto, in tom tat.
rem  bin\KL3DAuto.ini (cau hinh nhan vat) luon duoc giu nguyen cua ban.
rem ============================================================================

set DRY=0
if /i "%~1"=="/thu" set DRY=1
if /i "%~1"=="/dry" set DRY=1

where git >nul 2>nul
if errorlevel 1 (
    echo [LOI] Khong tim thay git. Cai Git for Windows: https://git-scm.com/download/win
    pause
    exit /b 1
)
git rev-parse --is-inside-work-tree >nul 2>nul
if errorlevel 1 (
    echo [LOI] Thu muc nay khong phai kho git, khong cap nhat duoc.
    pause
    exit /b 1
)

for /f "delims=" %%b in ('git rev-parse --abbrev-ref HEAD') do set BRANCH=%%b
if /i not "%BRANCH%"=="main" (
    echo [LOI] Dang o nhanh "%BRANCH%", Update chi chay tren nhanh main.
    pause
    exit /b 1
)

echo [1/6] Dang lay thong tin ban moi tu GitHub...
git fetch origin main
if errorlevel 1 (
    echo [LOI] Khong ket noi duoc GitHub. Kiem tra mang roi chay lai.
    pause
    exit /b 1
)
for /f "delims=" %%h in ('git rev-parse HEAD') do set OLDHEAD=%%h
for /f "delims=" %%h in ('git rev-parse origin/main') do set NEWHEAD=%%h
set BEHIND=0
for /f "delims=" %%n in ('git rev-list --count HEAD..origin/main') do set BEHIND=%%n

if "%BEHIND%"=="0" (
    echo [OK] Ban dang dung da la ban moi nhat ^(%OLDHEAD:~0,7%^).
) else (
    echo.
    echo Co %BEHIND% ban cap nhat moi:
    git log --oneline HEAD..origin/main
    echo.
    echo File thay doi:
    git diff --stat HEAD origin/main
)

if "%DRY%"=="1" (
    echo.
    echo [CHE DO THU] Khong thay doi gi. Bo /thu de cap nhat that.
    pause
    exit /b 0
)

rem ---------------------------------------------------------------------------
echo.
echo [2/6] Kiem tra sua doi chua commit...
set LOCAL=0
for /f "delims=" %%l in ('git status --porcelain --untracked-files=no ^| findstr /v /i /c:"bin/KL3DAuto.ini" /c:"bin/KL3DAuto.Gui.exe" /c:"bin/KL3DAuto.Core.dll" /c:"bin/KL3DAuto.Bridge.exe"') do (
    set /a LOCAL+=1
    echo     %%l
)
set STASHED=0
if not "%LOCAL%"=="0" (
    echo [CANH BAO] Co %LOCAL% file ma nguon da sua nhung chua commit ^(liet ke o tren^).
    echo   Y = cat tam cac sua doi nay ^(git stash^) roi cap nhat. Lay lai sau bang lenh: git stash pop
    echo   N = dung lai, khong lam gi.
    choice /c YN /n /m "Cat tam va tiep tuc? [Y/N]: "
    if errorlevel 2 (
        echo Da dung. Khong co gi thay doi.
        pause
        exit /b 1
    )
    git stash push -m "Update_Auto %DATE% %TIME%" -- ":/" ":(exclude)bin/KL3DAuto.ini" ":(exclude)bin/KL3DAuto.Gui.exe" ":(exclude)bin/KL3DAuto.Core.dll" ":(exclude)bin/KL3DAuto.Bridge.exe"
    if errorlevel 1 (
        echo [LOI] Khong cat tam duoc. Da dung, khong co gi thay doi.
        pause
        exit /b 1
    )
    set STASHED=1
)

rem ---------------------------------------------------------------------------
echo.
echo [3/6] Dong Auto dang chay...
set WASRUNNING=0
tasklist /fi "IMAGENAME eq KL3DAuto.Gui.exe" 2>nul | find /i "KL3DAuto.Gui.exe" >nul
if not errorlevel 1 (
    set WASRUNNING=1
    taskkill /im KL3DAuto.Gui.exe >nul 2>nul
    for /l %%i in (1,1,15) do (
        tasklist /fi "IMAGENAME eq KL3DAuto.Gui.exe" 2>nul | find /i "KL3DAuto.Gui.exe" >nul
        if not errorlevel 1 timeout /t 1 /nobreak >nul
    )
    tasklist /fi "IMAGENAME eq KL3DAuto.Gui.exe" 2>nul | find /i "KL3DAuto.Gui.exe" >nul
    if not errorlevel 1 (
        echo [CANH BAO] Auto chua tu dong. Hay dong Auto bang tay ^(de Auto luu cau hinh^) roi bam phim bat ky.
        pause
        tasklist /fi "IMAGENAME eq KL3DAuto.Gui.exe" 2>nul | find /i "KL3DAuto.Gui.exe" >nul
        if not errorlevel 1 (
            echo [LOI] Auto van dang chay, dung cap nhat.
            goto :restore_stash_fail
        )
    )
    echo     Da dong Auto.
) else (
    echo     Auto khong chay.
)

rem ---------------------------------------------------------------------------
echo.
echo [4/6] Sao luu ban cu, don file thua...
copy /y "bin\KL3DAuto.ini" "%TEMP%\LinhNXAuto_KL3DAuto.ini.bak" >nul 2>nul
for %%f in (bin\KL3DAuto.Gui.old.exe bin\KL3DAuto.Gui.tach.exe bin\KL3DAuto.Gui.prev2.exe bin\KL3DAuto.Gui.prev3.exe bin\KL3DAuto.Core.prev2.dll bin\KL3DAuto.Core.cu*.dll bin\KL3DAuto.Bridge.prev.exe) do del /q "%%f" >nul 2>nul
for %%f in (bin\KL3DAuto.Gui.prev.exe bin\KL3DAuto.Core.prev.dll) do del /q "%%f" >nul 2>nul
if exist "bin\KL3DAuto.Gui.exe" copy /y "bin\KL3DAuto.Gui.exe" "bin\KL3DAuto.Gui.prev.exe" >nul 2>nul
if exist "bin\KL3DAuto.Bridge.exe" copy /y "bin\KL3DAuto.Bridge.exe" "bin\KL3DAuto.Bridge.prev.exe" >nul 2>nul
set CORELOCKED=0
if exist "bin\KL3DAuto.Core.dll" (
    2>nul (>>"bin\KL3DAuto.Core.dll" call ) || set CORELOCKED=1
)
if "%CORELOCKED%"=="1" (
    rem Game dang giu Core: doi ten (Windows cho phep), game van chay binh thuong voi Core cu.
    set CUNAME=KL3DAuto.Core.cu%RANDOM%.dll
    ren "bin\KL3DAuto.Core.dll" "!CUNAME!"
    if errorlevel 1 (
        echo [LOI] Khong doi ten duoc KL3DAuto.Core.dll dang bi game giu.
        goto :restore_stash_fail
    )
    if not exist "bin\KL3DAuto.Core.prev.dll" copy /y "bin\!CUNAME!" "bin\KL3DAuto.Core.prev.dll" >nul 2>nul
    echo     Core dang duoc game dung: doi ten thanh bin\!CUNAME! ^(tu xoa o lan cap nhat sau^).
) else (
    if exist "bin\KL3DAuto.Core.dll" copy /y "bin\KL3DAuto.Core.dll" "bin\KL3DAuto.Core.prev.dll" >nul 2>nul
)
rem File build ra (exe/dll) se duoc build lai => tra ve ban trong git de pull khong vuong. Cau hinh .ini cua ban luu tam o tren.
git checkout -- bin/KL3DAuto.Gui.exe bin/KL3DAuto.Core.dll bin/KL3DAuto.Bridge.exe bin/KL3DAuto.ini >nul 2>nul

rem ---------------------------------------------------------------------------
echo.
echo [5/6] Cap nhat ma nguon...
set PULLFAIL=0
if not "%BEHIND%"=="0" (
    git pull --ff-only origin main
    if errorlevel 1 set PULLFAIL=1
)
copy /y "%TEMP%\LinhNXAuto_KL3DAuto.ini.bak" "bin\KL3DAuto.ini" >nul 2>nul
if "%PULLFAIL%"=="1" (
    echo [LOI] Khong cap nhat thang duoc ^(may nay co commit rieng chua co tren GitHub^).
    echo       Khong co gi bi xoa. Hay bao lai de duoc gop code.
    goto :restore_stash_fail
)

rem ---------------------------------------------------------------------------
echo.
echo [6/6] Build lai...
call "%LNX_UPD_ROOT%Build_Auto.bat"
set BUILDERR=%ERRORLEVEL%
cd /d "%LNX_UPD_ROOT%"
if not "%BUILDERR%"=="0" (
    echo [CANH BAO] Build loi - dung lai ban exe/dll trong git ^(da cap nhat^).
    git checkout -- bin/KL3DAuto.Gui.exe bin/KL3DAuto.Core.dll bin/KL3DAuto.Bridge.exe >nul 2>nul
)

if "%STASHED%"=="1" (
    git stash pop
    if errorlevel 1 echo [CANH BAO] Sua doi cua ban van nam trong git stash, lay lai bang: git stash pop
)

echo.
echo ================== TOM TAT ==================
for /f "delims=" %%h in ('git rev-parse --short HEAD') do set NOWHEAD=%%h
if "%BEHIND%"=="0" (
    echo  Ma nguon: da moi nhat ^(%NOWHEAD%^), da build lai.
) else (
    echo  Ma nguon: %OLDHEAD:~0,7% -^> %NOWHEAD% ^(%BEHIND% ban cap nhat^)
)
echo  Cau hinh bin\KL3DAuto.ini: giu nguyen.
echo  Ban cu: bin\KL3DAuto.Gui.prev.exe, bin\KL3DAuto.Core.prev.dll
if "%CORELOCKED%"=="1" (
    echo  LUU Y: game dang mo van dung Core cu. Tat va mo lai game de dung Core moi.
)
echo =============================================
echo.
echo Dang mo lai Auto...
start "" "%LNX_UPD_ROOT%bin\KL3DAuto.Gui.exe"
timeout /t 5 >nul
exit /b 0

:restore_stash_fail
copy /y "%TEMP%\LinhNXAuto_KL3DAuto.ini.bak" "bin\KL3DAuto.ini" >nul 2>nul
if "%STASHED%"=="1" (
    git stash pop
    if errorlevel 1 echo [CANH BAO] Sua doi cua ban van nam trong git stash, lay lai bang: git stash pop
)
if "%WASRUNNING%"=="1" start "" "%LNX_UPD_ROOT%bin\KL3DAuto.Gui.exe"
pause
exit /b 1
