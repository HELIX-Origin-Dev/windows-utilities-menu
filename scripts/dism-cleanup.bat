@echo off
setlocal
call "%~dp0_common.bat" require_admin "%~f0"
if errorlevel 99 exit /b 0
if errorlevel 1 exit /b 1

call "%~dp0_common.bat" banner "DISM - Component Store Cleanup"

if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would run DISM /Online /Cleanup-Image /AnalyzeComponentStore and /StartComponentCleanup.
    endlocal
    exit /b 0
)

echo Analyzing component store ^(WinSxS^)...
echo.
"%SystemRoot%\System32\dism.exe" /Online /Cleanup-Image /AnalyzeComponentStore

echo.
echo Running StartComponentCleanup to remove superseded updates...
echo.
"%SystemRoot%\System32\dism.exe" /Online /Cleanup-Image /StartComponentCleanup
set "CLEAN_ERR=%errorlevel%"

echo.
echo ============================================================================
if %CLEAN_ERR%==0 (
    echo   [OK] Component store cleanup completed successfully.
) else (
    echo   [WARN] Component store cleanup exited with code %CLEAN_ERR%.
)
echo ============================================================================
echo.
if not "%WUM_NO_PAUSE%"=="1" pause
endlocal
