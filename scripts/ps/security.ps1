<#
.SYNOPSIS
    Native Windows 11 Security, Defender & Firewall actions (PowerShell 7).
#>
param(
    [Parameter(Mandatory)]
    [ValidateSet('defender-status', 'defender-update', 'defender-quick-scan', 'firewall-status', 'tpm-bitlocker', 'local-accounts', 'security-center')]
    [string]$Action,

    [switch]$DryRun,
    [switch]$NoPause
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_ui-helpers.ps1')

$isDry = $DryRun -or ($env:WUM_DRY_RUN -eq '1')

switch ($Action) {
    'defender-status' {
        Write-ActionBanner -Title 'Microsoft Defender Antivirus Status'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would inspect Microsoft Defender protection status, signature version, and last scan timestamps.' -ForegroundColor Yellow
            exit 0
        }

        try {
            $mp = Get-MpComputerStatus -ErrorAction Stop
            $rows = [ordered]@{
                'Antivirus Enabled'       = $mp.AntivirusEnabled
                'Real-Time Protection'    = $mp.RealTimeProtectionEnabled
                'Behavior Monitor'        = $mp.BehaviorMonitorEnabled
                'Tamper Protection'       = $mp.IsTamperProtected
                'Engine Version'          = $mp.AMEngineVersion
                'AV Signature Version'    = "$($mp.AntivirusSignatureVersion) (Age: $($mp.AntivirusSignatureAge) day(s))"
                'Last Quick Scan'         = $mp.QuickScanEndTime
                'Last Full Scan'          = $mp.FullScanEndTime
            }
            foreach ($kv in $rows.GetEnumerator()) {
                Write-Host ("  {0,-24} : {1}" -f $kv.Key, $kv.Value) -ForegroundColor White
            }
        }
        catch {
            Write-Host "  [WARN] Could not query Defender status: $($_.Exception.Message)" -ForegroundColor Yellow
        }

        Wait-WumFinish -NoPause:$NoPause
    }

    'defender-update' {
        Write-ActionBanner -Title 'Update Microsoft Defender Signatures (Admin)'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would run Update-MpSignature to fetch the latest Microsoft Defender definitions.' -ForegroundColor Yellow
            exit 0
        }

        Write-Host '  Updating Microsoft Defender security intelligence signatures...' -ForegroundColor Cyan
        try {
            Update-MpSignature -ErrorAction Stop
            $mp = Get-MpComputerStatus -ErrorAction SilentlyContinue
            if ($mp) {
                Write-Host "  [OK] Current signature version: $($mp.AntivirusSignatureVersion) (Updated: $($mp.AntivirusSignatureLastUpdated))" -ForegroundColor Green
            }
            else {
                Write-Host '  [OK] Signature update completed.' -ForegroundColor Green
            }
        }
        catch {
            Write-Host "  [ERROR] Defender signature update failed: $($_.Exception.Message)" -ForegroundColor Red
            Wait-WumFinish -NoPause:$NoPause
            exit 1
        }
        Wait-WumFinish -NoPause:$NoPause
    }

    'defender-quick-scan' {
        Write-ActionBanner -Title 'Run Microsoft Defender Quick Scan (Admin)'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would run Start-MpScan -ScanType QuickScan.' -ForegroundColor Yellow
            exit 0
        }

        Write-Host '  Starting Microsoft Defender Quick Scan (this may take a few minutes)...' -ForegroundColor Cyan
        try {
            Start-MpScan -ScanType QuickScan -ErrorAction Stop
            Write-Host '  [OK] Microsoft Defender Quick Scan completed.' -ForegroundColor Green
        }
        catch {
            Write-Host "  [ERROR] Defender Quick Scan failed: $($_.Exception.Message)" -ForegroundColor Red
            Wait-WumFinish -NoPause:$NoPause
            exit 1
        }
        Wait-WumFinish -NoPause:$NoPause
    }

    'firewall-status' {
        Write-ActionBanner -Title 'Windows Defender Firewall Profiles & Inbound Summary'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would inspect Domain, Private, and Public Windows Firewall profiles and enabled inbound allow rule count.' -ForegroundColor Yellow
            exit 0
        }

        Write-SectionHeader 'Firewall Profiles'
        Get-NetFirewallProfile -ErrorAction SilentlyContinue |
            Select-Object Name, Enabled, DefaultInboundAction, DefaultOutboundAction |
            Format-Table -AutoSize | Out-String | Write-Host

        $inAllow = @(Get-NetFirewallRule -Direction Inbound -Action Allow -Enabled True -ErrorAction SilentlyContinue)
        Write-Host "  Active Inbound Allow rules: $($inAllow.Count)" -ForegroundColor DarkGray
        Wait-WumFinish -NoPause:$NoPause
    }

    'tpm-bitlocker' {
        Write-ActionBanner -Title 'TPM, Secure Boot & BitLocker Status'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would inspect TPM presence/readiness, UEFI Secure Boot state, and BitLocker volume protection status.' -ForegroundColor Yellow
            exit 0
        }

        Write-SectionHeader 'UEFI Secure Boot'
        try {
            $sb = Confirm-SecureBootUEFI -ErrorAction Stop
            Write-Host ("  Secure Boot Enabled : {0}" -f $sb) -ForegroundColor $(if ($sb) { 'Green' } else { 'Yellow' })
        }
        catch {
            Write-Host "  Secure Boot         : $($_.Exception.Message) (run elevated if access denied)" -ForegroundColor DarkGray
        }

        Write-SectionHeader 'TPM Status'
        try {
            $tpm = Get-Tpm -ErrorAction Stop
            Write-Host ("  TPM Present / Ready : {0} / {1} (Enabled: {2})" -f $tpm.TpmPresent, $tpm.TpmReady, $tpm.TpmEnabled) -ForegroundColor White
        }
        catch {
            Write-Host "  TPM                 : $($_.Exception.Message) (requires Administrator)" -ForegroundColor DarkGray
        }

        Write-SectionHeader 'BitLocker / Device Encryption'
        if (Test-WumAdmin) {
            $bde = Join-Path $env:SystemRoot 'System32\manage-bde.exe'
            if (Test-Path -LiteralPath $bde) {
                & $bde -status
            }
            else {
                Write-Host '  manage-bde.exe not available on this Windows edition.' -ForegroundColor DarkGray
            }
        }
        else {
            Write-Host '  [NOTE] Run elevated to view BitLocker volume protection status via manage-bde.' -ForegroundColor DarkGray
        }

        Wait-WumFinish -NoPause:$NoPause
    }

    'local-accounts' {
        Write-ActionBanner -Title 'Local User Accounts & Administrators Audit'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would list local Windows user accounts and members of the local Administrators group.' -ForegroundColor Yellow
            exit 0
        }

        Write-SectionHeader 'Local Users'
        Get-LocalUser -ErrorAction SilentlyContinue |
            Select-Object Name, Enabled, LastLogon, PasswordRequired, Description |
            Format-Table -AutoSize | Out-String | Write-Host

        Write-SectionHeader 'Local Administrators Group Members'
        Get-LocalGroupMember -Group 'Administrators' -ErrorAction SilentlyContinue |
            Select-Object ObjectClass, PrincipalSource, Name |
            Format-Table -AutoSize | Out-String | Write-Host

        Wait-WumFinish -NoPause:$NoPause
    }

    'security-center' {
        Write-ActionBanner -Title 'Open Windows Security Center'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would open the Windows Security app (windowsdefender:).' -ForegroundColor Yellow
            exit 0
        }

        Start-Process 'windowsdefender:'
        Write-Host '  [OK] Opened Windows Security.' -ForegroundColor Green
    }
}
