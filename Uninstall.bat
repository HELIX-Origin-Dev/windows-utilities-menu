@echo off
setlocal enabledelayedexpansion

REM ============================================================================
REM Windows Utilities Menu - Uninstaller (Windows 11)
REM Removes both All-Users (HKLM + %ProgramData%) and Per-User (HKCU +
REM %LocalAppData%) installations. Requests UAC elevation ONLY if an All-Users
REM (HKLM) installation is present.
REM ============================================================================

set "REPO_ROOT=%~dp0"
if "%REPO_ROOT:~-1%"=="\" set "REPO_ROOT=%REPO_ROOT:~0,-1%"
set "MACHINE_ROOT=%ProgramData%\WindowsUtilitiesMenu"
set "USER_ROOT=%LocalAppData%\WindowsUtilitiesMenu"

set "COMMON_BAT=%REPO_ROOT%\scripts\_common.bat"
if not exist "%COMMON_BAT%" if exist "%USER_ROOT%\scripts\_common.bat" set "COMMON_BAT=%USER_ROOT%\scripts\_common.bat"
if not exist "%COMMON_BAT%" if exist "%MACHINE_ROOT%\scripts\_common.bat" set "COMMON_BAT=%MACHINE_ROOT%\scripts\_common.bat"

REM Elevate only when an HKLM key or %ProgramData% install exists
set "NEEDS_ADMIN=0"
"%SystemRoot%\System32\reg.exe" query "HKLM\SOFTWARE\Classes\DesktopBackground\Shell\WindowsUtilities" >nul 2>&1
if %errorlevel%==0 set "NEEDS_ADMIN=1"
if exist "%MACHINE_ROOT%" set "NEEDS_ADMIN=1"

if "%NEEDS_ADMIN%"=="1" (
    if exist "%COMMON_BAT%" (
        call "%COMMON_BAT%" require_admin "%~f0"
        if errorlevel 99 exit /b 0
        if errorlevel 1 exit /b 1
    ) else (
        net session >nul 2>&1
        if not !errorlevel!==0 (
            echo [ERROR] An All-Users ^(HKLM^) install was detected. Right-click Uninstall.bat and choose "Run as administrator".
            pause
            exit /b 1
        )
    )
)

if exist "%COMMON_BAT%" (
    call "%COMMON_BAT%" banner "Windows Utilities Menu - Uninstaller"
) else (
    title Windows Utilities Menu - Uninstaller
    cls
    echo ============================================================================
    echo   Windows Utilities Menu - Uninstaller
    echo ============================================================================
    echo.
)

echo [1/3] Removing Desktop context menu registry entries ^(HKLM ^& HKCU^)...
if "%NEEDS_ADMIN%"=="1" (
    "%SystemRoot%\System32\reg.exe" delete "HKLM\SOFTWARE\Classes\DesktopBackground\Shell\WindowsUtilities" /f >nul 2>&1
)
"%SystemRoot%\System32\reg.exe" delete "HKCU\Software\Classes\DesktopBackground\Shell\WindowsUtilities" /f >nul 2>&1
echo       [OK] Registry entries removed.

echo [2/3] Removing deployed files...
if exist "%MACHINE_ROOT%" if /i not "%REPO_ROOT%"=="%MACHINE_ROOT%" (
    rd /s /q "%MACHINE_ROOT%" >nul 2>&1
    if exist "%MACHINE_ROOT%" (
        echo       [WARN] Some files in %MACHINE_ROOT% could not be deleted ^(may be in use^).
    ) else (
        echo       [OK] Removed %MACHINE_ROOT%.
    )
)
if exist "%USER_ROOT%" if /i not "%REPO_ROOT%"=="%USER_ROOT%" (
    rd /s /q "%USER_ROOT%" >nul 2>&1
    if exist "%USER_ROOT%" (
        echo       [WARN] Some files in %USER_ROOT% could not be deleted ^(may be in use^).
    ) else (
        echo       [OK] Removed %USER_ROOT%.
    )
)

echo [3/3] Checking Windows 11 classic context menu setting...
"%SystemRoot%\System32\reg.exe" query "HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}" >nul 2>&1
if %errorlevel%==0 (
    echo.
    choice /c YN /n /m "Restore default Windows 11 compact right-click menu? [Y/N]: "
    if errorlevel 1 if not errorlevel 2 (
        "%SystemRoot%\System32\reg.exe" delete "HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}" /f >nul 2>&1
        echo       [OK] Default Windows 11 context menu restored. Restarting File Explorer...
        "%SystemRoot%\System32\taskkill.exe" /f /im explorer.exe >nul 2>&1
        timeout /t 2 /nobreak >nul
        start "" "%SystemRoot%\explorer.exe"
    )
) else (
    echo       [SKIP] Default Windows 11 context menu is already active.
)

echo.
echo ============================================================================
echo   Uninstall Complete!
echo ============================================================================
echo.
pause
endlocal
