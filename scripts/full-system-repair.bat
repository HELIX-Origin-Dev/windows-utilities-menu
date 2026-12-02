@echo off
setlocal
call "%~dp0_common.bat" require_admin "%~f0"
if errorlevel 99 exit /b 0
if errorlevel 1 exit /b 1

call "%~dp0_common.bat" banner "Full System Repair (DISM RestoreHealth + SFC /scannow)"

if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would run DISM /Online /Cleanup-Image /RestoreHealth followed by sfc /scannow.
    endlocal
    exit /b 0
)

echo Step 1 of 2: Repairing Windows component store with DISM...
echo.
"%SystemRoot%\System32\dism.exe" /Online /Cleanup-Image /RestoreHealth
set "DISM_ERR=%errorlevel%"

echo.
echo Step 2 of 2: Scanning protected system files with SFC...
echo.
"%SystemRoot%\System32\sfc.exe" /scannow
set "SFC_ERR=%errorlevel%"

echo.
echo ============================================================================
echo   Full Repair Complete
echo   DISM RestoreHealth Exit Code : %DISM_ERR%
echo   SFC /scannow Exit Code       : %SFC_ERR%
echo ============================================================================
echo.
if %DISM_ERR%==0 if %SFC_ERR%==0 (
    echo [OK] Both DISM and SFC completed cleanly. A reboot is recommended if files were repaired.
) else (
    echo [WARN] One or more steps reported warnings or errors. Review the output above.
)
echo.
if not "%WUM_NO_PAUSE%"=="1" pause
endlocal
