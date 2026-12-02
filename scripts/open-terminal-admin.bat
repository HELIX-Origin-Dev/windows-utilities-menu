@echo off
setlocal
REM Launch Windows Terminal as Administrator (prefers PowerShell 7 when installed)

call "%~dp0_common.bat" find_pwsh
if not defined WUM_PS_EXE (
    echo [ERROR] Could not locate PowerShell to launch elevated Windows Terminal.
    if not "%WUM_NO_PAUSE%"=="1" pause
    endlocal & exit /b 1
)

set "WUM_DESKTOP=%USERPROFILE%\Desktop"
if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would launch elevated Windows Terminal ^(or PowerShell 7^) at "%WUM_DESKTOP%".
    endlocal
    exit /b 0
)
where wt.exe >nul 2>&1
if %errorlevel%==0 (
    if "%WUM_PS_IS_PWSH%"=="1" (
        "%WUM_PS_EXE%" -NoProfile -Command "Start-Process -FilePath 'wt.exe' -ArgumentList ('-d \"' + $env:WUM_DESKTOP + '\" pwsh.exe') -Verb RunAs"
    ) else (
        "%WUM_PS_EXE%" -NoProfile -Command "Start-Process -FilePath 'wt.exe' -ArgumentList ('-d \"' + $env:WUM_DESKTOP + '\"') -Verb RunAs"
    )
) else (
    if "%WUM_PS_IS_PWSH%"=="1" (
        "%WUM_PS_EXE%" -NoProfile -Command "Start-Process -FilePath $env:WUM_PS_EXE -WorkingDirectory $env:WUM_DESKTOP -Verb RunAs"
    ) else (
        "%WUM_PS_EXE%" -NoProfile -Command "Start-Process -FilePath $env:ComSpec -WorkingDirectory $env:WUM_DESKTOP -Verb RunAs"
    )
)
endlocal
