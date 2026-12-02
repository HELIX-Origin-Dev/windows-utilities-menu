<#
.SYNOPSIS
    Configures and imports Windows Utilities Menu registry files from scripts\catalog.ps1.
.DESCRIPTION
    Designed for PowerShell 7.x (pwsh.exe). Consumes scripts\catalog.ps1 (including
    auto-discovered pluggable modules under scripts\modules\*.ps1) as the single
    source of truth.

    Supports:
      - Scope Machine (HKLM + %ProgramData%\WindowsUtilitiesMenu, requires Admin)
      - Scope User    (HKCU + %LocalAppData%\WindowsUtilitiesMenu, no Admin required)
      - ExtendedOnly  (adds "Extended"="" so System Utilities shows only on Shift+Right-Click)
      - Windows Terminal official icon resolution
      - Optional Sysinternals Suite submenu with WinGet auto-install and direct .exe icons
      - Optional Windows 11 classic right-click context menu toggle
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$SourceRoot,

    [Parameter(Mandatory)]
    [string]$InstallRoot,

    [ValidateSet('Machine', 'User')]
    [string]$Scope = 'Machine',

    [switch]$ExtendedOnly,

    [switch]$IncludeSysinternals,

    [string]$CustomSysinternalsPath = '',

    [switch]$EnableClassicContextMenu,

    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Load single-source-of-truth modular catalog (including scripts\modules\*.ps1)
. (Join-Path $PSScriptRoot 'catalog.ps1')

function ConvertTo-RegEscaped {
    param([Parameter(Mandatory)][string]$Value)
    return ($Value -replace '\\', '\\' -replace '"', '\"')
}

function Get-WumScopeSpec {
    param(
        [ValidateSet('Machine', 'User')]
        [string]$Scope = 'Machine'
    )

    if ($Scope -eq 'User') {
        return @{
            Scope       = 'User'
            RegRoot     = 'HKEY_CURRENT_USER\Software\Classes\DesktopBackground\Shell\WindowsUtilities'
            LauncherVar = '%LocalAppData%\WindowsUtilitiesMenu\WindowsUtilitiesMenu.bat'
        }
    }

    return @{
        Scope       = 'Machine'
        RegRoot     = 'HKEY_LOCAL_MACHINE\SOFTWARE\Classes\DesktopBackground\Shell\WindowsUtilities'
        LauncherVar = '%ProgramData%\WindowsUtilitiesMenu\WindowsUtilitiesMenu.bat'
    }
}

function Invoke-RegImport {
    param([Parameter(Mandatory)][string]$RegFilePath)
    $regExe = Join-Path $env:SystemRoot 'System32\reg.exe'
    & $regExe import $RegFilePath
    if ($LASTEXITCODE -ne 0) {
        throw "reg.exe import failed for '$RegFilePath' with exit code $LASTEXITCODE."
    }
}

function Find-WindowsTerminalIcon {
    try {
        $pkg = Get-AppxPackage -Name 'Microsoft.WindowsTerminal' -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($pkg -and $pkg.InstallLocation) {
            $wtExe = Join-Path $pkg.InstallLocation 'WindowsTerminal.exe'
            if (Test-Path -LiteralPath $wtExe) {
                return "$wtExe,-101"
            }
        }
    }
    catch {
        # Fallback cleanly if Appx query is unavailable
    }
    return '%SystemRoot%\System32\cmd.exe,0'
}

