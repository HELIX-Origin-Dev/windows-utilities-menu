<#
.SYNOPSIS
    Native Windows 11 System Diagnostics & Info actions (PowerShell 7).
#>
param(
    [Parameter(Mandatory)]
    [ValidateSet('sys-overview', 'top-processes', 'event-errors', 'startup-apps', 'driver-audit')]
    [string]$Action,

    [switch]$DryRun,
    [switch]$NoPause
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_ui-helpers.ps1')

$isDry = $DryRun -or ($env:WUM_DRY_RUN -eq '1')

switch ($Action) {
    'sys-overview' {
        Write-ActionBanner -Title 'Windows 11 Hardware, OS & Uptime Dashboard'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would gather OS build, uptime, CPU, RAM usage, GPU, motherboard/BIOS, and Secure Boot/TPM summary.' -ForegroundColor Yellow
            exit 0
        }

        $os   = Get-CimInstance -ClassName Win32_OperatingSystem
        $cs   = Get-CimInstance -ClassName Win32_ComputerSystem
        $cpu  = Get-CimInstance -ClassName Win32_Processor | Select-Object -First 1
        $bios = Get-CimInstance -ClassName Win32_BIOS
        $gpus = @(Get-CimInstance -ClassName Win32_VideoController | ForEach-Object { $_.Name })

        $uptime   = (Get-Date) - $os.LastBootUpTime
        $upStr    = '{0}d {1}h {2}m' -f $uptime.Days, $uptime.Hours, $uptime.Minutes
        $totalRam = [Math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
        $freeRam  = [Math]::Round(($os.FreePhysicalMemory * 1KB) / 1GB, 1)
        $usedRam  = [Math]::Round($totalRam - $freeRam, 1)
        $ramPct   = if ($totalRam -gt 0) { [Math]::Round(($usedRam / $totalRam) * 100, 0) } else { 0 }

        $cv = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
        $dispVer = if ($cv -and $cv.PSObject.Properties['DisplayVersion']) { $cv.DisplayVersion } else { '' }
        $ubr     = if ($cv -and $cv.PSObject.Properties['UBR']) { ".$($cv.UBR)" } else { '' }

        $cpuName = if ($null -ne $cpu -and $cpu.Name) { "$($cpu.Name.Trim()) ($($cpu.NumberOfCores)C / $($cpu.NumberOfLogicalProcessors)T)" } else { '(unavailable)' }
        $biosStr = if ($null -ne $bios) { "$($bios.Manufacturer) $($bios.SMBIOSBIOSVersion)" } else { '(unavailable)' }
        $gpuStr  = if ($gpus.Count -gt 0) { $gpus -join ' | ' } else { '(unavailable)' }

        $rows = [ordered]@{
            'OS'           = "$($os.Caption) $dispVer (Build $($os.BuildNumber)$ubr, $($os.OSArchitecture))"
            'Host'         = "$($cs.Name) ($($cs.Manufacturer) $($cs.Model))"
            'Uptime'       = "$upStr (Booted $($os.LastBootUpTime.ToString('yyyy-MM-dd HH:mm')))"
            'PowerShell'   = "PS $($PSVersionTable.PSVersion)"
            'CPU'          = $cpuName
            'Memory'       = "$usedRam GB / $totalRam GB used ($ramPct%)"
            'GPU'          = $gpuStr
            'BIOS / UEFI'  = $biosStr
        }
        foreach ($kv in $rows.GetEnumerator()) {
            Write-Host ("  {0,-14} : {1}" -f $kv.Key, $kv.Value) -ForegroundColor White
        }

        Wait-WumFinish -NoPause:$NoPause
    }

    'top-processes' {
        Write-ActionBanner -Title 'Top Processes by CPU Time & Memory (Working Set)'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would list top 12 processes by memory usage and top 12 by CPU time.' -ForegroundColor Yellow
            exit 0
        }

        $procs = @(Get-Process -ErrorAction SilentlyContinue)

        Write-SectionHeader 'Top 12 by Memory (Working Set MB)'
        $procs | Sort-Object WorkingSet64 -Descending | Select-Object -First 12 |
            ForEach-Object {
                [pscustomobject]@{
                    PID       = $_.Id
                    Process   = $_.ProcessName
                    'RAM(MB)' = [Math]::Round($_.WorkingSet64 / 1MB, 1)
                    'CPU(s)'  = if ($null -ne $_.CPU) { [Math]::Round($_.CPU, 1) } else { 0 }
                    Handles   = $_.HandleCount
                }
            } | Format-Table -AutoSize | Out-String | Write-Host

        Write-SectionHeader 'Top 12 by Total CPU Time (Seconds)'
        $procs | Sort-Object CPU -Descending | Select-Object -First 12 |
            ForEach-Object {
                [pscustomobject]@{
                    PID       = $_.Id
                    Process   = $_.ProcessName
                    'CPU(s)'  = if ($null -ne $_.CPU) { [Math]::Round($_.CPU, 1) } else { 0 }
                    'RAM(MB)' = [Math]::Round($_.WorkingSet64 / 1MB, 1)
                }
            } | Format-Table -AutoSize | Out-String | Write-Host

        Wait-WumFinish -NoPause:$NoPause
    }

    'event-errors' {
        Write-ActionBanner -Title 'Recent Critical & Error Events (System & Application, Last 48h)'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would query System and Application event logs for recent Critical and Error events.' -ForegroundColor Yellow
            exit 0
        }

        $since = (Get-Date).AddHours(-48)
        $events = @(
            Get-WinEvent -FilterHashtable @{
                LogName   = @('System', 'Application')
                Level     = @(1, 2)
                StartTime = $since
            } -MaxEvents 25 -ErrorAction SilentlyContinue
        )

        if ($events.Count -eq 0) {
            Write-Host '  [OK] No Critical or Error events found in System/Application logs over the last 48 hours.' -ForegroundColor Green
        }
        else {
            $events | ForEach-Object {
                $rawMsg    = if ($null -ne $_.Message) { [string]$_.Message } else { '(no event message)' }
                $firstLine = (($rawMsg -split '\r?\n')[0]).Trim()
                if ($firstLine.Length -gt 64) { $firstLine = $firstLine.Substring(0, 63) + '...' }
                [pscustomobject]@{
                    Time     = $_.TimeCreated.ToString('MM-dd HH:mm')
                    Log      = $_.LogName.Substring(0, [Math]::Min(3, $_.LogName.Length))
                    Level    = $_.LevelDisplayName
                    Id       = $_.Id
                    Provider = $_.ProviderName
                    Summary  = $firstLine
                }
            } | Format-Table -AutoSize | Out-String | Write-Host
        }

        Wait-WumFinish -NoPause:$NoPause
    }

    'startup-apps' {
        Write-ActionBanner -Title 'Windows Startup Programs & Run Keys Audit'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would inspect HKCU/HKLM Run registry keys and Startup shell folders.' -ForegroundColor Yellow
            exit 0
        }

        $entries = [System.Collections.Generic.List[pscustomobject]]::new()
        $regPaths = @(
            @{ Scope = 'HKCU Run';     Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' },
            @{ Scope = 'HKLM Run';     Path = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run' },
            @{ Scope = 'HKLM Run32';   Path = 'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run' }
        )

        foreach ($rp in $regPaths) {
            if (Test-Path $rp.Path) {
                $item = Get-Item -Path $rp.Path -ErrorAction SilentlyContinue
                if ($null -ne $item) {
                    foreach ($name in $item.GetValueNames()) {
                        $val = [string]$item.GetValue($name)
                        if ($val.Length -gt 60) { $val = $val.Substring(0, 59) + '...' }
                        $entries.Add([pscustomobject]@{ Scope = $rp.Scope; Name = $name; Command = $val })
                    }
                }
            }
        }

        $startupDirs = @(
            @{ Scope = 'User Startup';   Dir = [Environment]::GetFolderPath('Startup') },
            @{ Scope = 'Common Startup'; Dir = [Environment]::GetFolderPath('CommonStartup') }
        )
        foreach ($sd in $startupDirs) {
            if ($sd.Dir -and (Test-Path -LiteralPath $sd.Dir)) {
                Get-ChildItem -LiteralPath $sd.Dir -File -ErrorAction SilentlyContinue |
                    Where-Object { $_.Name -ine 'desktop.ini' } |
                    ForEach-Object {
                        $entries.Add([pscustomobject]@{ Scope = $sd.Scope; Name = $_.Name; Command = $_.FullName })
                    }
            }
        }

        if ($entries.Count -gt 0) {
            $entries | Format-Table -AutoSize | Out-String | Write-Host
            Write-Host "  Total startup entries found: $($entries.Count)" -ForegroundColor DarkGray
        }
        else {
            Write-Host '  No startup entries found.' -ForegroundColor DarkGray
        }

        Wait-WumFinish -NoPause:$NoPause
    }

    'driver-audit' {
        Write-ActionBanner -Title 'Problem Devices & Driver Health Audit'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would scan Plug-and-Play devices for non-OK status and summarize installed drivers.' -ForegroundColor Yellow
            exit 0
        }

        Write-SectionHeader 'Devices Reporting Errors or Warnings'
        $bad = @(
            Get-PnpDevice -ErrorAction SilentlyContinue |
            Where-Object { $_.Status -notin @('OK', 'Unknown') } |
            Select-Object Status, Class, FriendlyName, Problem
        )
        if ($bad.Count -eq 0) {
            Write-Host '  [OK] Zero Plug-and-Play devices reporting active errors.' -ForegroundColor Green
        }
        else {
            $bad | Format-Table -AutoSize | Out-String | Write-Host
        }

        Write-SectionHeader 'Recent Third-Party Signed Drivers (Latest 12 by Date)'
        $drivers = @(
            Get-CimInstance -ClassName Win32_PnPSignedDriver -ErrorAction SilentlyContinue |
            Where-Object { $_.DeviceName -and $_.DriverDate -and $_.Manufacturer -notmatch '^Microsoft' } |
            Sort-Object DriverDate -Descending |
            Select-Object -First 12 |
            ForEach-Object {
                [pscustomobject]@{
                    Date    = $_.DriverDate.ToString('yyyy-MM-dd')
                    Version = $_.DriverVersion
                    Vendor  = $_.Manufacturer
                    Device  = $_.DeviceName
                }
            }
        )
        if ($drivers.Count -gt 0) {
            $drivers | Format-Table -AutoSize | Out-String | Write-Host
        }

        Wait-WumFinish -NoPause:$NoPause
    }
}
