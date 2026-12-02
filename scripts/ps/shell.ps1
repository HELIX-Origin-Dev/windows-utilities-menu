<#
.SYNOPSIS
    Native Windows 11 Shell, UI & Audio service actions (PowerShell 7).
#>
param(
    [Parameter(Mandatory)]
    [ValidateSet('restart-audio', 'restart-search')]
    [string]$Action,

    [switch]$DryRun,
    [switch]$NoPause
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_ui-helpers.ps1')

$isDry = $DryRun -or ($env:WUM_DRY_RUN -eq '1')

switch ($Action) {
    'restart-audio' {
        Write-ActionBanner -Title 'Restart Windows Audio Services (Admin)'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would restart AudioEndpointBuilder and Audiosrv services.' -ForegroundColor Yellow
            exit 0
        }

        try {
            foreach ($svc in @('Audiosrv', 'AudioEndpointBuilder')) {
                Write-Host "  Stopping $svc..." -ForegroundColor DarkGray
                Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue
            }
            foreach ($svc in @('AudioEndpointBuilder', 'Audiosrv')) {
                Write-Host "  Starting $svc..." -ForegroundColor DarkGray
                Start-Service -Name $svc -ErrorAction Stop
            }
            Get-Service -Name 'AudioEndpointBuilder', 'Audiosrv' |
                Select-Object Name, Status, DisplayName |
                Format-Table -AutoSize | Out-String | Write-Host

            Write-Host '  [OK] Windows Audio services restarted.' -ForegroundColor Green
        }
        catch {
            Write-Host "  [ERROR] Failed to restart audio services: $($_.Exception.Message)" -ForegroundColor Red
            Wait-WumFinish -NoPause:$NoPause
            exit 1
        }
        Wait-WumFinish -NoPause:$NoPause
    }

    'restart-search' {
        Write-ActionBanner -Title 'Restart Windows Search Indexer (Admin)'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would restart the Windows Search (WSearch) service.' -ForegroundColor Yellow
            exit 0
        }

        $svc = Get-Service -Name 'WSearch' -ErrorAction SilentlyContinue
        if (-not $svc) {
            Write-Host '  [WARN] Windows Search (WSearch) service was not found on this system.' -ForegroundColor Yellow
            Wait-WumFinish -NoPause:$NoPause
            exit 0
        }

        Write-Host '  Restarting WSearch service...' -ForegroundColor DarkGray
        try {
            Restart-Service -Name 'WSearch' -Force -ErrorAction Stop
            Get-Service -Name 'WSearch' | Select-Object Name, Status, StartType, DisplayName | Format-Table -AutoSize | Out-String | Write-Host
            Write-Host '  [OK] Windows Search service restarted.' -ForegroundColor Green
        }
        catch {
            Write-Host "  [ERROR] Failed to restart WSearch: $($_.Exception.Message)" -ForegroundColor Red
            Wait-WumFinish -NoPause:$NoPause
            exit 1
        }
        Wait-WumFinish -NoPause:$NoPause
    }
}
