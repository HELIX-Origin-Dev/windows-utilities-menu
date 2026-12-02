@echo off
setlocal enabledelayedexpansion
call "%~dp0_common.bat" banner "Refresh Windows 11 Icon & Thumbnail Cache"

if "%WUM_DRY_RUN%"=="1" (
    echo [DRY-RUN] Would stop explorer.exe, clear IconCache.db / iconcache_*.db / thumbcache_*.db, run ie4uinit.exe -show, and restart explorer.exe.
    endlocal
    exit /b 0
)

set "EXPLORER_CACHE=%LocalAppData%\Microsoft\Windows\Explorer"
set "REMOVED=0"
set "LOCKED=0"

echo [1/4] Stopping File Explorer to release cache file locks...
"%SystemRoot%\System32\taskkill.exe" /f /im explorer.exe >nul 2>&1
"%SystemRoot%\System32\taskkill.exe" /f /im StartMenuExperienceHost.exe >nul 2>&1
timeout /t 2 /nobreak >nul

echo [2/4] Clearing legacy IconCache.db ^(if present^)...
if exist "%LocalAppData%\IconCache.db" (
    attrib -h -s -r "%LocalAppData%\IconCache.db" >nul 2>&1
    del /f /q "%LocalAppData%\IconCache.db" >nul 2>&1
    if exist "%LocalAppData%\IconCache.db" (
        set /a LOCKED+=1
    ) else (
        set /a REMOVED+=1
    )
)

echo [3/4] Clearing iconcache_*.db and thumbcache_*.db in Explorer cache...
if exist "%EXPLORER_CACHE%" (
    for %%F in ("%EXPLORER_CACHE%\iconcache*.db" "%EXPLORER_CACHE%\thumbcache*.db") do (
        if exist "%%~fF" (
            attrib -h -s -r "%%~fF" >nul 2>&1
            del /f /q "%%~fF" >nul 2>&1
            if exist "%%~fF" (
                set /a LOCKED+=1
            ) else (
                set /a REMOVED+=1
            )
        )
    )
)

echo [4/4] Signaling Windows shell icon refresh and restarting Explorer...
if exist "%SystemRoot%\System32\ie4uinit.exe" (
    "%SystemRoot%\System32\ie4uinit.exe" -show >nul 2>&1
)
start "" "%SystemRoot%\explorer.exe"

echo.
echo ============================================================================
echo   Removed cache files : !REMOVED!
echo   Skipped ^(in use^)    : !LOCKED!
echo ============================================================================
echo.
if !LOCKED! gtr 0 (
    echo [NOTE] Some cache files were locked by another running app. Sign out/in if icons still look stale.
) else (
    echo [OK] Icon and thumbnail caches rebuilt successfully.
)
echo.
if not "%WUM_NO_PAUSE%"=="1" timeout /t 3 /nobreak >nul
endlocal
