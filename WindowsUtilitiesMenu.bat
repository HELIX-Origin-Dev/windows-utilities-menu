@echo off
setlocal
REM ============================================================================
REM Windows Utilities Menu - Modular PowerShell 7.x & Batch Toolkit (Windows 11)
REM
REM Usage:
REM   WindowsUtilitiesMenu.bat
REM       Launch the interactive PowerShell 7 menu (supports '/' live search).
REM   WindowsUtilitiesMenu.bat --run <action-id> [--dry-run] [--no-pause] [--log [path]]
REM       Run a utility directly without showing the interactive menu.
REM   WindowsUtilitiesMenu.bat --search <query>
REM       Filter available utilities by keyword, module, or action ID.
REM   WindowsUtilitiesMenu.bat --list
REM       List all available modules and CLI action IDs.
REM   WindowsUtilitiesMenu.bat --help
REM       Show full CLI help and examples.
REM ============================================================================

set "BASE_DIR=%~dp0"
if "%BASE_DIR:~-1%"=="\" set "BASE_DIR=%BASE_DIR:~0,-1%"

REM Ensure UTF-8 codepage so box-drawing UI glyphs render crisply in Windows Terminal and conhost
chcp 65001 >nul 2>&1

call "%BASE_DIR%\scripts\_common.bat" find_pwsh
if not defined WUM_PS_EXE (
    echo [ERROR] PowerShell 7 ^(pwsh.exe^) was not found.
    echo Install PowerShell 7 via: winget install --id Microsoft.PowerShell --source winget
    if "%~1"=="" pause
    exit /b 1
)

if "%~1"=="" if "%WUM_PS_IS_PWSH%"=="0" (
    echo [NOTE] PowerShell 7 ^(pwsh.exe^) is recommended over legacy Windows PowerShell 5.1.
    echo        Install via: winget install --id Microsoft.PowerShell --source winget
    echo.
)

"%WUM_PS_EXE%" -NoProfile -ExecutionPolicy Bypass -File "%BASE_DIR%\scripts\menu.ps1" -BaseDir "%BASE_DIR%" %*
set "EXIT_CODE=%errorlevel%"
if "%~1"=="" if not "%EXIT_CODE%"=="0" (
    echo.
    echo [ERROR] Windows Utilities Menu exited with code %EXIT_CODE%.
    pause
)
endlocal & exit /b %EXIT_CODE%
