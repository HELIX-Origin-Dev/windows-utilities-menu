<#
.SYNOPSIS
    Shared UI, confirmation, pause, and elevation helpers for native PowerShell 7 action scripts.
#>

function Write-ActionBanner {
    param([Parameter(Mandatory)][string]$Title)
    Write-Host ''
    Write-Host "  $Title" -ForegroundColor Cyan
    Write-Host ('  ' + ('-' * 74)) -ForegroundColor DarkGray
    Write-Host ''
}

function Write-SectionHeader {
    param([Parameter(Mandatory)][string]$Title)
    Write-Host ''
    Write-Host "  [$Title]" -ForegroundColor Cyan
}

function Test-WumAdmin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $pr = [Security.Principal.WindowsPrincipal]::new($id)
    return $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Confirm-WumAction {
    param(
        [Parameter(Mandatory)][string]$Prompt,
        [switch]$DefaultYes
    )
    $suffix = if ($DefaultYes) { '[Y/n]' } else { '[y/N]' }
    $ans = (Read-Host "  $Prompt $suffix").Trim()
    if ([string]::IsNullOrWhiteSpace($ans)) {
        return [bool]$DefaultYes
    }
    return ($ans -match '^[yY](es)?$')
}

function Wait-WumFinish {
    param([switch]$NoPause)
    if ($NoPause -or $env:WUM_NO_PAUSE -eq '1') { return }
    Write-Host ''
    Write-Host '  Press any key to continue...' -ForegroundColor DarkGray -NoNewline
    try {
        if (-not [Console]::IsInputRedirected) {
            $null = [Console]::ReadKey($true)
            Write-Host ''
            return
        }
    }
    catch {}
    Read-Host | Out-Null
}

function Get-WumDesktopDir {
    $desk = [Environment]::GetFolderPath('Desktop')
    if ([string]::IsNullOrWhiteSpace($desk)) {
        $desk = Join-Path $env:USERPROFILE 'Desktop'
    }
    return $desk
}
