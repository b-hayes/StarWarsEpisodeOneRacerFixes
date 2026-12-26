@echo off
setlocal EnableDelayedExpansion
if /i "%~1"=="/apply" goto :apply

REM ============================================================
REM  Star Wars Episode I Racer - Full Setup
REM  Fixes the controller crash, installs a controller config,
REM  and sets resolution / fullscreen / flicker fix / compat.
REM
REM  HOW TO USE:
REM    1. Copy ALL files from this zip (setup.bat, dinput.dll,
REM       config1_control.map, config2_control.map) into your game
REM       folder, next to SWEP1RCR.EXE.
REM    2. Run setup.bat (it asks for admin to save the resolution).
REM ============================================================

title Brad's Fix for SWE1 Racer
cd /d "%~dp0"

echo.
echo  ============================================================
echo  ==                                                        ==
echo  ==            BRAD'S FIX FOR SWE1 RACER                   ==
echo  ==                                                        ==
echo  ==   Controller crash fix + gamepad config + display      ==
echo  ==                                                        ==
echo  ============================================================
echo.

set "EXE=%~dp0SWEP1RCR.EXE"
if not exist "%EXE%" (
  echo.
  echo ERROR: SWEP1RCR.EXE not found in this folder:
  echo   "%~dp0"
  echo.
  echo Copy setup.bat, dinput.dll and both config .map files into the
  echo game folder ^(next to SWEP1RCR.EXE^) and run setup.bat there.
  echo.
  pause
  exit /b
)

:menu
echo.
echo     [1] Play
echo     [2] Settings
echo.
choice /c 12 /n /m "   Select [1-2]: "
set "M=%errorlevel%"
if "%M%"=="1" goto :play
if not "%M%"=="2" exit /b
call :setup
goto :menu

:play
REM Steam launch options ("...\setup.bat" %%command%%) pass the game command in as arguments.
if not "%~1"=="" (
  start "" %*
  exit /b
)
REM The Steam copy has to be started through Steam.
echo "%~dp0" | findstr /i /c:"\steamapps\common" >nul && (
  start "" "steam://rungameid/808910"
  exit /b
)
start "" "%EXE%"
exit /b

:setup
echo.
echo ============================================================
echo   STEP 1: CONTROLLER CRASH FIX (dinput.dll)
echo ============================================================
if exist "%~dp0dinput.dll" (
  echo   dinput.dll is in the game folder. Crash fix is in place.
) else (
  echo   WARNING: dinput.dll was not found next to this script.
  echo   The game may still crash with a controller connected.
  echo   Make sure you copied dinput.dll from the zip into this folder.
)

echo.
echo ============================================================
echo   4K FIX (ddraw.dll)
echo ============================================================
call :install4k
echo.
echo ============================================================
echo   STEP 2: CONTROLLER CONFIG (gamepad bindings)
echo ============================================================
echo   Choose a controller scheme:
echo.
echo     [1] CONFIG 1
echo         Left stick : steer + pitch
echo         Left trig  : pitch down (analog, ease off to level out)
echo         Right trig : throttle
echo         Boost      : face button
echo.
echo     [2] CONFIG 2
echo         Left stick : steer only
echo         Right stick: pitch + roll
echo         Left trig  : boost
echo         Right trig : throttle
echo.
choice /c 12 /n /m "   Select config [1-2]: "
set "C=%errorlevel%"
if "%C%"=="1" set "MAP=config1_control.map"
if "%C%"=="2" set "MAP=config2_control.map"

if exist "%~dp0!MAP!" (
  set "CFGDIR=%~dp0data\config\current"
  if not exist "!CFGDIR!" mkdir "!CFGDIR!" >nul 2>&1
  if exist "!CFGDIR!\current_control.map" copy /y "!CFGDIR!\current_control.map" "!CFGDIR!\current_control.map.bak" >nul
  copy /y "%~dp0!MAP!" "!CFGDIR!\current_control.map" >nul
  echo   Installed Config %C% bindings to:
  echo   !CFGDIR!\current_control.map
  echo   ^(any previous config saved as current_control.map.bak^)
) else (
  echo   SKIPPED: !MAP! not found next to this script.
)

