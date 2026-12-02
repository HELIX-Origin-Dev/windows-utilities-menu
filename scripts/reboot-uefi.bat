@echo off
setlocal
call "%~dp0_common.bat" banner "Reboot to UEFI / BIOS Firmware"

if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would prompt for confirmation and execute shutdown.exe /r /fw /t 0 ^(elevated^).
    endlocal
    exit /b 0
)

echo WARNING: This will immediately restart your computer directly into the
echo UEFI / BIOS firmware settings screen. Save any open work before continuing.
echo.
choice /c YN /n /m "Proceed with reboot to UEFI / BIOS now? [Y/N]: "
if errorlevel 2 (
    echo.
    echo [CANCELLED] Reboot aborted.
    if not "%WUM_NO_PAUSE%"=="1" timeout /t 2 /nobreak >nul
    endlocal
    exit /b 0
)

REM Elevate only after the user explicitly confirmed
net session >nul 2>&1
if not %errorlevel%==0 (
    call "%~dp0_common.bat" find_pwsh
    if not defined WUM_PS_EXE (
        echo [ERROR] Could not locate PowerShell for elevation.
        if not "%WUM_NO_PAUSE%"=="1" pause
        endlocal & exit /b 1
    )
    echo Requesting Administrator privileges to trigger UEFI reboot...
    "%WUM_PS_EXE%" -NoProfile -Command "Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\shutdown.exe') -ArgumentList '/r','/fw','/t','0' -Verb RunAs"
    endlocal
    exit /b 0
)

"%SystemRoot%\System32\shutdown.exe" /r /fw /t 0
if errorlevel 1 (
    echo.
    echo [ERROR] Failed to schedule UEFI reboot. This PC may be using Legacy BIOS instead of UEFI.
    pause
)
endlocal
