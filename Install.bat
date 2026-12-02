@echo off
setlocal enabledelayedexpansion

REM ============================================================================
REM Windows Utilities Menu - Interactive Installer (Windows 11)
REM Supports:
REM   - All Users (HKLM + %ProgramData%\WindowsUtilitiesMenu, requires Admin)
REM   - Current User Only (HKCU + %LocalAppData%\WindowsUtilitiesMenu, NO Admin)
REM   - Normal right-click or Shift+Right-Click only (Extended flag)
REM   - Optional Sysinternals Suite submenu (auto-installs via WinGet if missing)
REM   - Optional Windows 11 classic right-click menu toggle
REM ============================================================================

set "REPO_ROOT=%~dp0"
if "%REPO_ROOT:~-1%"=="\" set "REPO_ROOT=%REPO_ROOT:~0,-1%"

call "%REPO_ROOT%\scripts\_common.bat" banner "Windows Utilities Menu - Installer (Windows 11)"

REM --- Step 1: Select Installation Scope (HKLM All Users vs HKCU Current User) ---
set "INSTALL_SCOPE=Machine"
set "INSTALL_ROOT=%ProgramData%\WindowsUtilitiesMenu"

if /i "%~1"=="--scope-machine" (
    set "INSTALL_SCOPE=Machine"
    set "INSTALL_ROOT=%ProgramData%\WindowsUtilitiesMenu"
    goto :scope_selected
)
if /i "%~1"=="--scope-user" (
    set "INSTALL_SCOPE=User"
    set "INSTALL_ROOT=%LocalAppData%\WindowsUtilitiesMenu"
    goto :scope_selected
)

echo Select Installation Scope:
echo   [1] All Users ^(HKLM + %%ProgramData%%\WindowsUtilitiesMenu^) [Requires Admin]
echo   [2] Current User Only ^(HKCU + %%LocalAppData%%\WindowsUtilitiesMenu^) [No Admin Required]
echo.
choice /c 12 /n /m "Choose installation scope [1/2]: "
if errorlevel 2 (
    set "INSTALL_SCOPE=User"
    set "INSTALL_ROOT=%LocalAppData%\WindowsUtilitiesMenu"
)

:scope_selected
if /i "%INSTALL_SCOPE%"=="Machine" (
    net session >nul 2>&1
    if not !errorlevel!==0 (
        echo.
        echo All-Users ^(HKLM^) install requires Administrator privileges...
        call "%REPO_ROOT%\scripts\_common.bat" require_admin "%~f0" "--scope-machine"
        if errorlevel 99 exit /b 0
        if errorlevel 1 exit /b 1
    )
)

REM --- Step 2: Check PowerShell 7 (preferred runtime) ---
echo.
call "%REPO_ROOT%\scripts\_common.bat" find_pwsh
if "%WUM_PS_IS_PWSH%"=="1" (
    echo [OK] PowerShell 7 detected: %WUM_PS_EXE%
) else (
    echo [NOTE] PowerShell 7 ^(pwsh.exe^) is not installed yet.
    echo        This project prefers PowerShell 7.x over legacy Windows PowerShell 5.1.
    where winget.exe >nul 2>&1
    if !errorlevel!==0 (
        echo.
        choice /c YN /n /m "Install PowerShell 7 automatically via WinGet now? [Y/N]: "
        if errorlevel 1 if not errorlevel 2 (
            echo.
            echo Installing Microsoft.PowerShell via WinGet...
            winget install --id Microsoft.PowerShell --source winget --accept-package-agreements --accept-source-agreements
            call "%REPO_ROOT%\scripts\_common.bat" find_pwsh
        )
    ) else (
        echo        Download PowerShell 7: https://learn.microsoft.com/powershell/scripting/install/installing-powershell-on-windows
    )
)

if not defined WUM_PS_EXE (
    echo [ERROR] No PowerShell runtime found to run installer configuration.
    pause
    exit /b 1
)

echo.
echo ----------------------------------------------------------------------------
echo   Installation Options ^(Scope: %INSTALL_SCOPE%^)
echo ----------------------------------------------------------------------------
echo.
echo   Core Native Menu ^(always installed^):
echo     - System Repair      ^(DISM, SFC, Full Repair, Component Cleanup^)
echo     - Shell ^& UI Fixes   ^(Restart Explorer, Restart Start Menu, Restart Shell All, Refresh Icon Cache, Kill Frozen Tasks^)
echo     - Network ^& Cleanup  ^(Flush DNS, Clear Temp, Reset Print Spooler, Clear Clipboard^)
echo     - Quick Admin Tools  ^(Windows Terminal, TaskMgr, ResMon, Services, EventVwr, DevMgmt, Regedit^)
echo     - Power ^& Boot       ^(Restart GPU Driver, Reboot to UEFI/BIOS, Toggle Safe Mode^)
echo     - WinGet Maintenance ^(List Upgrades, Upgrade All, Refresh Sources, Export Packages^)
echo.

