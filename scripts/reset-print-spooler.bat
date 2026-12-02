@echo off
setlocal
call "%~dp0_common.bat" require_admin "%~f0"
if errorlevel 99 exit /b 0
if errorlevel 1 exit /b 1

call "%~dp0_common.bat" banner "Reset Windows Print Spooler"

if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would stop spooler, clear "%SystemRoot%\System32\spool\PRINTERS\*.*", and restart spooler.
    endlocal
    exit /b 0
)

echo [1/3] Stopping Print Spooler service...
"%SystemRoot%\System32\net.exe" stop spooler

echo.
echo [2/3] Clearing stuck print jobs in %SystemRoot%\System32\spool\PRINTERS...
if exist "%SystemRoot%\System32\spool\PRINTERS" (
    del /f /q "%SystemRoot%\System32\spool\PRINTERS\*.*" >nul 2>&1
    echo       [OK] Pending spool files cleared.
) else (
    echo       [SKIP] Spool directory not found.
)

echo.
echo [3/3] Starting Print Spooler service...
"%SystemRoot%\System32\net.exe" start spooler
set "START_ERR=%errorlevel%"

echo.
if %START_ERR%==0 (
    echo [OK] Print Spooler reset and running.
) else (
    echo [WARN] Could not start Print Spooler ^(exit code %START_ERR%^).
)
echo.
if not "%WUM_NO_PAUSE%"=="1" timeout /t 3 /nobreak >nul
endlocal
