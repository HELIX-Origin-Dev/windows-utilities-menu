@echo off
setlocal
REM ============================================================================
REM Windows Utilities Menu - Unified Entry Point (Interactive Menu + CLI Flags)
REM
REM Usage:
REM   WindowsUtilitiesMenu.bat
REM       Launch the interactive PowerShell 7 menu.
REM   WindowsUtilitiesMenu.bat --run <action-id> [--no-pause]
REM       Run a utility directly without showing the interactive menu.
REM   WindowsUtilitiesMenu.bat --sysinternals <tool-id>
REM       Launch a specific Sysinternals Suite utility directly.
REM   WindowsUtilitiesMenu.bat --list
REM       List all available modules and CLI action IDs.
REM   WindowsUtilitiesMenu.bat --install-menu [--with-sysinternals] [--classic-menu]
REM       Deploy scripts and install the Desktop right-click context menu.
REM   WindowsUtilitiesMenu.bat --uninstall-menu [--restore-win11-menu]
REM       Remove the Desktop right-click context menu and deployed scripts.
REM   WindowsUtilitiesMenu.bat --help
REM       Show full CLI help and examples.
REM ============================================================================

set "BASE_DIR=%~dp0"
if "%BASE_DIR:~-1%"=="\" set "BASE_DIR=%BASE_DIR:~0,-1%"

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
endlocal & exit /b %EXIT_CODE%
