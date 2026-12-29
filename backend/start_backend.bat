@echo off
title NatureVerse AI Backend (Port 8000)
cd /d "%~dp0"

echo Configuring ADB reverse tunnel (if Android device/emulator is connected)...
set ADB_EXE=%LOCALAPPDATA%\Android\sdk\platform-tools\adb.exe
if exist "%ADB_EXE%" (
    "%ADB_EXE%" reverse tcp:8000 tcp:8000 >nul 2>&1
)

echo Starting NatureVerse FastAPI AI Server on http://0.0.0.0:8000 ...
python -m uvicorn app:app --host 0.0.0.0 --port 8000
pause
