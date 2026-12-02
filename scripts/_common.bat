@echo off
REM ============================================================================
REM Shared helper routines for Windows Utilities Menu scripts.
REM Usage:
REM   call "%~dp0_common.bat" require_admin "%~f0" [optional_args]
REM   if errorlevel 99 exit /b 0
REM   if errorlevel 1 exit /b 1
REM
REM   call "%~dp0_common.bat" find_pwsh
REM   -> sets WUM_PS_EXE (prefers PowerShell 7 pwsh.exe, falls back to powershell.exe)
REM   -> sets WUM_PS_IS_PWSH (1 if pwsh.exe, 0 if fallback)
REM
REM   call "%~dp0_common.bat" banner "Window & Banner Title"
REM ============================================================================

if /i "%~1"=="require_admin" goto :require_admin
if /i "%~1"=="find_pwsh" goto :find_pwsh
if /i "%~1"=="banner" goto :banner
exit /b 0

:require_admin
if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Skipping UAC elevation for "%~2"
    exit /b 0
)
net session >nul 2>&1
if %errorlevel%==0 exit /b 0

set "WUM_TARGET=%~2"
set "WUM_TARGET_ARGS=%~3"
if not defined WUM_TARGET (
    echo [ERROR] No target script provided for elevation.
    exit /b 1
)

echo Requesting Administrator privileges via UAC...
call :find_pwsh
if not defined WUM_PS_EXE (
    echo [ERROR] Neither PowerShell 7 ^(pwsh.exe^) nor Windows PowerShell was found.
    pause
    exit /b 1
)

if defined WUM_TARGET_ARGS (
    "%WUM_PS_EXE%" -NoProfile -Command "try { Start-Process -FilePath $env:WUM_TARGET -ArgumentList $env:WUM_TARGET_ARGS -Verb RunAs -ErrorAction Stop } catch { exit 1 }"
) else (
    "%WUM_PS_EXE%" -NoProfile -Command "try { Start-Process -FilePath $env:WUM_TARGET -Verb RunAs -ErrorAction Stop } catch { exit 1 }"
)
if errorlevel 1 (
    echo.
    echo [CANCELLED] Administrator elevation was declined or failed.
    if not "%WUM_NO_PAUSE%"=="1" timeout /t 3 /nobreak >nul
    exit /b 1
)
exit /b 99

:find_pwsh
set "WUM_PS_EXE="
set "WUM_PS_IS_PWSH=0"

for /f "delims=" %%I in ('where pwsh.exe 2^>nul') do (
    if not defined WUM_PS_EXE (
        set "WUM_PS_EXE=%%I"
        set "WUM_PS_IS_PWSH=1"
    )
)

if not defined WUM_PS_EXE (
    if exist "%ProgramFiles%\PowerShell\7\pwsh.exe" (
        set "WUM_PS_EXE=%ProgramFiles%\PowerShell\7\pwsh.exe"
        set "WUM_PS_IS_PWSH=1"
    )
)

if not defined WUM_PS_EXE (
    for /f "delims=" %%I in ('where powershell.exe 2^>nul') do (
        if not defined WUM_PS_EXE (
            set "WUM_PS_EXE=%%I"
            set "WUM_PS_IS_PWSH=0"
        )
    )
)
exit /b 0

:banner
setlocal enabledelayedexpansion
set "WUM_TITLE=%~2"
title !WUM_TITLE!
cls
echo ============================================================================
echo   !WUM_TITLE!
echo ============================================================================
echo.
endlocal
exit /b 0
