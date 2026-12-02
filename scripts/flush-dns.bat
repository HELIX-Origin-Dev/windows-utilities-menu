@echo off
setlocal
call "%~dp0_common.bat" require_admin "%~f0"
if errorlevel 99 exit /b 0
if errorlevel 1 exit /b 1

call "%~dp0_common.bat" banner "Flush DNS Resolver Cache"

if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would run "%SystemRoot%\System32\ipconfig.exe" /flushdns.
    endlocal
    exit /b 0
)

echo Flushing Windows DNS resolver cache...
echo.
"%SystemRoot%\System32\ipconfig.exe" /flushdns
set "DNS_ERR=%errorlevel%"

echo.
if %DNS_ERR%==0 (
    echo [OK] DNS resolver cache flushed successfully.
) else (
    echo [WARN] ipconfig /flushdns exited with code %DNS_ERR%.
)
echo.
if not "%WUM_NO_PAUSE%"=="1" timeout /t 3 /nobreak >nul
endlocal & exit /b %DNS_ERR%
