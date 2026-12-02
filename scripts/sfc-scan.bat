@echo off
setlocal
call "%~dp0_common.bat" require_admin "%~f0"
if errorlevel 99 exit /b 0
if errorlevel 1 exit /b 1

call "%~dp0_common.bat" banner "SFC - System File Checker (sfc /scannow)"

if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would run "%SystemRoot%\System32\sfc.exe" /scannow.
    endlocal
    exit /b 0
)

echo Scanning and repairing protected Windows system files...
echo.
"%SystemRoot%\System32\sfc.exe" /scannow
set "SFC_ERR=%errorlevel%"

echo.
echo ============================================================================
if %SFC_ERR%==0 (
    echo   [OK] System File Checker completed with exit code 0.
) else (
    echo   [WARN] System File Checker exited with code %SFC_ERR%.
    echo   See %SystemRoot%\Logs\CBS\CBS.log for detailed results.
)
echo ============================================================================
echo.
if not "%WUM_NO_PAUSE%"=="1" pause
endlocal
