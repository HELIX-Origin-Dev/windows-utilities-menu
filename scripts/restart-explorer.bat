@echo off
setlocal
call "%~dp0_common.bat" banner "Restart File Explorer"

if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would stop explorer.exe and relaunch "%SystemRoot%\explorer.exe".
    endlocal
    exit /b 0
)

echo Stopping File Explorer ^(explorer.exe^)...
"%SystemRoot%\System32\taskkill.exe" /f /im explorer.exe >nul 2>&1

echo Waiting for File Explorer to exit...
timeout /t 2 /nobreak >nul

echo Starting File Explorer...
start "" "%SystemRoot%\explorer.exe"

echo.
echo [OK] File Explorer restarted cleanly.
if not "%WUM_NO_PAUSE%"=="1" timeout /t 2 /nobreak >nul
endlocal