function Find-SysinternalsDirectory {
    param([string]$CustomPath)

    $candidates = [System.Collections.Generic.List[string]]::new()

    if ($CustomPath -and (Test-Path -LiteralPath $CustomPath)) {
        $candidates.Add($CustomPath)
    }

    # 1. Microsoft Store Sysinternals Suite (real binaries with embedded icons live under Tools\)
    try {
        $pkg = Get-AppxPackage -Name '*Sysinternals*' -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($pkg -and $pkg.InstallLocation) {
            $toolsDir = Join-Path $pkg.InstallLocation 'Tools'
            if (Test-Path -LiteralPath $toolsDir) {
                $candidates.Add($toolsDir)
            }
            if (Test-Path -LiteralPath $pkg.InstallLocation) {
                $candidates.Add($pkg.InstallLocation)
            }
        }
    }
    catch {
        # Ignore Appx errors and continue searching
    }

    # 2. WinGet portable package directories (contain real extracted .exe files with icons)
    $wingetRoots = @(
        (Join-Path $env:ProgramFiles 'WinGet\Packages'),
        (Join-Path $env:LocalAppData 'Microsoft\WinGet\Packages')
    )
    foreach ($root in $wingetRoots) {
        if (Test-Path -LiteralPath $root) {
            $dirs = Get-ChildItem -LiteralPath $root -Directory -Filter 'Microsoft.Sysinternals.Suite*' -ErrorAction SilentlyContinue |
                Sort-Object LastWriteTime -Descending
            foreach ($d in $dirs) {
                $candidates.Add($d.FullName)
            }
        }
    }

    # 3. Common manual install folders
    foreach ($dir in @(
        'C:\Tools\Sysinternals',
        'C:\Sysinternals',
        (Join-Path $env:ProgramFiles 'Sysinternals'),
        (Join-Path $env:LocalAppData 'Microsoft\WinGet\Links')
    )) {
        if (Test-Path -LiteralPath $dir) {
            $candidates.Add($dir)
        }
    }

    # 4. PATH lookup (avoid zero-byte WindowsApps execution aliases when possible)
    foreach ($probe in @('procexp64.exe', 'procexp.exe', 'Autoruns64.exe', 'Procmon64.exe')) {
        $cmd = Get-Command $probe -ErrorAction SilentlyContinue
        if ($cmd -and $cmd.Source -and ($cmd.Source -notlike '*\Microsoft\WindowsApps\*')) {
            $parent = Split-Path -Path $cmd.Source -Parent
            if ($parent -and (Test-Path -LiteralPath $parent)) {
                $candidates.Add($parent)
            }
        }
    }

    foreach ($dir in ($candidates | Select-Object -Unique)) {
        $hasTool = (Test-Path -LiteralPath (Join-Path $dir 'procexp64.exe')) -or
                   (Test-Path -LiteralPath (Join-Path $dir 'procexp.exe')) -or
                   (Test-Path -LiteralPath (Join-Path $dir 'Autoruns64.exe')) -or
                   (Test-Path -LiteralPath (Join-Path $dir 'Procmon64.exe'))
        if ($hasTool) {
            return $dir
        }
    }

    return $null
}

function Install-SysinternalsSuiteViaWinGet {
    $winget = Get-Command winget.exe -ErrorAction SilentlyContinue
    if (-not $winget) {
        Write-Warning 'WinGet (winget.exe) was not found. Cannot auto-install Sysinternals Suite.'
        Write-Host 'Download manually from: https://learn.microsoft.com/sysinternals/downloads/sysinternals-suite'
        return $false
    }

    Write-Host ''
    Write-Host '[INFO] Sysinternals Suite was not detected. Installing automatically via WinGet...' -ForegroundColor Cyan
    Write-Host '       Package: Microsoft.Sysinternals.Suite'
    Write-Host ''

    & $winget.Source install --id Microsoft.Sysinternals.Suite --source winget --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -eq 0) {
        Write-Host '[OK] Microsoft Sysinternals Suite installed successfully.' -ForegroundColor Green
        return $true
    }

    Write-Warning "WinGet winget-source install returned exit code $LASTEXITCODE. Attempting Microsoft Store package (9P7KNL5RWT25)..."
    & $winget.Source install --id 9P7KNL5RWT25 --source msstore --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -eq 0) {
        Write-Host '[OK] Microsoft Sysinternals Suite installed from Microsoft Store.' -ForegroundColor Green
        return $true
    }

    Write-Warning "Automatic Sysinternals Suite installation failed (exit code $LASTEXITCODE)."
    return $false
}

