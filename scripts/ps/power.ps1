<#
.SYNOPSIS
    Native Windows 11 Power, Battery & Sleep diagnostics/management actions (PowerShell 7).
#>
param(
    [Parameter(Mandatory)]
    [ValidateSet('power-plans', 'battery-report', 'sleep-study', 'energy-report', 'hibernation-toggle')]
    [string]$Action,

    [switch]$DryRun,
    [switch]$NoPause
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_ui-helpers.ps1')

$isDry    = $DryRun -or ($env:WUM_DRY_RUN -eq '1')
$powercfg = Join-Path $env:SystemRoot 'System32\powercfg.exe'

switch ($Action) {
    'power-plans' {
        Write-ActionBanner -Title 'Windows Power Plans Viewer & Switcher'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would list Windows power schemes via powercfg /list and allow switching active scheme.' -ForegroundColor Yellow
            exit 0
        }

        $raw = @(& $powercfg /list)
        $plans = [System.Collections.Generic.List[hashtable]]::new()
        foreach ($line in $raw) {
            if ($line -match 'GUID:\s+([0-9a-fA-F-]{36})\s+\((.+?)\)(\s+\*)?$') {
                $plans.Add(@{
                    Guid   = $Matches[1]
                    Name   = $Matches[2]
                    Active = ($Matches.ContainsKey(3) -and -not [string]::IsNullOrWhiteSpace($Matches[3]))
                })
            }
        }

        if ($plans.Count -eq 0) {
            $raw | Write-Host
            Wait-WumFinish -NoPause:$NoPause
            exit 0
        }

        for ($i = 0; $i -lt $plans.Count; $i++) {
            $p = $plans[$i]
            $tag = if ($p.Active) { '  [ACTIVE]' } else { '' }
            $col = if ($p.Active) { 'Green' } else { 'White' }
            Write-Host ("  [{0}] {1,-32} {2}{3}" -f ($i + 1), $p.Name, $p.Guid, $tag) -ForegroundColor $col
        }
        Write-Host ''
        $pick = (Read-Host '  Enter plan number to activate (or press Enter to keep current)').Trim()
        if ($pick -match '^\d+$') {
            $idx = [int]$pick - 1
            if ($idx -ge 0 -and $idx -lt $plans.Count) {
                & $powercfg /setactive $plans[$idx].Guid
                Write-Host "  [OK] Active power plan set to '$($plans[$idx].Name)'." -ForegroundColor Green
            }
            else {
                Write-Host "  [WARN] Invalid plan number: $pick" -ForegroundColor Yellow
            }
        }
        Wait-WumFinish -NoPause:$NoPause
    }

    'battery-report' {
        Write-ActionBanner -Title 'Generate Battery Health Report (powercfg /batteryreport)'
        $outFile = Join-Path (Get-WumDesktopDir) 'battery-report.html'
        if ($isDry) {
            Write-Host "[DRY-RUN] Would run powercfg /batteryreport /output `"$outFile`" and open it." -ForegroundColor Yellow
            exit 0
        }

        $bat = @(Get-CimInstance -ClassName Win32_Battery -ErrorAction SilentlyContinue)
        if ($bat.Count -eq 0) {
            Write-Host '  [INFO] No battery was detected on this system (desktop PC).' -ForegroundColor Yellow
            Wait-WumFinish -NoPause:$NoPause
            exit 0
        }

        & $powercfg /batteryreport /output $outFile
        if (Test-Path -LiteralPath $outFile) {
            Write-Host "  [OK] Battery report saved to: $outFile" -ForegroundColor Green
            Start-Process -FilePath $outFile
        }
        Wait-WumFinish -NoPause:$NoPause
    }

    'sleep-study' {
        Write-ActionBanner -Title 'Generate Modern Standby Sleep Study (Admin)'
        $outFile = Join-Path (Get-WumDesktopDir) 'sleepstudy-report.html'
        if ($isDry) {
            Write-Host "[DRY-RUN] Would run powercfg /sleepstudy /output `"$outFile`" and open it." -ForegroundColor Yellow
            exit 0
        }

        & $powercfg /sleepstudy /output $outFile
        if (Test-Path -LiteralPath $outFile) {
            Write-Host "  [OK] Sleep Study report saved to: $outFile" -ForegroundColor Green
            Start-Process -FilePath $outFile
        }
        else {
            Write-Host '  [INFO] Sleep Study is only generated on Modern Standby (S0 Low Power Idle) systems.' -ForegroundColor Yellow
        }
        Wait-WumFinish -NoPause:$NoPause
    }

    'energy-report' {
        Write-ActionBanner -Title 'Power Efficiency Diagnostics (60-Second Trace, Admin)'
        $outFile = Join-Path (Get-WumDesktopDir) 'energy-report.html'
        if ($isDry) {
            Write-Host "[DRY-RUN] Would run powercfg /energy /output `"$outFile`" (60s trace) and open it." -ForegroundColor Yellow
            exit 0
        }

        Write-Host '  Tracing system power efficiency for 60 seconds. Please leave the PC idle...' -ForegroundColor Cyan
        & $powercfg /energy /output $outFile
        if (Test-Path -LiteralPath $outFile) {
            Write-Host "  [OK] Energy report saved to: $outFile" -ForegroundColor Green
            Start-Process -FilePath $outFile
        }
        Wait-WumFinish -NoPause:$NoPause
    }

    'hibernation-toggle' {
        Write-ActionBanner -Title 'Inspect & Toggle Hibernation / Sleep States (Admin)'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would inspect powercfg /a sleep states and prompt to enable/disable hibernation (powercfg /h on|off).' -ForegroundColor Yellow
            exit 0
        }

        Write-SectionHeader 'Available Sleep States (powercfg /a)'
        & $powercfg /a
        Write-Host ''
        Write-Host '  [1] Enable Hibernation  (powercfg /h on)' -ForegroundColor White
        Write-Host '  [2] Disable Hibernation (powercfg /h off - reclaims hiberfil.sys space)' -ForegroundColor White
        Write-Host '  [Enter] Keep current setting' -ForegroundColor DarkGray
        Write-Host ''
        $pick = (Read-Host '  Select option').Trim()
        switch ($pick) {
            '1' { & $powercfg /h on;  Write-Host '  [OK] Hibernation enabled.' -ForegroundColor Green }
            '2' { & $powercfg /h off; Write-Host '  [OK] Hibernation disabled.' -ForegroundColor Green }
            default { Write-Host '  No changes made.' -ForegroundColor DarkGray }
        }
        Wait-WumFinish -NoPause:$NoPause
    }
}
