@echo off
setlocal
call "%~dp0_common.bat" banner "WinGet - Export Installed Packages to Desktop"

if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would run winget.exe export -o "%USERPROFILE%\Desktop\winget-packages.json".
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

set "OUT_FILE=%USERPROFILE%\Desktop\winget-packages.json"
echo Exporting installed WinGet package list to:
echo   %OUT_FILE%
echo.
winget.exe export -o "%OUT_FILE%" --accept-source-agreements
set "WG_ERR=%errorlevel%"

echo.
if %WG_ERR%==0 (
    echo [OK] Package list exported to %OUT_FILE%.
) else (
    echo [WARN] winget export exited with code %WG_ERR%.
)
echo.
if not "%WUM_NO_PAUSE%"=="1" timeout /t 3 /nobreak >nul
endlocal & exit /b %WG_ERR%
