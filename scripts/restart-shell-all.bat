@echo off
setlocal
call "%~dp0_common.bat" banner "Restart File Explorer, Start Menu & Search (All Shell)"

if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would stop explorer.exe, StartMenuExperienceHost.exe, ShellExperienceHost.exe, SearchHost.exe, and relaunch explorer.exe.
    endlocal
    exit /b 0
)

echo Stopping File Explorer, Start Menu, Shell Experience, and Search Host...
"%SystemRoot%\System32\taskkill.exe" /f /im explorer.exe >nul 2>&1
"%SystemRoot%\System32\taskkill.exe" /f /im StartMenuExperienceHost.exe >nul 2>&1
"%SystemRoot%\System32\taskkill.exe" /f /im ShellExperienceHost.exe >nul 2>&1
"%SystemRoot%\System32\taskkill.exe" /f /im SearchHost.exe >nul 2>&1

echo Waiting for shell processes to exit...
timeout /t 2 /nobreak >nul

echo Starting File Explorer...
start "" "%SystemRoot%\explorer.exe"

echo.
echo [OK] File Explorer restarted. Start Menu and Search Host will respawn automatically.
if not "%WUM_NO_PAUSE%"=="1" timeout /t 2 /nobreak >nul
endlocal
