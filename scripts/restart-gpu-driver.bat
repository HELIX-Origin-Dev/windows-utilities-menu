@echo off
setlocal
REM Wrapper for restarting the Windows 11 graphics driver via Win+Ctrl+Shift+B.
REM Prefers PowerShell 7 (pwsh.exe); falls back to Windows PowerShell if needed.

call "%~dp0_common.bat" find_pwsh
if not defined WUM_PS_EXE (
    echo [ERROR] PowerShell 7 ^(pwsh.exe^) was not found.
    echo Install PowerShell 7 via: winget install --id Microsoft.PowerShell --source winget
    if not "%WUM_NO_PAUSE%"=="1" pause
    endlocal & exit /b 1
)

if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would run "%~dp0restart-gpu-driver.ps1" via "%WUM_PS_EXE%" to send Win+Ctrl+Shift+B.
    endlocal & exit /b 0
)

"%WUM_PS_EXE%" -NoProfile -ExecutionPolicy Bypass -File "%~dp0restart-gpu-driver.ps1"
set "GPU_ERR=%errorlevel%"
endlocal & exit /b %GPU_ERR%
