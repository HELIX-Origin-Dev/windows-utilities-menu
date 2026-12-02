@echo off
setlocal
REM Clear the Windows clipboard cleanly (0 bytes, zero nested cmd /c quoting)
if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would clear Windows clipboard via clip.exe.
    endlocal
    exit /b 0
)
type nul | "%SystemRoot%\System32\clip.exe"
set "CLIP_ERR=%errorlevel%"
endlocal & exit /b %CLIP_ERR%