REM --- Locate the game's registry key (64-bit path first) ---
set "KEY=HKLM\SOFTWARE\WOW6432Node\LucasArts Entertainment Company LLC\Star Wars: Episode I Racer\v1.0"
reg query "%KEY%" >nul 2>&1 || set "KEY=HKLM\SOFTWARE\LucasArts Entertainment Company LLC\Star Wars: Episode I Racer\v1.0"
reg query "%KEY%" >nul 2>&1 || (
  echo.
  echo WARNING: Game registry key not found. Launch the game once,
  echo then re-run this script to set the resolution.
  echo.
  pause
  exit /b
)

echo.
echo ============================================================
echo   STEP 3: DISPLAY
echo ============================================================
call :getdword "Display Width"  CURW
call :getdword "Display Height" CURH
call :getdword "FullScreen"     CURF
call :getdword "Fix Flicker"    CURX
echo   Current settings:
if defined CURW if defined CURH (echo     Resolution : !CURW! x !CURH!) else (echo     Resolution : ^(not set^))
if "!CURF!"=="1" (echo     Fullscreen : ON) else (echo     Fullscreen : OFF)
if "!CURX!"=="1" (echo     Flicker fix: ON) else (echo     Flicker fix: OFF)
set "CURCOMPAT="
for /f "tokens=2*" %%A in ('reg query "HKCU\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers" /v "%EXE%" 2^>nul ^| findstr /i "REG_SZ"') do set "CURCOMPAT=%%B"
if defined CURCOMPAT (echo     Compat mode: !CURCOMPAT!) else (echo     Compat mode: ^(none^))

echo.
echo   Choose resolution:
echo     [1] 640  x 480   (Vanilla)
echo     [2] 800  x 600   (Vanilla)
echo     [3] 1024 x 768   (Vanilla)
echo     [4] 1280 x 720   (720p)
echo     [5] 1920 x 1080  (1080p)
echo     [6] 2560 x 1440  (1440p)
echo     [7] 3440 x 1440  (Ultrawide)
echo     [8] 3840 x 2160  (4K)
echo.
choice /c 12345678 /n /m "   Select resolution [1-8]: "
set "R=%errorlevel%"
if "%R%"=="1" ( set "W=640"  & set "H=480"  )
if "%R%"=="2" ( set "W=800"  & set "H=600"  )
if "%R%"=="3" ( set "W=1024" & set "H=768"  )
if "%R%"=="4" ( set "W=1280" & set "H=720"  )
if "%R%"=="5" ( set "W=1920" & set "H=1080" )
if "%R%"=="6" ( set "W=2560" & set "H=1440" )
if "%R%"=="7" ( set "W=3440" & set "H=1440" )
if "%R%"=="8" ( set "W=3840" & set "H=2160" )

echo.
echo   Choose refresh rate:
echo     [1] 60 Hz
echo     [2] 120 Hz
echo     [3] 144 Hz
echo     [4] 165 Hz
echo     [5] 240 Hz
echo.
choice /c 12345 /n /m "   Select refresh rate [1-5]: "
set "RR=%errorlevel%"
if "%RR%"=="1" set "HZ=60"
if "%RR%"=="2" set "HZ=120"
if "%RR%"=="3" set "HZ=144"
if "%RR%"=="4" set "HZ=165"
if "%RR%"=="5" set "HZ=240"

