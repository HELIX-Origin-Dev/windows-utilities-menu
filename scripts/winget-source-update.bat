@echo off
setlocal
call "%~dp0_common.bat" banner "WinGet - Refresh Package Sources"

if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would run winget.exe source update.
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

echo Updating WinGet package source indexes...
echo.
winget.exe source update
set "WG_ERR=%errorlevel%"

echo.
if %WG_ERR%==0 (
    echo [OK] WinGet sources refreshed successfully.
) else (
    echo [WARN] winget source update exited with code %WG_ERR%.
)
echo.
if not "%WUM_NO_PAUSE%"=="1" timeout /t 3 /nobreak >nul
endlocal & exit /b %WG_ERR%