REM --- Option A: Shift+Right-Click Only (Extended) ---
set "EXTENDED_ONLY=0"
choice /c YN /n /m "Show 'System Utilities' ONLY on Shift+Right-Click (Extended mode)? [Y/N]: "
if errorlevel 1 if not errorlevel 2 (
    set "EXTENDED_ONLY=1"
)

echo.
REM --- Option B: Sysinternals Suite submenu ---
set "ADD_SYSINTERNALS=0"
set "CUSTOM_SYS_PATH="
choice /c YN /n /m "Include the optional Sysinternals Suite submenu? (auto-installs via WinGet if missing) [Y/N]: "
if errorlevel 1 if not errorlevel 2 (
    set "ADD_SYSINTERNALS=1"
    echo.
    set /p "CUSTOM_SYS_PATH=Optional custom Sysinternals folder path (press Enter for auto-detect / auto-install): "
)

echo.
REM --- Option C: Classic Windows 11 Context Menu ---
set "ENABLE_CLASSIC=0"
choice /c YN /n /m "Enable classic Windows 11 right-click menu so 'System Utilities' shows immediately? [Y/N]: "
if errorlevel 1 if not errorlevel 2 (
    set "ENABLE_CLASSIC=1"
)

echo.
echo ----------------------------------------------------------------------------
echo   Deploying Scripts ^& Pluggable Modules to %INSTALL_ROOT%
echo ----------------------------------------------------------------------------
if not exist "%INSTALL_ROOT%\scripts" mkdir "%INSTALL_ROOT%\scripts" >nul 2>&1
if not exist "%INSTALL_ROOT%\registry" mkdir "%INSTALL_ROOT%\registry" >nul 2>&1

xcopy /e /i /y /q "%REPO_ROOT%\scripts\*" "%INSTALL_ROOT%\scripts\" >nul
if errorlevel 1 (
    echo [ERROR] Failed to copy helper scripts to %INSTALL_ROOT%\scripts\.
    pause
    exit /b 1
)
copy /y "%REPO_ROOT%\WindowsUtilitiesMenu.bat" "%INSTALL_ROOT%\" >nul 2>&1
copy /y "%REPO_ROOT%\Uninstall.bat" "%INSTALL_ROOT%\" >nul 2>&1
copy /y "%REPO_ROOT%\registry\WindowsUtilities_Uninstall.reg" "%INSTALL_ROOT%\registry\" >nul 2>&1
echo [OK] Helper scripts, pluggable modules, and menu launcher copied to %INSTALL_ROOT%\

echo.
echo ----------------------------------------------------------------------------
echo   Configuring Icons ^& Importing Registry Entries
echo ----------------------------------------------------------------------------
if defined CUSTOM_SYS_PATH (
    set "CUSTOM_SYS_PATH=!CUSTOM_SYS_PATH:"=!"
    if "!CUSTOM_SYS_PATH:~-1!"=="\" set "CUSTOM_SYS_PATH=!CUSTOM_SYS_PATH:~0,-1!"
)

set "PS_EXTRA="
if "%EXTENDED_ONLY%"=="1" set "PS_EXTRA=!PS_EXTRA! -ExtendedOnly"
if "%ADD_SYSINTERNALS%"=="1" set "PS_EXTRA=!PS_EXTRA! -IncludeSysinternals"
if "%ENABLE_CLASSIC%"=="1" set "PS_EXTRA=!PS_EXTRA! -EnableClassicContextMenu"

if defined CUSTOM_SYS_PATH (
    "%WUM_PS_EXE%" -NoProfile -ExecutionPolicy Bypass -File "%INSTALL_ROOT%\scripts\configure-menu.ps1" -SourceRoot "%REPO_ROOT%" -InstallRoot "%INSTALL_ROOT%" -Scope %INSTALL_SCOPE% -CustomSysinternalsPath "!CUSTOM_SYS_PATH!" !PS_EXTRA!
) else (
    "%WUM_PS_EXE%" -NoProfile -ExecutionPolicy Bypass -File "%INSTALL_ROOT%\scripts\configure-menu.ps1" -SourceRoot "%REPO_ROOT%" -InstallRoot "%INSTALL_ROOT%" -Scope %INSTALL_SCOPE% !PS_EXTRA!
)
if errorlevel 1 (
    echo.
    echo [ERROR] Configuration encountered an error. Review the messages above.
    pause
    exit /b 1
)

if "%ENABLE_CLASSIC%"=="1" (
    echo.
    echo Restarting File Explorer so the classic Windows 11 context menu takes effect...
    "%SystemRoot%\System32\taskkill.exe" /f /im explorer.exe >nul 2>&1
    timeout /t 2 /nobreak >nul
    start "" "%SystemRoot%\explorer.exe"
)

echo.
echo ============================================================================
echo   Installation Complete! ^(Scope: %INSTALL_SCOPE%^)
if "%EXTENDED_ONLY%"=="1" (
    echo   Hold Shift and right-click your Desktop to open "System Utilities".
) else (
    echo   Right-click an empty area of your Desktop to open "System Utilities".
)
if "%ENABLE_CLASSIC%"=="0" (
    echo   ^(On default Windows 11 menus, click "Show more options" or press Shift+F10.^)
)
echo ============================================================================
echo.
pause
endlocal