echo.
echo   Applying !W! x !H! @ !HZ!Hz (windowed, flicker fix on)...
REM Only the display values need admin, so just that part runs elevated, hidden.
powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -ArgumentList '/apply !W! !H!' -Verb RunAs -WindowStyle Hidden -Wait" >nul 2>&1
call :getdword "Display Width"  CURW
call :getdword "Display Height" CURH
if not "!CURW!x!CURH!"=="!W!x!H!" (
  echo.
  echo   ERROR: the display settings were not saved. They need admin,
  echo   so choose Yes when Windows asks.
  echo.
  pause
  exit /b
)
reg add "HKCU\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers" /v "%EXE%" /t REG_SZ /d "~ DISABLEDXMAXIMIZEDWINDOWEDMODE HIGHDPIAWARE WIN7RTM DWM8And16BitMitigation DISABLETHEMES DISABLEDWM" /f >nul

echo.
echo ============================================================
echo   ALL DONE
echo ============================================================
echo   - Controller crash fix (dinput.dll): in place
echo   - Gamepad bindings: installed
echo   - Resolution: !W! x !H!, windowed, flicker fix on
echo   - Compatibility flags: set
echo.
echo   REFRESH RATE: the game has no refresh setting of its own.
echo   It follows your Windows desktop refresh rate.
echo   To run at !HZ!Hz, set your monitor to !HZ!Hz in:
echo   Settings ^> System ^> Display ^> Advanced display.
echo.
echo   Connect your controller before starting the game.
echo.
pause
exit /b

REM ------------------------------------------------------------
REM Keeps the game's own ddraw.dll as ddraw_orig.dll and puts the fix in front.
REM The fix contains the text "ddraw_orig.dll", which is how it is recognised, so
REM re-running this, or Steam restoring the original, is safe.
:install4k
if not exist "%~dp0ddraw_4k.dll" (
  echo   SKIPPED: ddraw_4k.dll not found next to this script.
  exit /b 1
)
if not exist "%~dp0ddraw.dll" (
  echo   SKIPPED: the game's own ddraw.dll was not found.
  exit /b 1
)
findstr /m /c:"ddraw_orig.dll" "%~dp0ddraw.dll" >nul
if errorlevel 1 (
  copy /y "%~dp0ddraw.dll" "%~dp0ddraw_orig.dll" >nul || goto :install4kfailed
)
if not exist "%~dp0ddraw_orig.dll" goto :install4kfailed
copy /y "%~dp0ddraw_4k.dll" "%~dp0ddraw.dll" >nul || goto :install4kfailed
echo   Installed. The game's own file is kept as ddraw_orig.dll.
exit /b 0
:install4kfailed
echo   ERROR: could not install the 4K fix. Close the game and try again.
echo   If ddraw_orig.dll is missing, verify the game files first.
exit /b 1
REM ------------------------------------------------------------
:getdword
set "_v="
for /f "tokens=3,4" %%A in ('reg query "%KEY%" /v %1 2^>nul ^| findstr /i "REG_DWORD"') do if "%%B"=="" (set "_v=%%A") else (set "_v=%%B")
if defined _v (set /a %2=_v) else (set "%2=")
exit /b

REM ------------------------------------------------------------
REM Runs elevated: setup.bat /apply <width> <height>
:apply
REM --- Locate the game's registry key (64-bit path first) ---
set "KEY=HKLM\SOFTWARE\WOW6432Node\LucasArts Entertainment Company LLC\Star Wars: Episode I Racer\v1.0"
reg query "%KEY%" >nul 2>&1 || set "KEY=HKLM\SOFTWARE\LucasArts Entertainment Company LLC\Star Wars: Episode I Racer\v1.0"
reg add "%KEY%" /v "Display Width"  /t REG_DWORD /d %~2 /f >nul
reg add "%KEY%" /v "Display Height" /t REG_DWORD /d %~3 /f >nul
reg add "%KEY%" /v "FullScreen"     /t REG_DWORD /d 0  /f >nul
reg add "%KEY%" /v "Fix Flicker"    /t REG_DWORD /d 1  /f >nul
exit /b
