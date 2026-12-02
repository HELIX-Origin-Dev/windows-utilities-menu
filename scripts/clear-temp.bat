@echo off
setlocal enabledelayedexpansion
call "%~dp0_common.bat" banner "Clear Temporary Files"

if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would clean "%TEMP%" and ^(if elevated^) "%SystemRoot%\Temp".
    endlocal
    exit /b 0
)

set "USER_TEMP=%TEMP%"
set "SYS_TEMP=%SystemRoot%\Temp"

echo [1/2] Cleaning user temporary folder:
echo       %USER_TEMP%
if exist "%USER_TEMP%" (
    del /f /s /q "%USER_TEMP%\*.*" >nul 2>&1
    for /d %%D in ("%USER_TEMP%\*") do (
        rd /s /q "%%~fD" >nul 2>&1
    )
    echo       [OK] User temp cleaned ^(locked in-use files safely skipped^).
) else (
    echo       [SKIP] User temp folder not found.
)

echo.
net session >nul 2>&1
if %errorlevel%==0 (
    echo [2/2] Cleaning Windows system temporary folder:
    echo       %SYS_TEMP%
    if exist "%SYS_TEMP%" (
        del /f /s /q "%SYS_TEMP%\*.*" >nul 2>&1
        for /d %%D in ("%SYS_TEMP%\*") do (
            rd /s /q "%%~fD" >nul 2>&1
        )
        echo       [OK] System temp cleaned ^(locked in-use files safely skipped^).
    )
) else (
    echo [2/2] Running without Administrator privileges; skipping %SYS_TEMP%.
    if not "%WUM_NO_PAUSE%"=="1" (
        echo.
        choice /c YN /n /t 5 /d N /m "Also clean Windows system Temp folder as Administrator? [Y/N] (auto-closes in 5s): "
        if errorlevel 1 if not errorlevel 2 (
            call "%~dp0_common.bat" require_admin "%~f0"
            endlocal
            exit /b 0
        )
    )
)

echo.
echo [DONE] Temporary file cleanup finished.
if not "%WUM_NO_PAUSE%"=="1" timeout /t 3 /nobreak >nul
endlocal
