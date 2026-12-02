@echo off
setlocal
call "%~dp0_common.bat" banner "Restart Start Menu & Search"

if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would stop StartMenuExperienceHost.exe, ShellExperienceHost.exe, and SearchHost.exe.
    endlocal
    exit /b 0
)

echo Stopping Windows 11 Start Menu, Shell Experience, and Search Host...
"%SystemRoot%\System32\taskkill.exe" /f /im StartMenuExperienceHost.exe >nul 2>&1
"%SystemRoot%\System32\taskkill.exe" /f /im ShellExperienceHost.exe >nul 2>&1
"%SystemRoot%\System32\taskkill.exe" /f /im SearchHost.exe >nul 2>&1

echo.
echo [OK] Start Menu and Search processes reset.
echo      Open File Explorer windows were left untouched; Start Menu will respawn automatically.
if not "%WUM_NO_PAUSE%"=="1" timeout /t 2 /nobreak >nul
endlocal
