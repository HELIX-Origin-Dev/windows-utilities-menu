@echo off
setlocal
call "%~dp0_common.bat" banner "Kill Not Responding (Frozen) Tasks"

if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would run taskkill /f /fi "STATUS eq NOT RESPONDING".
    endlocal
    exit /b 0
)

echo Scanning for not responding tasks...
echo.
"%SystemRoot%\System32\taskkill.exe" /f /fi "STATUS eq NOT RESPONDING"
set "TK_ERR=%errorlevel%"

echo.
net session >nul 2>&1
if not %errorlevel%==0 (
    echo ----------------------------------------------------------------------------
    echo Running as standard user. If an elevated ^(Admin^) application is frozen,
    echo you can retry with Administrator privileges.
    if "%WUM_NO_PAUSE%"=="1" (
        endlocal
        exit /b 0
    )
    echo.
    choice /c YN /n /t 5 /d N /m "Retry as Administrator? [Y/N] (auto-closes in 5s): "
    if errorlevel 2 (
        endlocal
        exit /b 0
    )
    if errorlevel 1 goto :elevate_retry
) else (
    echo [DONE] Elevated scan complete ^(exit code %TK_ERR%^).
    if not "%WUM_NO_PAUSE%"=="1" timeout /t 3 /nobreak >nul
)
endlocal
exit /b 0

:elevate_retry
call "%~dp0_common.bat" require_admin "%~f0"
endlocal
exit /b 0
