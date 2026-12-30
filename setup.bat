@echo off
REM Opens the launcher window. Steam launch options ("...\setup.bat" %%command%%)
REM pass the game command in as arguments.
cd /d "%~dp0"
if not exist "%~dp0launcher.ps1" (
  echo launcher.ps1 is missing. Extract all the files from the zip into the game folder.
  pause
  exit /b 1
)
start "" /min powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0launcher.ps1" %*
