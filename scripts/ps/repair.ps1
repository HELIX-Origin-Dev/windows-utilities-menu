<#
.SYNOPSIS
    Native Windows 11 System Repair & Servicing actions (PowerShell 7).
#>
param(
    [Parameter(Mandatory)]
    [ValidateSet('wu-reset', 'wu-status', 'chkdsk-scan')]
    [string]$Action,

    [switch]$DryRun,
    [switch]$NoPause
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_ui-helpers.ps1')

$isDry = $DryRun -or ($env:WUM_DRY_RUN -eq '1')

switch ($Action) {
    'wu-status' {
        Write-ActionBanner -Title 'Windows Update & Pending Reboot Status'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would inspect Windows Update services, pending reboot registry keys, and recent hotfixes.' -ForegroundColor Yellow
            exit 0
        }

        Write-SectionHeader 'Pending Reboot Checks'
        $rebootFlags = [ordered]@{
            'CBS RebootPending'           = Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'
            'WindowsUpdate RebootRequired'= Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'
            'PendingFileRenameOperations' = $null -ne (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -Name 'PendingFileRenameOperations' -ErrorAction SilentlyContinue)
        }
        $anyPending = $false
        foreach ($kv in $rebootFlags.GetEnumerator()) {
            if ($kv.Value) { $anyPending = $true }
            $color = if ($kv.Value) { 'Yellow' } else { 'Green' }
            $state = if ($kv.Value) { 'YES (Reboot Recommended)' } else { 'No' }
            Write-Host ("  {0,-32} : {1}" -f $kv.Key, $state) -ForegroundColor $color
        }
        Write-Host ("  Overall Reboot Required          : {0}" -f ($(if ($anyPending) { 'YES' } else { 'No' }))) -ForegroundColor $(if ($anyPending) { 'Yellow' } else { 'Green' })

        Write-SectionHeader 'Windows Update Core Services'
        Get-Service -Name 'wuauserv', 'bits', 'cryptsvc', 'TrustedInstaller', 'UsoSvc' -ErrorAction SilentlyContinue |
            Select-Object Name, Status, StartType, DisplayName |
            Format-Table -AutoSize | Out-String | Write-Host

        Write-SectionHeader 'Recent Installed Updates (Latest 10)'
        $hotfixes = @(Get-HotFix -ErrorAction SilentlyContinue | Sort-Object InstalledOn -Descending | Select-Object -First 10)
        if ($hotfixes.Count -gt 0) {
            $hotfixes | Select-Object HotFixID, Description, InstalledOn | Format-Table -AutoSize | Out-String | Write-Host
        }
        else {
            Write-Host '  No hotfix records returned.' -ForegroundColor DarkGray
        }

        Wait-WumFinish -NoPause:$NoPause
    }

    'wu-reset' {
        Write-ActionBanner -Title 'Reset Windows Update Components (Admin)'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would stop wuauserv/bits/cryptsvc/msiserver, back up SoftwareDistribution & catroot2, and restart services.' -ForegroundColor Yellow
            exit 0
        }

        Write-Host '  This will stop Windows Update services, rename SoftwareDistribution and catroot2' -ForegroundColor Yellow
        Write-Host '  cache folders (.bak), and restart the services cleanly.' -ForegroundColor Yellow
        Write-Host ''
        if (-not (Confirm-WumAction -Prompt 'Proceed with Windows Update component reset?')) {
            Write-Host '  [CANCELLED] No changes were made.' -ForegroundColor DarkGray
            Wait-WumFinish -NoPause:$NoPause
            exit 0
        }

        $services = @('wuauserv', 'cryptSvc', 'bits', 'msiserver')
        foreach ($svc in $services) {
            Write-Host "  Stopping $svc..." -ForegroundColor DarkGray
            Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue
        }

        $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
        foreach ($rel in @('SoftwareDistribution', 'System32\catroot2')) {
            $full = Join-Path $env:SystemRoot $rel
            if (Test-Path -LiteralPath $full) {
                $bak = "$full.bak-$stamp"
                try {
                    Rename-Item -LiteralPath $full -NewName (Split-Path -Leaf $bak) -Force -ErrorAction Stop
                    Write-Host "  [OK] Backed up $rel -> $(Split-Path -Leaf $bak)" -ForegroundColor Green
                }
                catch {
                    Write-Host "  [WARN] Could not rename $rel (file in use): $($_.Exception.Message)" -ForegroundColor Yellow
                }
            }
        }

        foreach ($svc in $services) {
            Write-Host "  Starting $svc..." -ForegroundColor DarkGray
            Start-Service -Name $svc -ErrorAction SilentlyContinue
        }

        Write-Host ''
        Write-Host '  [OK] Windows Update components reset completed.' -ForegroundColor Green
        Wait-WumFinish -NoPause:$NoPause
    }

    'chkdsk-scan' {
        Write-ActionBanner -Title 'Online NTFS Disk Check (chkdsk /scan)'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would run non-destructive online scan: chkdsk.exe C: /scan' -ForegroundColor Yellow
            exit 0
        }

        $sysDrive = $env:SystemDrive
        if ([string]::IsNullOrWhiteSpace($sysDrive)) { $sysDrive = 'C:' }
        $entered = (Read-Host "  Drive to scan online [Enter for $sysDrive]").Trim().TrimEnd('\')
        $target = if ([string]::IsNullOrWhiteSpace($entered)) { $sysDrive } else { $entered }
        if ($target -notmatch '^[A-Za-z]:$') {
            Write-Host "  [ERROR] Invalid drive letter '$target'. Use format like C: or D:." -ForegroundColor Red
            Wait-WumFinish -NoPause:$NoPause
            exit 1
        }

        Write-Host ''
        Write-Host "  Running online scan: chkdsk $target /scan ..." -ForegroundColor Cyan
        & (Join-Path $env:SystemRoot 'System32\chkdsk.exe') $target '/scan'
        $code = if ($null -ne $LASTEXITCODE) { [int]$LASTEXITCODE } else { 0 }
        Write-Host ''
        Write-Host "  chkdsk exited with code $code." -ForegroundColor $(if ($code -eq 0) { 'Green' } else { 'Yellow' })
        Wait-WumFinish -NoPause:$NoPause
        exit $code
    }
}
