@echo off
setlocal
call "%~dp0_common.bat" banner "WinGet - Check Available Package Upgrades"

if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would run winget.exe upgrade --accept-source-agreements.
    endlocal
    exit /b 0
)

where winget.exe >nul 2>&1
if errorlevel 1 (
    echo [ERROR] WinGet ^(winget.exe^) was not found on this system.
    if not "%WUM_NO_PAUSE%"=="1" pause
    endlocal
    exit /b 1
)

echo Checking installed packages for available updates...
echo.
winget.exe upgrade --accept-source-agreements
set "WG_ERR=%errorlevel%"

echo.
echo ============================================================================
echo   WinGet check completed ^(exit code %WG_ERR%^).
echo ============================================================================
echo.
if not "%WUM_NO_PAUSE%"=="1" pause
endlocal & exit /b %WG_ERR%
