@echo off
setlocal enabledelayedexpansion
call "%~dp0_common.bat" require_admin "%~f0"
if errorlevel 99 exit /b 0
if errorlevel 1 exit /b 1

:menu
call "%~dp0_common.bat" banner "Toggle Windows Safe Mode Boot"

if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would inspect bcdedit safeboot state and prompt to toggle Minimal / Network / Normal boot.
    endlocal
    exit /b 0
)

set "CURRENT_MODE=Normal Boot (Safe Mode OFF)"
for /f "tokens=1,2*" %%A in ('"%SystemRoot%\System32\bcdedit.exe" /enum {current} 2^>nul ^| findstr /i "safeboot"') do (
    set "CURRENT_MODE=Safe Mode ON (%%B)"
)

echo Current Boot Configuration : !CURRENT_MODE!
echo.
echo   [1] Enable Safe Mode ^(Minimal^)
echo   [2] Enable Safe Mode with Networking
echo   [3] Disable Safe Mode ^(Restore Normal Boot^)
echo   [4] Cancel / Exit
echo.
choice /c 1234 /n /m "Select an option [1-4]: "

if errorlevel 4 goto :done
if errorlevel 3 goto :disable_safe
if errorlevel 2 goto :enable_network
if errorlevel 1 goto :enable_minimal

:enable_minimal
echo.
"%SystemRoot%\System32\bcdedit.exe" /set {current} safeboot minimal
if errorlevel 1 (
    echo [ERROR] Failed to update BCD boot entry.
    pause
    goto :done
)
echo [OK] Safe Mode ^(Minimal^) enabled for the next boot.
goto :prompt_reboot

:enable_network
echo.
"%SystemRoot%\System32\bcdedit.exe" /set {current} safeboot network
if errorlevel 1 (
    echo [ERROR] Failed to update BCD boot entry.
    pause
    goto :done
)
echo [OK] Safe Mode with Networking enabled for the next boot.
goto :prompt_reboot

:disable_safe
echo.
"%SystemRoot%\System32\bcdedit.exe" /deletevalue {current} safeboot >nul 2>&1
echo [OK] Safe Mode disabled. Normal boot restored.
goto :prompt_reboot

:prompt_reboot
echo.
choice /c YN /n /m "Restart computer now to apply boot mode? [Y/N]: "
if errorlevel 2 (
    echo.
    echo [NOTE] Boot setting saved. It will take effect on your next restart.
    timeout /t 3 /nobreak >nul
    goto :done
)
"%SystemRoot%\System32\shutdown.exe" /r /t 0

:done
endlocal
