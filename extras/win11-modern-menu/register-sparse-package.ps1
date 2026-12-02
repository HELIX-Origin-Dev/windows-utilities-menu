<#
.SYNOPSIS
    Experimental PowerShell 7 helper for registering or removing a signed Sparse MSIX
    package for Windows 11's modern top-level context menu.
.DESCRIPTION
    Windows 11's compact top-level right-click menu requires a signed Sparse MSIX
    package paired with a compiled COM IExplorerCommand DLL. See
    docs/developer/win11-modern-menu.md for full prerequisites and build instructions.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('Register', 'Unregister', 'Status')]
    [string]$Action,

    [string]$SparseMsixPath = (Join-Path $PSScriptRoot 'WindowsUtilitiesMenu.ModernBridge.msix'),

    [string]$ExternalLocation = (Join-Path $env:LocalAppData 'WindowsUtilitiesMenu')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$PackageName = 'HELIXOriginDev.WindowsUtilitiesMenu.ModernBridge'

switch ($Action) {
    'Status' {
        $pkg = Get-AppxPackage -Name $PackageName -ErrorAction SilentlyContinue
        if ($pkg) {
            Write-Output "[INSTALLED] $($pkg.PackageFullName) -> $($pkg.InstallLocation)"
        }
        else {
            Write-Output "[NOT INSTALLED] $PackageName"
        }
    }
    'Register' {
        if (-not (Test-Path -LiteralPath $SparseMsixPath -PathType Leaf)) {
            throw "Signed sparse MSIX package not found: $SparseMsixPath. Build and sign it first (see docs/developer/win11-modern-menu.md)."
        }
        if (-not (Test-Path -LiteralPath $ExternalLocation -PathType Container)) {
            throw "External location directory not found: $ExternalLocation. Deploy Windows Utilities Menu first."
        }
        $comDll = Join-Path $ExternalLocation 'WindowsUtilitiesExplorerCommand.dll'
        if (-not (Test-Path -LiteralPath $comDll -PathType Leaf)) {
            throw "Compiled IExplorerCommand COM DLL not found at: $comDll. See docs/developer/win11-modern-menu.md."
        }

        Write-Host "[INFO] Registering sparse MSIX package against $ExternalLocation..." -ForegroundColor Cyan
        Add-AppxPackage -Path $SparseMsixPath -ExternalLocation $ExternalLocation
        Write-Host '[OK] Sparse MSIX bridge registered. Restart File Explorer to load the top-level menu.' -ForegroundColor Green
    }
    'Unregister' {
        $pkg = Get-AppxPackage -Name $PackageName -ErrorAction SilentlyContinue
        if (-not $pkg) {
            Write-Host "[SKIP] $PackageName is not currently registered." -ForegroundColor Yellow
            return
        }
        Remove-AppxPackage -Package $pkg.PackageFullName
        Write-Host "[OK] Unregistered $($pkg.PackageFullName)." -ForegroundColor Green
    }
}