function Build-CoreMenuReg {
    param(
        [Parameter(Mandatory)][string]$OutputPath,
        [Parameter(Mandatory)][string]$WindowsTerminalIcon,
        [ValidateSet('Machine', 'User')][string]$Scope = 'Machine',
        [switch]$ExtendedOnly
    )

    $spec     = Get-WumScopeSpec -Scope $Scope
    $rootKey  = $spec.RegRoot
    $launcher = $spec.LauncherVar
    $catalog  = Get-WumCatalog | Where-Object { -not $_.Optional }

    $lines = [System.Collections.Generic.List[string]]::new()
    $lines.Add('Windows Registry Editor Version 5.00')
    $lines.Add('')
    $lines.Add("; Generated from scripts\catalog.ps1 by configure-menu.ps1 (Scope=$Scope, ExtendedOnly=$ExtendedOnly)")
    $lines.Add('; Context menu actions dispatch directly via WindowsUtilitiesMenu.bat --run <id>')
    $lines.Add('')
    $lines.Add("[$rootKey]")
    $lines.Add('"MUIVerb"="System Utilities"')
    $lines.Add('"Icon"="' + (ConvertTo-RegEscaped '%SystemRoot%\System32\imageres.dll,-114') + '"')
    if ($ExtendedOnly) {
        $lines.Add('"Extended"=""')
    }
    else {
        $lines.Add('"Extended"=-')
    }
    $lines.Add('"SubCommands"=""')
    $lines.Add('')

    # Top entry: Interactive Menu launcher
    $lines.Add("[$rootKey\shell\00_Open_Menu]")
    $lines.Add('"MUIVerb"="Open Interactive Menu (PowerShell 7)"')
    $lines.Add('"Icon"="' + (ConvertTo-RegEscaped '%SystemRoot%\System32\imageres.dll,-114') + '"')
    $lines.Add('"CommandFlags"=dword:00000040')
    $lines.Add('')
    $lines.Add("[$rootKey\shell\00_Open_Menu\command]")
    $lines.Add('@="' + (ConvertTo-RegEscaped "cmd.exe /c `"`"$launcher`"`"") + '"')
    $lines.Add('')

    foreach ($mod in $catalog) {
        $modKey = "$rootKey\shell\$($mod.RegSubKey)"
        $lines.Add("[$modKey]")
        $lines.Add('"MUIVerb"="' + (ConvertTo-RegEscaped $mod.Name) + '"')
        $lines.Add('"Icon"="' + (ConvertTo-RegEscaped $mod.Icon) + '"')
        if ($mod.SeparatorBefore) {
            $lines.Add('"CommandFlags"=dword:00000020')
        }
        $lines.Add('"SubCommands"=""')
        $lines.Add('')

        foreach ($item in $mod.Items) {
            $itemKey = "$modKey\shell\$($item.RegSubKey)"
            $iconSpec = $item.Icon
            if ($item.ContainsKey('DynamicIcon') -and $item.DynamicIcon -eq 'WindowsTerminal') {
                $iconSpec = $WindowsTerminalIcon
            }

            if ($item.Type -eq 'NativeExe') {
                $cmdSpec = if ($item.Args.Count -gt 0) {
                    "$($item.Exe) $($item.Args -join ' ')"
                } else {
                    $item.Exe
                }
            }
            else {
                $cmdSpec = "cmd.exe /c `"`"$launcher`" --run $($item.Id)`""
            }

            $lines.Add("[$itemKey]")
            $lines.Add('"MUIVerb"="' + (ConvertTo-RegEscaped $item.Label) + '"')
            $lines.Add('"Icon"="' + (ConvertTo-RegEscaped $iconSpec) + '"')
            if ($item.SeparatorBefore) {
                $lines.Add('"CommandFlags"=dword:00000020')
            }
            $lines.Add('')
            $lines.Add("[$itemKey\command]")
            $lines.Add('@="' + (ConvertTo-RegEscaped $cmdSpec) + '"')
            $lines.Add('')
        }
    }

    [System.IO.File]::WriteAllText($OutputPath, ($lines -join "`r`n"), [System.Text.Encoding]::Unicode)
}

function Build-SysinternalsReg {
    param(
        [string]$SysinternalsDir,
        [Parameter(Mandatory)][string]$OutputPath,
        [ValidateSet('Machine', 'User')][string]$Scope = 'Machine'
    )

    $sysMod = Get-WumCatalog | Where-Object { $_.RegSubKey -eq '06_Sysinternals' } | Select-Object -First 1
    if (-not $sysMod) {
        throw 'Sysinternals module (06_Sysinternals) not found in catalog.ps1.'
    }

    $spec     = Get-WumScopeSpec -Scope $Scope
    $baseKey  = "$($spec.RegRoot)\shell\$($sysMod.RegSubKey)"
    $launcher = $spec.LauncherVar

    # Prefer Process Explorer's official icon for the parent Sysinternals Suite submenu
    $parentIcon = $sysMod.Icon
    if ($SysinternalsDir) {
        foreach ($candidate in @('procexp64.exe', 'procexp.exe')) {
            $p = Join-Path $SysinternalsDir $candidate
            if (Test-Path -LiteralPath $p) {
                $parentIcon = "$p,0"
                break
            }
        }
    }

    $lines = [System.Collections.Generic.List[string]]::new()
    $lines.Add('Windows Registry Editor Version 5.00')
    $lines.Add('')
    $lines.Add("; Generated from scripts\catalog.ps1 by configure-menu.ps1 (Scope=$Scope)")
    $lines.Add('')
    $lines.Add("[$baseKey]")
    $lines.Add('"MUIVerb"="' + (ConvertTo-RegEscaped $sysMod.Name) + '"')
    $lines.Add('"Icon"="' + (ConvertTo-RegEscaped $parentIcon) + '"')
    $lines.Add('"CommandFlags"=dword:00000020')
    $lines.Add('"SubCommands"=""')
    $lines.Add('')

    $resolvedCount = 0
    foreach ($tool in $sysMod.Items) {
        $resolvedExe = $null
        if ($SysinternalsDir) {
            foreach ($exeName in @($tool.Exe64, $tool.Exe32) | Select-Object -Unique) {
                $full = Join-Path $SysinternalsDir $exeName
                if (Test-Path -LiteralPath $full) {
                    $resolvedExe = $full
                    break
                }
            }
        }

        $itemKey = "$baseKey\shell\$($tool.RegSubKey)"
        $lines.Add("[$itemKey]")
        $lines.Add('"MUIVerb"="' + (ConvertTo-RegEscaped $tool.Label) + '"')

        if ($resolvedExe) {
            $resolvedCount++
            $iconSpec = "$resolvedExe,0"
            $cmdSpec  = '"' + $resolvedExe + '"'
        }
        else {
            $iconSpec = $tool.Icon
            $alias = if ($tool.ContainsKey('ShortAlias')) { $tool.ShortAlias } else { $tool.Id }
            $cmdSpec = "cmd.exe /c `"`"$launcher`" --sysinternals $alias`""
        }

        $lines.Add('"Icon"="' + (ConvertTo-RegEscaped $iconSpec) + '"')
        if ($tool.SeparatorBefore) {
            $lines.Add('"CommandFlags"=dword:00000020')
        }
        $lines.Add('')
        $lines.Add("[$itemKey\command]")
        $lines.Add('@="' + (ConvertTo-RegEscaped $cmdSpec) + '"')
        $lines.Add('')
    }

    [System.IO.File]::WriteAllText($OutputPath, ($lines -join "`r`n"), [System.Text.Encoding]::Unicode)
    return $resolvedCount
}

# ============================================================================
# Main Configuration Flow
# ============================================================================
$wtIcon = Find-WindowsTerminalIcon

if ($DryRun) {
    $spec = Get-WumScopeSpec -Scope $Scope
    Write-Host "[DRY-RUN] Target Scope       : $Scope ($($spec.RegRoot))" -ForegroundColor Yellow
    Write-Host "[DRY-RUN] Target InstallRoot : $InstallRoot" -ForegroundColor Yellow
    Write-Host "[DRY-RUN] Shift+Click Only   : $ExtendedOnly" -ForegroundColor Yellow
    Write-Host "[DRY-RUN] Windows Terminal   : $wtIcon" -ForegroundColor Yellow

    $tmpCore = Join-Path ([System.IO.Path]::GetTempPath()) ("wum-dryrun-core-" + [guid]::NewGuid().ToString('N') + '.reg')
    try {
        Build-CoreMenuReg -OutputPath $tmpCore -WindowsTerminalIcon $wtIcon -Scope $Scope -ExtendedOnly:$ExtendedOnly
        $coreLineCount = (Get-Content -LiteralPath $tmpCore).Count
        Write-Host "[DRY-RUN] Verified core .reg generation ($coreLineCount lines); skipped reg.exe import." -ForegroundColor Yellow
    }
    finally {
        Remove-Item -LiteralPath $tmpCore -Force -ErrorAction SilentlyContinue
    }

    if ($IncludeSysinternals) {
        $sysDir = Find-SysinternalsDirectory -CustomPath $CustomSysinternalsPath
        if ($sysDir) {
            Write-Host "[DRY-RUN] Sysinternals detected at: $sysDir" -ForegroundColor Yellow
        }
        else {
            Write-Host '[DRY-RUN] Sysinternals not detected; would auto-install Microsoft.Sysinternals.Suite via WinGet.' -ForegroundColor Yellow
        }
        $tmpSys = Join-Path ([System.IO.Path]::GetTempPath()) ("wum-dryrun-sys-" + [guid]::NewGuid().ToString('N') + '.reg')
        try {
            $cnt = Build-SysinternalsReg -SysinternalsDir $sysDir -OutputPath $tmpSys -Scope $Scope
            Write-Host "[DRY-RUN] Verified Sysinternals .reg generation ($cnt/10 icons resolved); skipped reg.exe import." -ForegroundColor Yellow
        }
        finally {
            Remove-Item -LiteralPath $tmpSys -Force -ErrorAction SilentlyContinue
        }
    }

    if ($EnableClassicContextMenu) {
        Write-Host '[DRY-RUN] Would enable Windows 11 classic right-click context menu (HKCU CLSID) and restart Explorer.' -ForegroundColor Yellow
    }
    return
}

$installedRegDir = Join-Path $InstallRoot 'registry'
if (-not (Test-Path -LiteralPath $installedRegDir)) {
    New-Item -ItemType Directory -Path $installedRegDir -Force | Out-Null
}

# 1. Core native Windows 11 menu generated from scripts\catalog.ps1 (+ scripts\modules\*.ps1)
$coreOutputPath = Join-Path $installedRegDir 'WindowsUtilities_Install.reg'
Build-CoreMenuReg -OutputPath $coreOutputPath -WindowsTerminalIcon $wtIcon -Scope $Scope -ExtendedOnly:$ExtendedOnly
Write-Host "[OK] Windows Terminal icon resolved: $wtIcon" -ForegroundColor Green
Write-Host "[INFO] Target Scope: $Scope | Shift+Right-Click Only (Extended): $ExtendedOnly" -ForegroundColor Cyan

Write-Host '[INFO] Importing core System Utilities registry entries...' -ForegroundColor Cyan
Invoke-RegImport -RegFilePath $coreOutputPath
Write-Host '[OK] Core System Utilities menu installed.' -ForegroundColor Green

# 2. Optional Sysinternals Suite submenu
if ($IncludeSysinternals) {
    $sysDir = Find-SysinternalsDirectory -CustomPath $CustomSysinternalsPath

    if (-not $sysDir) {
        $installed = Install-SysinternalsSuiteViaWinGet
        if ($installed) {
            Start-Sleep -Seconds 2
            $sysDir = Find-SysinternalsDirectory -CustomPath $CustomSysinternalsPath
        }
    }

    $sysRegOut = Join-Path $installedRegDir 'Sysinternals_Add.reg'
    $count = Build-SysinternalsReg -SysinternalsDir $sysDir -OutputPath $sysRegOut -Scope $Scope

    if ($sysDir) {
        Write-Host "[OK] Sysinternals Suite located at: $sysDir ($count/10 tool icons resolved directly)" -ForegroundColor Green
    }
    else {
        Write-Warning 'Sysinternals folder could not be resolved yet; installed submenu using unified --sysinternals CLI fallback.'
    }

    Write-Host '[INFO] Importing Sysinternals Suite submenu registry entries...' -ForegroundColor Cyan
    Invoke-RegImport -RegFilePath $sysRegOut
    Write-Host '[OK] Sysinternals Suite submenu installed.' -ForegroundColor Green
}

# 3. Optional Windows 11 classic right-click context menu toggle
if ($EnableClassicContextMenu) {
    $classicReg = Join-Path $SourceRoot 'registry\optional\Win11_Classic_ContextMenu_Enable.reg'
    Write-Host '[INFO] Enabling Windows 11 classic right-click context menu...' -ForegroundColor Cyan
    Invoke-RegImport -RegFilePath $classicReg
    Write-Host '[OK] Classic Windows 11 context menu enabled.' -ForegroundColor Green
}
