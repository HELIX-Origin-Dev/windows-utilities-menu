@echo off
setlocal
call "%~dp0_common.bat" banner "WinGet - Upgrade All Installed Packages"

if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would preview upgrades, ask for confirmation, and run winget.exe upgrade --all.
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

echo Previewing available WinGet package upgrades...
echo.
winget.exe upgrade --accept-source-agreements

echo.
choice /c YN /n /m "Proceed with upgrading all listed packages via WinGet? [Y/N]: "
if errorlevel 2 (
    echo.
    echo [CANCELLED] Package upgrade aborted.
    if not "%WUM_NO_PAUSE%"=="1" timeout /t 2 /nobreak >nul
    endlocal
    exit /b 0
)

echo.
echo Running winget upgrade --all...
echo.
winget.exe upgrade --all --accept-package-agreements --accept-source-agreements
set "WG_ERR=%errorlevel%"

echo.
echo ============================================================================
echo   WinGet upgrade finished ^(exit code %WG_ERR%^).
echo ============================================================================
echo.
if not "%WUM_NO_PAUSE%"=="1" pause
endlocal & exit /b %WG_ERR%
