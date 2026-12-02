<#
.SYNOPSIS
    Native Windows 11 WinGet info helper (PowerShell 7).
#>
param(
    [Parameter(Mandatory)]
    [ValidateSet('winget-info')]
    [string]$Action,

    [switch]$DryRun,
    [switch]$NoPause
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_ui-helpers.ps1')

$isDry = $DryRun -or ($env:WUM_DRY_RUN -eq '1')

switch ($Action) {
    'winget-info' {
        Write-ActionBanner -Title 'WinGet Version & Environment Information'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would run winget --info to inspect WinGet version, architecture, and log paths.' -ForegroundColor Yellow
            exit 0
        }

        $wg = Get-Command winget.exe -ErrorAction SilentlyContinue
        if (-not $wg) {
            Write-Host '  [ERROR] winget.exe was not found in PATH. Install App Installer from Microsoft Store.' -ForegroundColor Red
            Wait-WumFinish -NoPause:$NoPause
            exit 1
        }
        & $wg.Source --info
        Wait-WumFinish -NoPause:$NoPause
    }
}
