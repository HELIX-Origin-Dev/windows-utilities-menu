<#
.SYNOPSIS
    Unified PowerShell 7 CLI dispatcher and interactive menu for Windows Utilities Menu.
.DESCRIPTION
    Backed by scripts\catalog.ps1 (including pluggable modules under scripts\modules\*.ps1).
    - No flags: launches the interactive categorized PowerShell 7 menu.
    - CLI flags (--run, --sysinternals, --list, --install-menu, --uninstall-menu,
      --scope, --extended-only, --log, --no-pause, --help): executes directly
      without displaying the interactive menu.
#>
param(
    [string]$BaseDir = (Split-Path -Path $PSScriptRoot -Parent),

    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$CliArgs = @()
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ScriptsDir         = Join-Path $BaseDir 'scripts'
$MachineInstallRoot = Join-Path $env:ProgramData 'WindowsUtilitiesMenu'
$UserInstallRoot    = Join-Path $env:LocalAppData 'WindowsUtilitiesMenu'

# Load single-source-of-truth modular catalog & optional diagnostic logger
. (Join-Path $ScriptsDir 'catalog.ps1')
. (Join-Path $ScriptsDir 'logger.ps1')

function Test-IsAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Show-CliHelp {
    @"
Windows Utilities Menu (Windows 11) - Unified CLI & Interactive Menu

USAGE:
  WindowsUtilitiesMenu.bat                                   Open interactive menu
  WindowsUtilitiesMenu.bat --run <action-id> [options]       Run utility directly (no menu)
  WindowsUtilitiesMenu.bat --sysinternals <tool-id>          Launch Sysinternals tool directly
  WindowsUtilitiesMenu.bat --list                            List all modules & action IDs
  WindowsUtilitiesMenu.bat --install-menu [options]          Install Desktop context menu
  WindowsUtilitiesMenu.bat --uninstall-menu [options]        Uninstall Desktop context menu
  WindowsUtilitiesMenu.bat --help                            Show this help

EXECUTION OPTIONS:
  --dry-run                       Simulate execution without making any system, file, or registry changes
  --no-pause                      Skip trailing pause/timeout prompts in supported scripts
  --log [path]                    Enable diagnostic logging (default: logs\windows-utilities-menu-YYYY-MM-DD.log)

INSTALL / UNINSTALL OPTIONS:
  --scope <machine|user>          Install/uninstall scope:
                                    machine = All Users (HKLM + %ProgramData%, Admin required) [default]
                                    user    = Current User (HKCU + %LocalAppData%, NO Admin required)
  --extended-only                 Show "System Utilities" only on Shift+Right-Click (Extended flag)
  --with-sysinternals             Include Sysinternals Suite submenu (auto-installs via WinGet if missing)
  --sysinternals-path <folder>    Use a custom Sysinternals folder instead of auto-detect/auto-install
  --classic-menu                  Enable classic Windows 11 right-click menu on install
  --restore-win11-menu            Restore default Windows 11 compact menu on uninstall

EXAMPLES:
  WindowsUtilitiesMenu.bat --run dism-repair --log
  WindowsUtilitiesMenu.bat --run restart-start-menu --no-pause
  WindowsUtilitiesMenu.bat --run winget-list-upgrades
  WindowsUtilitiesMenu.bat --sysinternals procexp
  WindowsUtilitiesMenu.bat --install-menu --scope user --extended-only
  WindowsUtilitiesMenu.bat --install-menu --with-sysinternals --classic-menu
"@ | Write-Output
}

function Show-ActionList {
    $catalog = Get-WumCatalog
    foreach ($mod in $catalog) {
        $tag = if ($mod.Optional) { ' (Optional External Suite)' } else { '' }
        Write-Host ""
        Write-Host ("[{0}] {1}{2}" -f $mod.MenuKey, $mod.Name, $tag) -ForegroundColor Cyan
        foreach ($item in $mod.Items) {
            $aliasNote = if ($item.ContainsKey('ShortAlias')) { " (alias: $($item.ShortAlias))" } else { '' }
            $adminNote = if ($item.RequiresAdmin) { '[Admin]' } else { '       ' }
            Write-Host ("  {0,-22} {1}  {2}{3}" -f $item.Id, $adminNote, $item.Label, $aliasNote)
        }
    }
    Write-Host ""
}

$script:LastActionExitCode = 0

function Invoke-WumAction {
    param(
        [Parameter(Mandatory)]
        [hashtable]$Item,

        [switch]$NoPause,

        [switch]$DryRun,

        [switch]$Interactive
    )

    Write-WumLog -Level 'INFO' -Message ("Dispatching action Id=$($Item.Id) Type=$($Item.Type) NoPause=$NoPause DryRun=$DryRun")
    $script:LastActionExitCode = 0

    $prevNoPause = $env:WUM_NO_PAUSE
    $prevDryRun  = $env:WUM_DRY_RUN
    if ($NoPause) { $env:WUM_NO_PAUSE = '1' }
    if ($DryRun)  { $env:WUM_DRY_RUN  = '1' }

    try {
        switch ($Item.Type) {
            'Batch' {
                $scriptPath = Join-Path $ScriptsDir $Item.Script
                if (-not (Test-Path -LiteralPath $scriptPath)) {
                    Write-WumLog -Level 'ERROR' -Message "Script missing: $scriptPath"
                    throw "Utility script not found: $scriptPath"
                }
                & $scriptPath
                $script:LastActionExitCode = if ($null -ne $LASTEXITCODE) { [int]$LASTEXITCODE } else { 0 }
                Write-WumLog -Level 'INFO' -Message "Completed Batch action $($Item.Id) with exit code $($script:LastActionExitCode)"
                if ($Interactive -and -not $DryRun -and $Item.Id -eq 'clear-clipboard') {
                    Write-Host '[OK] Clipboard cleared.' -ForegroundColor Green
                    Start-Sleep -Seconds 1
                }
            }
            'NativeExe' {
                if ($DryRun) {
                    $argStr = if ($Item.Args.Count -gt 0) { ' ' + ($Item.Args -join ' ') } else { '' }
                    Write-Host "[DRY-RUN] Would launch native tool: $($Item.Exe)$argStr" -ForegroundColor Yellow
                    $script:LastActionExitCode = 0
                }
                else {
                    if ($Item.Args.Count -gt 0) {
                        Start-Process -FilePath $Item.Exe -ArgumentList $Item.Args
                    }
                    else {
                        Start-Process -FilePath $Item.Exe
                    }
                    $script:LastActionExitCode = 0
                }
                Write-WumLog -Level 'INFO' -Message "Launched NativeExe $($Item.Exe) (DryRun=$DryRun)"
            }
            'Sysinternals' {
                $launcher = Join-Path $ScriptsDir 'launch-sysinternals.bat'
                if (-not (Test-Path -LiteralPath $launcher)) {
                    Write-WumLog -Level 'ERROR' -Message "Sysinternals launcher missing: $launcher"
                    throw "Sysinternals launcher not found: $launcher"
                }
                & $launcher $Item.Exe64 $Item.Exe32
                $script:LastActionExitCode = if ($null -ne $LASTEXITCODE) { [int]$LASTEXITCODE } else { 0 }
                Write-WumLog -Level 'INFO' -Message "Completed Sysinternals launch $($Item.Id) with exit code $($script:LastActionExitCode)"
            }
            default {
                throw "Unsupported action type: $($Item.Type)"
            }
        }
    }
    finally {
        if ($null -eq $prevNoPause) {
            Remove-Item Env:\WUM_NO_PAUSE -ErrorAction SilentlyContinue
        }
        else {
            $env:WUM_NO_PAUSE = $prevNoPause
        }
        if ($null -eq $prevDryRun) {
            Remove-Item Env:\WUM_DRY_RUN -ErrorAction SilentlyContinue
        }
        else {
            $env:WUM_DRY_RUN = $prevDryRun
        }
    }
}

function Invoke-CliInstallMenu {
    param(
        [ValidateSet('Machine', 'User')][string]$Scope = 'Machine',
        [switch]$ExtendedOnly,
        [switch]$WithSysinternals,
        [string]$SysinternalsPath = '',
        [switch]$ClassicMenu,
        [switch]$DryRun
    )

    Write-WumLog -Level 'INFO' -Message "InstallMenu Scope=$Scope ExtendedOnly=$ExtendedOnly WithSysinternals=$WithSysinternals ClassicMenu=$ClassicMenu DryRun=$DryRun"

    $targetRoot = if ($Scope -eq 'User') { $UserInstallRoot } else { $MachineInstallRoot }

    if ($DryRun) {
        Write-Host "[DRY-RUN] Would deploy scripts and modules from $BaseDir to $targetRoot" -ForegroundColor Yellow
        $cfgScript = Join-Path $ScriptsDir 'configure-menu.ps1'
        $cfgParams = @{
            SourceRoot  = $BaseDir
            InstallRoot = $targetRoot
            Scope       = $Scope
            DryRun      = $true
        }
        if ($ExtendedOnly)     { $cfgParams['ExtendedOnly'] = $true }
        if ($WithSysinternals) { $cfgParams['IncludeSysinternals'] = $true }
        if ($SysinternalsPath) { $cfgParams['CustomSysinternalsPath'] = $SysinternalsPath }
        if ($ClassicMenu)      { $cfgParams['EnableClassicContextMenu'] = $true }
        & $cfgScript @cfgParams
        $script:LastActionExitCode = 0
        return
    }

    if ($Scope -eq 'Machine' -and -not (Test-IsAdmin)) {
        $launcher = Join-Path $BaseDir 'WindowsUtilitiesMenu.bat'
        $cmdParts = @("`"$launcher`"", '--install-menu', '--scope', 'machine')
        if ($ExtendedOnly)     { $cmdParts += '--extended-only' }
        if ($WithSysinternals) { $cmdParts += '--with-sysinternals' }
        if ($SysinternalsPath) { $cmdParts += @('--sysinternals-path', "`"$SysinternalsPath`"") }
        if ($ClassicMenu)      { $cmdParts += '--classic-menu' }
        Write-Host 'Requesting Administrator privileges for All-Users (HKLM) installation...' -ForegroundColor Cyan
        Start-Process -FilePath $env:ComSpec -ArgumentList ("/c `"" + ($cmdParts -join ' ') + "`"") -Verb RunAs -Wait
        $script:LastActionExitCode = 0
        return
    }

    $installScriptsDir = Join-Path $targetRoot 'scripts'
    $installRegDir     = Join-Path $targetRoot 'registry'
    New-Item -ItemType Directory -Path $installScriptsDir -Force | Out-Null
    New-Item -ItemType Directory -Path $installRegDir -Force | Out-Null

    if ($BaseDir.TrimEnd('\') -ne $targetRoot.TrimEnd('\')) {
        Copy-Item -Path (Join-Path $ScriptsDir '*') -Destination $installScriptsDir -Recurse -Force
        foreach ($topFile in @('WindowsUtilitiesMenu.bat', 'Uninstall.bat')) {
            $src = Join-Path $BaseDir $topFile
            if (Test-Path -LiteralPath $src) {
                Copy-Item -LiteralPath $src -Destination $targetRoot -Force
            }
        }
        $uninstReg = Join-Path $BaseDir 'registry\WindowsUtilities_Uninstall.reg'
        if (Test-Path -LiteralPath $uninstReg) {
            Copy-Item -LiteralPath $uninstReg -Destination $installRegDir -Force
        }
    }

    $cfgScript = Join-Path $installScriptsDir 'configure-menu.ps1'
    $cfgParams = @{
        SourceRoot  = $BaseDir
        InstallRoot = $targetRoot
        Scope       = $Scope
    }
    if ($ExtendedOnly)     { $cfgParams['ExtendedOnly'] = $true }
    if ($WithSysinternals) { $cfgParams['IncludeSysinternals'] = $true }
    if ($SysinternalsPath) { $cfgParams['CustomSysinternalsPath'] = $SysinternalsPath }
    if ($ClassicMenu)      { $cfgParams['EnableClassicContextMenu'] = $true }

    & $cfgScript @cfgParams

    if ($ClassicMenu) {
        Write-Host '[INFO] Restarting File Explorer to apply classic Windows 11 context menu...' -ForegroundColor Cyan
        & "$env:SystemRoot\System32\taskkill.exe" /f /im explorer.exe 2>$null | Out-Null
        Start-Sleep -Seconds 2
        Start-Process -FilePath "$env:SystemRoot\explorer.exe"
    }

    Write-Host "[OK] Windows Utilities Menu ($Scope scope) installed to $targetRoot." -ForegroundColor Green
    $script:LastActionExitCode = 0
}

function Invoke-CliUninstallMenu {
    param(
        [ValidateSet('All', 'Machine', 'User')][string]$Scope = 'All',
        [switch]$RestoreWin11Menu,
        [switch]$DryRun
    )

    Write-WumLog -Level 'INFO' -Message "UninstallMenu Scope=$Scope RestoreWin11Menu=$RestoreWin11Menu DryRun=$DryRun"

    if ($DryRun) {
        if ($Scope -in @('All', 'Machine')) {
            Write-Host "[DRY-RUN] Would delete HKLM\SOFTWARE\Classes\DesktopBackground\Shell\WindowsUtilities and $MachineInstallRoot" -ForegroundColor Yellow
        }
        if ($Scope -in @('All', 'User')) {
            Write-Host "[DRY-RUN] Would delete HKCU\Software\Classes\DesktopBackground\Shell\WindowsUtilities and $UserInstallRoot" -ForegroundColor Yellow
        }
        if ($RestoreWin11Menu) {
            Write-Host '[DRY-RUN] Would remove HKCU classic context menu CLSID override and restart File Explorer.' -ForegroundColor Yellow
        }
        $script:LastActionExitCode = 0
        return
    }

    $hasHklm = Test-Path 'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Classes\DesktopBackground\Shell\WindowsUtilities'
    $needsAdmin = ($Scope -eq 'Machine') -or ($Scope -eq 'All' -and ($hasHklm -or (Test-Path -LiteralPath $MachineInstallRoot)))

    if ($needsAdmin -and -not (Test-IsAdmin)) {
        $launcher = Join-Path $BaseDir 'WindowsUtilitiesMenu.bat'
        $cmdParts = @("`"$launcher`"", '--uninstall-menu')
        if ($Scope -ne 'All')  { $cmdParts += @('--scope', $Scope.ToLowerInvariant()) }
        if ($RestoreWin11Menu) { $cmdParts += '--restore-win11-menu' }
        Write-Host 'Requesting Administrator privileges to remove All-Users (HKLM) entries...' -ForegroundColor Cyan
        Start-Process -FilePath $env:ComSpec -ArgumentList ("/c `"" + ($cmdParts -join ' ') + "`"") -Verb RunAs -Wait
        $script:LastActionExitCode = 0
        return
    }

    $regExe = Join-Path $env:SystemRoot 'System32\reg.exe'

    if ($Scope -in @('All', 'Machine')) {
        & $regExe delete 'HKLM\SOFTWARE\Classes\DesktopBackground\Shell\WindowsUtilities' /f 2>$null | Out-Null
        if ((Test-Path -LiteralPath $MachineInstallRoot) -and ($BaseDir.TrimEnd('\') -ne $MachineInstallRoot.TrimEnd('\'))) {
            Remove-Item -LiteralPath $MachineInstallRoot -Recurse -Force -ErrorAction SilentlyContinue
        }
        Write-Host '[OK] Removed All-Users (HKLM) context menu & deployed files.' -ForegroundColor Green
    }

    if ($Scope -in @('All', 'User')) {
        & $regExe delete 'HKCU\Software\Classes\DesktopBackground\Shell\WindowsUtilities' /f 2>$null | Out-Null
        if ((Test-Path -LiteralPath $UserInstallRoot) -and ($BaseDir.TrimEnd('\') -ne $UserInstallRoot.TrimEnd('\'))) {
            Remove-Item -LiteralPath $UserInstallRoot -Recurse -Force -ErrorAction SilentlyContinue
        }
        Write-Host '[OK] Removed Per-User (HKCU) context menu & deployed files.' -ForegroundColor Green
    }

    if ($RestoreWin11Menu) {
        & $regExe delete 'HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}' /f 2>$null | Out-Null
        Write-Host '[OK] Restored default Windows 11 compact context menu. Restarting File Explorer...' -ForegroundColor Green
        & "$env:SystemRoot\System32\taskkill.exe" /f /im explorer.exe 2>$null | Out-Null
        Start-Sleep -Seconds 2
        Start-Process -FilePath "$env:SystemRoot\explorer.exe"
    }

    $script:LastActionExitCode = 0
}

# ============================================================================
# CLI Flag Parsing (Headless / Direct Dispatch - skips interactive menu)
# ============================================================================
$enableLog        = $false
$customLogPath    = ''
$mode             = $null
$targetId         = $null
$noPause          = $false
$dryRun           = $false
$withSysinternals = $false
$classicMenu      = $false
$restoreWin11     = $false
$extendedOnly     = $false
$scopeArg         = ''
$sysPath          = ''

if ($CliArgs.Count -gt 0) {
    for ($i = 0; $i -lt $CliArgs.Count; $i++) {
        $arg = $CliArgs[$i]
        switch -Regex ($arg) {
            '^(--help|-h|/\?|-help)$' {
                Show-CliHelp
                exit 0
            }
            '^(--list|-l|-list)$' {
                $mode = 'list'
            }
            '^(--run|-r|-run|-action)$' {
                if (($i + 1) -ge $CliArgs.Count) {
                    [Console]::Error.WriteLine("[ERROR] Missing <action-id> after $arg. Run with --list to see valid action IDs.")
                    exit 2
                }
                $mode = 'run'
                $targetId = $CliArgs[++$i]
            }
            '^(--sysinternals|-s|-sysinternals)$' {
                if (($i + 1) -ge $CliArgs.Count) {
                    [Console]::Error.WriteLine("[ERROR] Missing <tool-id> after $arg. Example: --sysinternals procexp")
                    exit 2
                }
                $mode = 'sysinternals'
                $targetId = $CliArgs[++$i]
            }
            '^(--no-pause|-nopause)$' {
                $noPause = $true
            }
            '^(--dry-run|-dryrun|--what-if|-whatif)$' {
                $dryRun = $true
            }
            '^(--log|-log)$' {
                $enableLog = $true
                if ((($i + 1) -lt $CliArgs.Count) -and (-not $CliArgs[$i + 1].StartsWith('-'))) {
                    $customLogPath = $CliArgs[++$i]
                }
            }
            '^(--scope|-scope)$' {
                if (($i + 1) -ge $CliArgs.Count) {
                    [Console]::Error.WriteLine("[ERROR] Missing <machine|user> after $arg.")
                    exit 2
                }
                $scopeVal = $CliArgs[++$i].Trim().ToLowerInvariant()
                if ($scopeVal -notin @('machine', 'user', 'all')) {
                    [Console]::Error.WriteLine("[ERROR] Invalid scope '$scopeVal'. Use 'machine', 'user', or 'all' (uninstall only).")
                    exit 2
                }
                $scopeArg = switch ($scopeVal) {
                    'user'    { 'User' }
                    'all'     { 'All' }
                    default   { 'Machine' }
                }
            }
            '^(--extended-only|-extendedonly)$' {
                $extendedOnly = $true
            }
            '^(--install-menu|-installmenu)$' {
                $mode = 'install'
            }
            '^(--uninstall-menu|-uninstallmenu)$' {
                $mode = 'uninstall'
            }
            '^(--with-sysinternals|-withsysinternals)$' {
                $withSysinternals = $true
            }
            '^(--classic-menu|-classicmenu)$' {
                $classicMenu = $true
            }
            '^(--restore-win11-menu|-restorewin11menu)$' {
                $restoreWin11 = $true
            }
            '^(--sysinternals-path|-sysinternalspath)$' {
                if (($i + 1) -ge $CliArgs.Count) {
                    [Console]::Error.WriteLine("[ERROR] Missing <folder> after $arg.")
                    exit 2
                }
                $sysPath = $CliArgs[++$i]
            }
            default {
                [Console]::Error.WriteLine("[ERROR] Unknown argument: '$arg'. Run with --help for usage.")
                exit 2
            }
        }
    }
}

if ($enableLog) {
    [void](Initialize-WumLogger -BaseDir $BaseDir -CustomLogPath $customLogPath)
    Write-WumLog -Level 'DEBUG' -Message ("Args: " + ($CliArgs -join ' '))
}

if ($null -ne $mode) {
    $exitCode = 0
    try {
        switch ($mode) {
            'list' {
                Show-ActionList
                $exitCode = 0
            }
            'run' {
                $item = Find-WumAction -ActionId $targetId
                if (-not $item) {
                    Write-WumLog -Level 'ERROR' -Message "Unknown action ID: $targetId"
                    [Console]::Error.WriteLine("[ERROR] Unknown action ID: '$targetId'. Run 'WindowsUtilitiesMenu.bat --list' to view valid IDs.")
                    $exitCode = 2
                }
                else {
                    Invoke-WumAction -Item $item -NoPause:$noPause -DryRun:$dryRun
                    $exitCode = $script:LastActionExitCode
                }
            }
            'sysinternals' {
                $item = Find-WumAction -ActionId $targetId
                if (-not $item -or $item.Type -ne 'Sysinternals') {
                    Write-WumLog -Level 'ERROR' -Message "Unknown Sysinternals tool ID: $targetId"
                    [Console]::Error.WriteLine("[ERROR] Unknown Sysinternals tool ID: '$targetId'. Try: procexp, autoruns, procmon, tcpview, rammap, vmmap, diskview, winobj, dbgview, zoomit.")
                    $exitCode = 2
                }
                else {
                    Invoke-WumAction -Item $item -NoPause:$noPause -DryRun:$dryRun
                    $exitCode = $script:LastActionExitCode
                }
            }
            'install' {
                if ($scopeArg -eq 'All') {
                    [Console]::Error.WriteLine("[ERROR] Scope 'all' is only valid with --uninstall-menu. Use 'machine' or 'user' for --install-menu.")
                    $exitCode = 2
                }
                else {
                    $resolvedScope = if ($scopeArg) { $scopeArg } else { 'Machine' }
                    Invoke-CliInstallMenu -Scope $resolvedScope -ExtendedOnly:$extendedOnly -WithSysinternals:$withSysinternals -SysinternalsPath $sysPath -ClassicMenu:$classicMenu -DryRun:$dryRun
                    $exitCode = $script:LastActionExitCode
                }
            }
            'uninstall' {
                $resolvedScope = if ($scopeArg) { $scopeArg } else { 'All' }
                Invoke-CliUninstallMenu -Scope $resolvedScope -RestoreWin11Menu:$restoreWin11 -DryRun:$dryRun
                $exitCode = $script:LastActionExitCode
            }
        }
    }
    finally {
        Close-WumLogger -ExitCode $exitCode
    }
    exit $exitCode
}

# ============================================================================
# Interactive TUI Menu Mode (Default when no CLI action flag is provided)
# ============================================================================
$Modules = Get-WumCatalog

function Write-Header {
    param([string]$Subtitle = 'Main Menu')
    Clear-Host
    $adminTag = if (Test-IsAdmin) { '[ADMIN]' } else { '[STANDARD]' }
    $psTag    = "PS $($PSVersionTable.PSVersion.Major).$($PSVersionTable.PSVersion.Minor)"
    $logTag   = if ($enableLog) { ' | LOG: ON' } else { '' }
    $dryTag   = if ($dryRun) { ' | DRY-RUN' } else { '' }
    Write-Host '============================================================================' -ForegroundColor Cyan
    Write-Host "  Windows Utilities Menu (Windows 11)  |  $Subtitle" -ForegroundColor White
    Write-Host "  Runtime: $psTag  |  Mode: $adminTag$logTag$dryTag" -ForegroundColor DarkGray
    Write-Host '============================================================================' -ForegroundColor Cyan
    Write-Host ''
}

function Show-CategoryMenu {
    param([hashtable]$Module)

    while ($true) {
        Write-Header -Subtitle $Module.Name
        foreach ($item in $Module.Items) {
            Write-Host ("  [{0}] {1}" -f $item.MenuKey, $item.Label) -ForegroundColor White
        }
        Write-Host ''
        Write-Host '  [B] Back to Main Menu' -ForegroundColor DarkYellow
        Write-Host ''

        $choice = (Read-Host 'Select an option').Trim()
        if ($choice -match '^[bBqQ]$') {
            return
        }

        $selected = $Module.Items | Where-Object { $_.MenuKey -eq $choice } | Select-Object -First 1
        if ($selected) {
            Invoke-WumAction -Item $selected -NoPause:$noPause -DryRun:$dryRun -Interactive
            if ($dryRun) {
                Read-Host 'Press Enter to continue' | Out-Null
            }
        }
        else {
            Write-Warning "Invalid selection: $choice"
            Start-Sleep -Seconds 1
        }
    }
}

function Show-ContextMenuManager {
    while ($true) {
        Write-Header -Subtitle 'Desktop Context Menu Manager'

        $hklmKey      = 'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Classes\DesktopBackground\Shell\WindowsUtilities'
        $hkcuKey      = 'Registry::HKEY_CURRENT_USER\Software\Classes\DesktopBackground\Shell\WindowsUtilities'
        $hklmOn       = Test-Path $hklmKey
        $hkcuOn       = Test-Path $hkcuKey
        $sysInstalled = (Test-Path "$hklmKey\shell\06_Sysinternals") -or (Test-Path "$hkcuKey\shell\06_Sysinternals")
        $classicOn    = Test-Path 'Registry::HKEY_CURRENT_USER\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}'
        $extHklm      = if ($hklmOn) { $null -ne (Get-ItemProperty -Path $hklmKey -Name 'Extended' -ErrorAction SilentlyContinue) } else { $false }
        $extHkcu      = if ($hkcuOn) { $null -ne (Get-ItemProperty -Path $hkcuKey -Name 'Extended' -ErrorAction SilentlyContinue) } else { $false }

        Write-Host ("  All Users Menu (HKLM)  : {0}" -f ($(if ($hklmOn) { if ($extHklm) { 'INSTALLED (Shift+Right-Click only)' } else { 'INSTALLED' } } else { 'Not installed' }))) -ForegroundColor $(if ($hklmOn) { 'Green' } else { 'DarkGray' })
        Write-Host ("  Per-User Menu (HKCU)   : {0}" -f ($(if ($hkcuOn) { if ($extHkcu) { 'INSTALLED (Shift+Right-Click only)' } else { 'INSTALLED' } } else { 'Not installed' }))) -ForegroundColor $(if ($hkcuOn) { 'Green' } else { 'DarkGray' })
        Write-Host ("  Sysinternals Submenu   : {0}" -f ($(if ($sysInstalled) { 'INSTALLED' } else { 'Not installed' }))) -ForegroundColor $(if ($sysInstalled) { 'Green' } else { 'DarkGray' })
        Write-Host ("  Win11 Classic Menu     : {0}" -f ($(if ($classicOn) { 'ENABLED' } else { 'Default Win11 compact menu' }))) -ForegroundColor $(if ($classicOn) { 'Green' } else { 'DarkGray' })
        Write-Host ''
        Write-Host '  [1] Run Interactive Installer (Install.bat)' -ForegroundColor White
        Write-Host '  [2] Quick Install for Current User Only (HKCU, no Admin)' -ForegroundColor White
        Write-Host '  [3] Uninstall Desktop Context Menu (Uninstall.bat)' -ForegroundColor White
        Write-Host '  [B] Back to Main Menu' -ForegroundColor DarkYellow
        Write-Host ''

        $choice = (Read-Host 'Select an option').Trim()
        if ($choice -match '^[bBqQ]$') {
            return
        }

        $installBat = Join-Path $BaseDir 'Install.bat'
        $uninstallBat = Join-Path $BaseDir 'Uninstall.bat'
        if (-not (Test-Path -LiteralPath $uninstallBat)) {
            if (Test-Path -LiteralPath (Join-Path $UserInstallRoot 'Uninstall.bat')) {
                $uninstallBat = Join-Path $UserInstallRoot 'Uninstall.bat'
            }
            elseif (Test-Path -LiteralPath (Join-Path $MachineInstallRoot 'Uninstall.bat')) {
                $uninstallBat = Join-Path $MachineInstallRoot 'Uninstall.bat'
            }
        }

        switch ($choice) {
            '1' {
                if (Test-Path -LiteralPath $installBat) {
                    Start-Process -FilePath $installBat -Wait
                }
                else {
                    Write-Warning 'Install.bat is located in the project source folder.'
                    Read-Host 'Press Enter to continue' | Out-Null
                }
            }
            '2' {
                Invoke-CliInstallMenu -Scope 'User'
                Read-Host 'Press Enter to continue' | Out-Null
            }
            '3' {
                if (Test-Path -LiteralPath $uninstallBat) {
                    Start-Process -FilePath $uninstallBat -Wait
                }
                else {
                    Invoke-CliUninstallMenu -Scope 'All'
                    Read-Host 'Press Enter to continue' | Out-Null
                }
            }
            default {
                Write-Warning "Invalid selection: $choice"
                Start-Sleep -Seconds 1
            }
        }
    }
}

try {
    while ($true) {
        Write-Header -Subtitle 'Main Menu'
        foreach ($mod in $Modules) {
            Write-Host ("  [{0}] {1}" -f $mod.MenuKey, $mod.Name) -ForegroundColor White
            Write-Host ("      {0}" -f $mod.Description) -ForegroundColor DarkGray
        }
        Write-Host ''
        Write-Host '  [C] Desktop Context Menu Manager (Install / Scope / Uninstall)' -ForegroundColor Cyan
        Write-Host '  [Q] Quit' -ForegroundColor DarkYellow
        Write-Host ''

        $inputChoice = (Read-Host 'Select a module').Trim()
        if ($inputChoice -match '^[qQ]$') {
            break
        }
        if ($inputChoice -match '^[cC]$') {
            Show-ContextMenuManager
            continue
        }

        $chosenMod = $Modules | Where-Object { $_.MenuKey -eq $inputChoice } | Select-Object -First 1
        if ($chosenMod) {
            Show-CategoryMenu -Module $chosenMod
        }
        else {
            Write-Warning "Invalid selection: $inputChoice"
            Start-Sleep -Seconds 1
        }
    }
}
finally {
    Close-WumLogger -ExitCode 0
}
