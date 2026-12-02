@echo off
setlocal
REM Smart launcher for Sysinternals Suite tools.
REM Usage: launch-sysinternals.bat <exe64> <exe32> [custom_dir]
REM Searches: custom_dir -> PATH -> common folders -> WinGet Packages -> Store Appx.
REM If missing, offers to auto-install Microsoft.Sysinternals.Suite via WinGet.

set "TOOL64=%~1"
set "TOOL32=%~2"
set "CUSTOM_DIR=%~3"
set "RETRY_DONE=0"

if not defined TOOL64 (
    echo [ERROR] No Sysinternals executable specified.
    pause
    exit /b 1
)

if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would locate and launch Sysinternals tool %TOOL64% ^(fallback: %TOOL32%^).
    endlocal
    exit /b 0
)

:locate
set "FOUND_EXE="

if defined CUSTOM_DIR (
    if exist "%CUSTOM_DIR%\%TOOL64%" set "FOUND_EXE=%CUSTOM_DIR%\%TOOL64%"
    if not defined FOUND_EXE if defined TOOL32 if exist "%CUSTOM_DIR%\%TOOL32%" set "FOUND_EXE=%CUSTOM_DIR%\%TOOL32%"
)

if not defined FOUND_EXE (
    for /f "delims=" %%I in ('where "%TOOL64%" 2^>nul') do if not defined FOUND_EXE set "FOUND_EXE=%%I"
)
if not defined FOUND_EXE if defined TOOL32 (
    for /f "delims=" %%I in ('where "%TOOL32%" 2^>nul') do if not defined FOUND_EXE set "FOUND_EXE=%%I"
)

if not defined FOUND_EXE (
    for %%D in ("C:\Tools\Sysinternals" "C:\Sysinternals" "%ProgramFiles%\Sysinternals" "%LocalAppData%\Microsoft\WinGet\Links") do (
        if not defined FOUND_EXE if exist "%%~D\%TOOL64%" set "FOUND_EXE=%%~D\%TOOL64%"
        if not defined FOUND_EXE if defined TOOL32 if exist "%%~D\%TOOL32%" set "FOUND_EXE=%%~D\%TOOL32%"
    )
)

if not defined FOUND_EXE (
    for /d %%W in ("%ProgramFiles%\WinGet\Packages\Microsoft.Sysinternals.Suite*" "%LocalAppData%\Microsoft\WinGet\Packages\Microsoft.Sysinternals.Suite*") do (
        if not defined FOUND_EXE if exist "%%~fW\%TOOL64%" set "FOUND_EXE=%%~fW\%TOOL64%"
        if not defined FOUND_EXE if defined TOOL32 if exist "%%~fW\%TOOL32%" set "FOUND_EXE=%%~fW\%TOOL32%"
    )
)

if not defined FOUND_EXE (
    call "%~dp0_common.bat" find_pwsh
    if defined WUM_PS_EXE (
        for /f "delims=" %%P in ('"%WUM_PS_EXE%" -NoProfile -Command "$p = Get-AppxPackage -Name '*Sysinternals*' -ErrorAction SilentlyContinue | Select-Object -First 1; if ($p) { Join-Path $p.InstallLocation 'Tools' }"') do (
            if not defined FOUND_EXE if exist "%%~P\%TOOL64%" set "FOUND_EXE=%%~P\%TOOL64%"
            if not defined FOUND_EXE if defined TOOL32 if exist "%%~P\%TOOL32%" set "FOUND_EXE=%%~P\%TOOL32%"
        )
    )
)

if defined FOUND_EXE (
    start "" "%FOUND_EXE%"
    endlocal
    exit /b 0
)

if "%RETRY_DONE%"=="0" (
    call "%~dp0_common.bat" banner "Sysinternals Suite Not Found"
    echo Could not locate %TOOL64% ^(or %TOOL32%^).
    echo.
    where winget.exe >nul 2>&1
    if not errorlevel 1 (
        choice /c YN /n /m "Automatically install Microsoft Sysinternals Suite via WinGet now? [Y/N]: "
        if errorlevel 1 if not errorlevel 2 (
            echo.
            echo Installing Microsoft.Sysinternals.Suite via WinGet...
            winget install --id Microsoft.Sysinternals.Suite --source winget --accept-package-agreements --accept-source-agreements
            set "RETRY_DONE=1"
            timeout /t 2 /nobreak >nul
            goto :locate
        )
    ) else (
        echo Install manually via WinGet:
        echo   winget install --id Microsoft.Sysinternals.Suite --source winget
        pause
    )
    endlocal
    exit /b 1
)

echo.
echo [ERROR] Still could not locate %TOOL64% after installation.
echo Re-run Install.bat or launch a new terminal so PATH updates take effect.
pause
endlocal
exit /b 1
