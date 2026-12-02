@echo off
setlocal
call "%~dp0_common.bat" require_admin "%~f0"
if errorlevel 99 exit /b 0
if errorlevel 1 exit /b 1

call "%~dp0_common.bat" banner "DISM - Restore Windows Image Health"

if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would run DISM /Online /Cleanup-Image /CheckHealth, /ScanHealth, and /RestoreHealth.
    endlocal
    exit /b 0
)

echo [1/3] Checking image health flags...
echo.
"%SystemRoot%\System32\dism.exe" /Online /Cleanup-Image /CheckHealth
set "CHECK_ERR=%errorlevel%"

echo.
echo [2/3] Scanning image for component store corruption...
echo.
"%SystemRoot%\System32\dism.exe" /Online /Cleanup-Image /ScanHealth
set "SCAN_ERR=%errorlevel%"

echo.
echo [3/3] Restoring image health ^(this may take several minutes^)...
echo.
"%SystemRoot%\System32\dism.exe" /Online /Cleanup-Image /RestoreHealth
set "RESTORE_ERR=%errorlevel%"

echo.
echo ============================================================================
echo   DISM Summary: CheckHealth=%CHECK_ERR% ^| ScanHealth=%SCAN_ERR% ^| RestoreHealth=%RESTORE_ERR%
echo ============================================================================
echo.
if %RESTORE_ERR%==0 (
    echo [OK] DISM RestoreHealth completed successfully.
) else (
    echo [WARN] DISM exited with code %RESTORE_ERR%. Check %SystemRoot%\Logs\DISM\dism.log for details.
)
echo.
if not "%WUM_NO_PAUSE%"=="1" pause
endlocal
