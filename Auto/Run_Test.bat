@echo off
chcp 65001 >nul
rem Chay toan bo test cua Auto. Khong mo game, khong dung game dang chay.
rem Vi du: Run_Test.bat --game "D:\KiemLong3D" --phu --dot-bien
cd /d "%~dp0"
where python >nul 2>nul || (echo [LOI] Can Python 3 & exit /b 3)
python -I tests\run_tests.py %*
exit /b %errorlevel%
