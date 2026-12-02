<#
.SYNOPSIS
    Native Windows 11 Storage & Cleanup actions (PowerShell 7).
#>
param(
    [Parameter(Mandatory)]
    [ValidateSet('disk-health', 'empty-recycle-bin', 'storage-sense', 'trim-drives')]
    [string]$Action,

    [switch]$DryRun,
    [switch]$NoPause
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_ui-helpers.ps1')

$isDry = $DryRun -or ($env:WUM_DRY_RUN -eq '1')

switch ($Action) {
    'disk-health' {
        Write-ActionBanner -Title 'Disk Space, Volumes & Physical Drive Health'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would inspect logical volumes, free space percentages, physical disk health, and SMART reliability counters.' -ForegroundColor Yellow
            exit 0
        }

        Write-SectionHeader 'Logical Volumes'
        $vols = @(
            Get-Volume -ErrorAction SilentlyContinue |
            Where-Object { $_.DriveLetter } |
            Sort-Object DriveLetter |
            ForEach-Object {
                $sizeGb = [Math]::Round($_.Size / 1GB, 1)
                $freeGb = [Math]::Round($_.SizeRemaining / 1GB, 1)
                $usedPct = if ($_.Size -gt 0) { [Math]::Round((($_.Size - $_.SizeRemaining) / $_.Size) * 100, 1) } else { 0 }
                [pscustomobject]@{
                    Drive      = "$($_.DriveLetter):"
                    Label      = $_.FileSystemLabel
                    FS         = $_.FileSystem
                    'Size(GB)' = $sizeGb
                    'Free(GB)' = $freeGb
                    'Used(%)'  = "$usedPct%"
                    Health     = $_.HealthStatus
                }
            }
        )
        if ($vols.Count -gt 0) {
            $vols | Format-Table -AutoSize | Out-String | Write-Host
        }

        Write-SectionHeader 'Physical Disks & Health'
        $disks = @(
            Get-PhysicalDisk -ErrorAction SilentlyContinue |
            ForEach-Object {
                [pscustomobject]@{
                    Device   = $_.FriendlyName
                    Media    = $_.MediaType
                    Bus      = $_.BusType
                    'Size(GB)' = [Math]::Round($_.Size / 1GB, 0)
                    Health   = $_.HealthStatus
                    Status   = $_.OperationalStatus
                }
            }
        )
        if ($disks.Count -gt 0) {
            $disks | Format-Table -AutoSize | Out-String | Write-Host
        }

        if (Test-WumAdmin) {
            Write-SectionHeader 'Storage Reliability / SMART Counters (Admin)'
            $rel = @(
                Get-PhysicalDisk -ErrorAction SilentlyContinue | ForEach-Object {
                    $c = $_ | Get-StorageReliabilityCounter -ErrorAction SilentlyContinue
                    if ($c) {
                        [pscustomobject]@{
                            Device     = $_.FriendlyName
                            'Temp(C)'  = $c.Temperature
                            'Wear(%)'  = $c.Wear
                            ReadErr    = $c.ReadErrorsTotal
                            WriteErr   = $c.WriteErrorsTotal
                            PowerHours = $c.PowerOnHours
                        }
                    }
                }
            )
            if ($rel.Count -gt 0) {
                $rel | Format-Table -AutoSize | Out-String | Write-Host
            }
        }
        else {
            Write-Host '  [NOTE] Run elevated to include detailed SMART temperature/wear counters.' -ForegroundColor DarkGray
        }

        Wait-WumFinish -NoPause:$NoPause
    }

    'empty-recycle-bin' {
        Write-ActionBanner -Title 'Empty Windows Recycle Bin'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would confirm and empty the Windows Recycle Bin across local drives.' -ForegroundColor Yellow
            exit 0
        }

        Write-Host '  This permanently deletes all items currently in the Recycle Bin.' -ForegroundColor Yellow
        if (-not (Confirm-WumAction -Prompt 'Empty the Recycle Bin permanently?')) {
            Write-Host '  [CANCELLED] Recycle Bin left untouched.' -ForegroundColor DarkGray
            Wait-WumFinish -NoPause:$NoPause
            exit 0
        }

        Clear-RecycleBin -Force -ErrorAction SilentlyContinue
        Write-Host '  [OK] Recycle Bin emptied.' -ForegroundColor Green
        Wait-WumFinish -NoPause:$NoPause
    }

    'storage-sense' {
        Write-ActionBanner -Title 'Open Windows 11 Storage Settings'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would open Windows 11 Storage Settings (ms-settings:storagesense).' -ForegroundColor Yellow
            exit 0
        }

        Start-Process 'ms-settings:storagesense'
        Write-Host '  [OK] Opened Windows 11 Storage Settings.' -ForegroundColor Green
    }

    'trim-drives' {
        Write-ActionBanner -Title 'Optimize / TRIM Fixed Drives (Admin)'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would run Optimize-Volume -ReTrim on all fixed NTFS/ReFS volumes with drive letters.' -ForegroundColor Yellow
            exit 0
        }

        $fixed = @(Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter -and $_.DriveType -eq 'Fixed' })
        if ($fixed.Count -eq 0) {
            Write-Host '  No fixed volumes with drive letters found.' -ForegroundColor Yellow
            Wait-WumFinish -NoPause:$NoPause
            exit 0
        }

        foreach ($v in $fixed) {
            Write-Host "  Optimizing / ReTrimming drive $($v.DriveLetter): ($($v.FileSystemLabel))..." -ForegroundColor Cyan
            try {
                Optimize-Volume -DriveLetter $v.DriveLetter -ReTrim -ErrorAction Stop
                Write-Host "  [OK] Drive $($v.DriveLetter): optimized." -ForegroundColor Green
            }
            catch {
                Write-Host "  [WARN] Drive $($v.DriveLetter): $($_.Exception.Message)" -ForegroundColor Yellow
            }
        }

        Wait-WumFinish -NoPause:$NoPause
    }
}
