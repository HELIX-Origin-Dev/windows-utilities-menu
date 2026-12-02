<#
.SYNOPSIS
    Single source of truth for all Windows Utilities Menu categories and actions.
.DESCRIPTION
    Defines every native and external utility module, CLI action ID, interactive
    menu hotkey, Windows Registry cascading submenu structure, and verified
    official Windows 11 / Sysinternals icon path.
    Consumed by scripts\menu.ps1 (CLI + TUI) and scripts\configure-menu.ps1 (.reg generator).
#>

function Get-WumCatalog {
    [CmdletBinding()]
    param(
        [string]$ModulesDir = (Join-Path $PSScriptRoot 'modules')
    )

    $modules = [System.Collections.Generic.List[hashtable]]::new()
    $builtIn = @(
        @{
            MenuKey         = '1'
            RegSubKey       = '01_Repair'
            Name            = 'System Repair'
            Description     = 'DISM image repair, SFC scan, combined repair, WinSxS cleanup'
            Icon            = '%SystemRoot%\System32\rstrui.exe,-155'
            SeparatorBefore = $false
            Optional        = $false
            Items           = @(
                @{
                    Id              = 'dism-repair'
                    MenuKey         = '1'
                    RegSubKey       = '01_DISM_RestoreHealth'
                    Label           = 'DISM Restore Image Health (Admin)'
                    Type            = 'Batch'
                    Script          = 'dism-repair.bat'
                    Icon            = '%SystemRoot%\System32\imageres.dll,-102'
                    SeparatorBefore = $false
                    RequiresAdmin   = $true
                },
                @{
                    Id              = 'sfc-scan'
                    MenuKey         = '2'
                    RegSubKey       = '02_SFC_ScanNow'
                    Label           = 'SFC Scan System Files (Admin)'
                    Type            = 'Batch'
                    Script          = 'sfc-scan.bat'
                    Icon            = '%SystemRoot%\System32\imageres.dll,-78'
                    SeparatorBefore = $false
                    RequiresAdmin   = $true
                },
                @{
                    Id              = 'full-repair'
                    MenuKey         = '3'
                    RegSubKey       = '03_Full_Repair'
                    Label           = 'Full Repair: DISM + SFC (Admin)'
                    Type            = 'Batch'
                    Script          = 'full-system-repair.bat'
                    Icon            = '%SystemRoot%\System32\rstrui.exe,-155'
                    SeparatorBefore = $true
                    RequiresAdmin   = $true
                },
                @{
                    Id              = 'dism-cleanup'
                    MenuKey         = '4'
                    RegSubKey       = '04_Component_Cleanup'
                    Label           = 'DISM Component Store Cleanup (Admin)'
                    Type            = 'Batch'
                    Script          = 'dism-cleanup.bat'
                    Icon            = '%SystemRoot%\System32\cleanmgr.exe,0'
                    SeparatorBefore = $false
                    RequiresAdmin   = $true
                }
            )
        },
        @{
            MenuKey         = '2'
            RegSubKey       = '02_ShellUI'
            Name            = 'Shell & UI Fixes'
            Description     = 'Restart File Explorer, Start Menu, refresh icon cache, kill frozen tasks'
            Icon            = '%SystemRoot%\explorer.exe,0'
            SeparatorBefore = $false
            Optional        = $false
            Items           = @(
                @{
                    Id              = 'restart-explorer'
                    MenuKey         = '1'
                    RegSubKey       = '01_Restart_Explorer'
                    Label           = 'Restart File Explorer'
                    Type            = 'Batch'
                    Script          = 'restart-explorer.bat'
                    Icon            = '%SystemRoot%\explorer.exe,0'
                    SeparatorBefore = $false
                    RequiresAdmin   = $false
                },
                @{
                    Id              = 'restart-start-menu'
                    MenuKey         = '2'
                    RegSubKey       = '02_Restart_Start_Menu'
                    Label           = 'Restart Start Menu & Search'
                    Type            = 'Batch'
                    Script          = 'restart-start-menu.bat'
                    Icon            = '%SystemRoot%\System32\imageres.dll,-109'
                    SeparatorBefore = $false
                    RequiresAdmin   = $false
                },
                @{
                    Id              = 'restart-shell-all'
                    MenuKey         = '3'
                    RegSubKey       = '03_Restart_Shell_All'
                    Label           = 'Restart Explorer & Start Menu (All)'
                    Type            = 'Batch'
                    Script          = 'restart-shell-all.bat'
                    Icon            = '%SystemRoot%\explorer.exe,0'
                    SeparatorBefore = $false
                    RequiresAdmin   = $false
                },
                @{
                    Id              = 'refresh-icon-cache'
                    MenuKey         = '4'
                    RegSubKey       = '04_Refresh_Icon_Cache'
                    Label           = 'Refresh Icon & Thumbnail Cache'
                    Type            = 'Batch'
                    Script          = 'refresh-icon-cache.bat'
                    Icon            = '%SystemRoot%\System32\shell32.dll,-238'
                    SeparatorBefore = $true
                    RequiresAdmin   = $false
                },
                @{
                    Id              = 'kill-frozen-tasks'
                    MenuKey         = '5'
                    RegSubKey       = '05_Kill_Frozen_Tasks'
                    Label           = 'Kill Not Responding Tasks'
                    Type            = 'Batch'
                    Script          = 'kill-frozen-tasks.bat'
                    Icon            = '%SystemRoot%\System32\Taskmgr.exe,0'
                    SeparatorBefore = $true
                    RequiresAdmin   = $false
                }
            )
        },
        @{
            MenuKey         = '3'
            RegSubKey       = '03_NetworkCleanup'
            Name            = 'Network & Cleanup'
            Description     = 'Flush DNS, clear temp files, reset print spooler, clear clipboard'
            Icon            = '%SystemRoot%\System32\cleanmgr.exe,0'
            SeparatorBefore = $false
            Optional        = $false
            Items           = @(
                @{
                    Id              = 'flush-dns'
                    MenuKey         = '1'
                    RegSubKey       = '01_Flush_DNS'
                    Label           = 'Flush DNS Cache (Admin)'
                    Type            = 'Batch'
                    Script          = 'flush-dns.bat'
                    Icon            = '%SystemRoot%\System32\netcenter.dll,-1'
                    SeparatorBefore = $false
                    RequiresAdmin   = $true
                },
                @{
                    Id              = 'clear-temp'
                    MenuKey         = '2'
                    RegSubKey       = '02_Clear_Temp'
                    Label           = 'Clear Temporary Files'
                    Type            = 'Batch'
                    Script          = 'clear-temp.bat'
                    Icon            = '%SystemRoot%\System32\cleanmgr.exe,0'
                    SeparatorBefore = $false
                    RequiresAdmin   = $false
                },
                @{
                    Id              = 'reset-print-spooler'
                    MenuKey         = '3'
                    RegSubKey       = '03_Reset_Print_Spooler'
                    Label           = 'Reset Print Spooler (Admin)'
                    Type            = 'Batch'
                    Script          = 'reset-print-spooler.bat'
                    Icon            = '%SystemRoot%\System32\printui.dll,0'
                    SeparatorBefore = $false
                    RequiresAdmin   = $true
                },
                @{
                    Id              = 'clear-clipboard'
                    MenuKey         = '4'
                    RegSubKey       = '04_Clear_Clipboard'
                    Label           = 'Clear Clipboard'
                    Type            = 'Batch'
                    Script          = 'clear-clipboard.bat'
                    Icon            = '%SystemRoot%\System32\imageres.dll,-55'
                    SeparatorBefore = $true
                    RequiresAdmin   = $false
                }
            )
        },
        @{
            MenuKey         = '4'
            RegSubKey       = '04_AdminTools'
            Name            = 'Quick Admin Tools'
            Description     = 'Windows Terminal (Admin), TaskMgr, ResMon, Services, EventVwr, DevMgmt, Regedit'
            Icon            = '%SystemRoot%\System32\imageres.dll,-114'
            SeparatorBefore = $true
            Optional        = $false
            Items           = @(
                @{
                    Id              = 'terminal-admin'
                    MenuKey         = '1'
                    RegSubKey       = '01_Terminal_Admin'
                    Label           = 'Windows Terminal (Admin)'
                    Type            = 'Batch'
                    Script          = 'open-terminal-admin.bat'
                    Icon            = '%SystemRoot%\System32\cmd.exe,0'
                    DynamicIcon     = 'WindowsTerminal'
                    SeparatorBefore = $false
                    RequiresAdmin   = $true
                },
                @{
                    Id              = 'task-manager'
                    MenuKey         = '2'
                    RegSubKey       = '02_Task_Manager'
                    Label           = 'Task Manager'
                    Type            = 'NativeExe'
                    Exe             = 'taskmgr.exe'
                    Args            = @()
                    Icon            = '%SystemRoot%\System32\Taskmgr.exe,0'
                    SeparatorBefore = $false
                    RequiresAdmin   = $false
                },
                @{
                    Id              = 'resource-monitor'
                    MenuKey         = '3'
                    RegSubKey       = '03_Resource_Monitor'
                    Label           = 'Resource Monitor'
                    Type            = 'NativeExe'
                    Exe             = 'resmon.exe'
                    Args            = @()
                    Icon            = '%SystemRoot%\System32\wdc.dll,-108'
                    SeparatorBefore = $false
                    RequiresAdmin   = $false
                },
                @{
                    Id              = 'services'
                    MenuKey         = '4'
                    RegSubKey       = '04_Services'
                    Label           = 'Services'
                    Type            = 'NativeExe'
                    Exe             = 'mmc.exe'
                    Args            = @('services.msc')
                    Icon            = '%SystemRoot%\System32\filemgmt.dll,0'
                    SeparatorBefore = $true
                    RequiresAdmin   = $false
                },
                @{
                    Id              = 'event-viewer'
                    MenuKey         = '5'
                    RegSubKey       = '05_Event_Viewer'
                    Label           = 'Event Viewer'
                    Type            = 'NativeExe'
                    Exe             = 'mmc.exe'
                    Args            = @('eventvwr.msc')
                    Icon            = '%SystemRoot%\System32\miguiresource.dll,0'
                    SeparatorBefore = $false
                    RequiresAdmin   = $false
                },
                @{
                    Id              = 'device-manager'
                    MenuKey         = '6'
                    RegSubKey       = '06_Device_Manager'
                    Label           = 'Device Manager'
                    Type            = 'NativeExe'
                    Exe             = 'mmc.exe'
                    Args            = @('devmgmt.msc')
                    Icon            = '%SystemRoot%\System32\devmgr.dll,-201'
                    SeparatorBefore = $false
                    RequiresAdmin   = $false
                },
                @{
                    Id              = 'registry-editor'
                    MenuKey         = '7'
                    RegSubKey       = '07_Registry_Editor'
                    Label           = 'Registry Editor (Admin)'
                    Type            = 'NativeExe'
                    Exe             = 'regedit.exe'
                    Args            = @()
                    Icon            = '%SystemRoot%\regedit.exe,-100'
                    SeparatorBefore = $false
                    RequiresAdmin   = $true
                }
            )
        },
        @{
            MenuKey         = '5'
            RegSubKey       = '05_PowerBoot'
            Name            = 'Power & Boot'
            Description     = 'Restart graphics driver (Win+Ctrl+Shift+B), UEFI/BIOS reboot, Safe Mode toggle'
            Icon            = '%SystemRoot%\System32\shell32.dll,-28'
            SeparatorBefore = $false
            Optional        = $false
            Items           = @(
                @{
                    Id              = 'restart-gpu-driver'
                    MenuKey         = '1'
                    RegSubKey       = '01_Restart_GPU_Driver'
                    Label           = 'Restart Graphics Driver (Win+Ctrl+Shift+B)'
                    Type            = 'Batch'
                    Script          = 'restart-gpu-driver.bat'
                    Icon            = '%SystemRoot%\System32\display.dll,-1'
                    SeparatorBefore = $false
                    RequiresAdmin   = $false
                },
                @{
                    Id              = 'reboot-uefi'
                    MenuKey         = '2'
                    RegSubKey       = '02_Reboot_UEFI'
                    Label           = 'Reboot to UEFI / BIOS (Admin)'
                    Type            = 'Batch'
                    Script          = 'reboot-uefi.bat'
                    Icon            = '%SystemRoot%\System32\imageres.dll,-109'
                    SeparatorBefore = $true
                    RequiresAdmin   = $true
                },
                @{
                    Id              = 'toggle-safe-mode'
                    MenuKey         = '3'
                    RegSubKey       = '03_Safe_Mode_Toggle'
                    Label           = 'Toggle Safe Mode Boot (Admin)'
                    Type            = 'Batch'
                    Script          = 'toggle-safe-mode.bat'
                    Icon            = '%SystemRoot%\System32\msconfig.exe,-3000'
                    SeparatorBefore = $false
                    RequiresAdmin   = $true
                }
            )
        },
        @{
            MenuKey         = '6'
            RegSubKey       = '06_Sysinternals'
            Name            = 'Sysinternals Suite'
            Description     = 'Process Explorer, Autoruns, ProcMon, TCPView, RAMMap, VMMap, DiskView, WinObj, DebugView, ZoomIt'
            Icon            = '%SystemRoot%\System32\Taskmgr.exe,0'
            SeparatorBefore = $true
            Optional        = $true
            Items           = @(
                @{
                    Id              = 'sys-procexp'
                    ShortAlias      = 'procexp'
                    MenuKey         = '1'
                    RegSubKey       = '01_ProcessExplorer'
                    Label           = 'Process Explorer'
                    Type            = 'Sysinternals'
                    Exe64           = 'procexp64.exe'
                    Exe32           = 'procexp.exe'
                    Icon            = '%SystemRoot%\System32\Taskmgr.exe,0'
                    SeparatorBefore = $false
                    RequiresAdmin   = $false
                },
                @{
                    Id              = 'sys-autoruns'
                    ShortAlias      = 'autoruns'
                    MenuKey         = '2'
                    RegSubKey       = '02_Autoruns'
                    Label           = 'Autoruns (Startup Manager)'
                    Type            = 'Sysinternals'
                    Exe64           = 'Autoruns64.exe'
                    Exe32           = 'Autoruns.exe'
                    Icon            = '%SystemRoot%\System32\msconfig.exe,-3000'
                    SeparatorBefore = $false
                    RequiresAdmin   = $false
                },
                @{
                    Id              = 'sys-procmon'
                    ShortAlias      = 'procmon'
                    MenuKey         = '3'
                    RegSubKey       = '03_ProcessMonitor'
                    Label           = 'Process Monitor (ProcMon)'
                    Type            = 'Sysinternals'
                    Exe64           = 'Procmon64.exe'
                    Exe32           = 'Procmon.exe'
                    Icon            = '%SystemRoot%\System32\wdc.dll,-108'
                    SeparatorBefore = $false
                    RequiresAdmin   = $true
                },
                @{
                    Id              = 'sys-tcpview'
                    ShortAlias      = 'tcpview'
                    MenuKey         = '4'
                    RegSubKey       = '04_TCPView'
                    Label           = 'TCPView (Active Connections)'
                    Type            = 'Sysinternals'
                    Exe64           = 'tcpview64.exe'
                    Exe32           = 'tcpview.exe'
                    Icon            = '%SystemRoot%\System32\netcenter.dll,-1'
                    SeparatorBefore = $true
                    RequiresAdmin   = $false
                },
                @{
                    Id              = 'sys-rammap'
                    ShortAlias      = 'rammap'
                    MenuKey         = '5'
                    RegSubKey       = '05_RAMMap'
                    Label           = 'RAMMap (Memory Analyzer)'
                    Type            = 'Sysinternals'
                    Exe64           = 'RAMMap64.exe'
                    Exe32           = 'RAMMap.exe'
                    Icon            = '%SystemRoot%\System32\wdc.dll,-108'
                    SeparatorBefore = $false
                    RequiresAdmin   = $true
                },
                @{
                    Id              = 'sys-vmmap'
                    ShortAlias      = 'vmmap'
                    MenuKey         = '6'
                    RegSubKey       = '06_VMMap'
                    Label           = 'VMMap (Virtual Memory)'
                    Type            = 'Sysinternals'
                    Exe64           = 'vmmap64.exe'
                    Exe32           = 'vmmap.exe'
                    Icon            = '%SystemRoot%\System32\wdc.dll,-108'
                    SeparatorBefore = $false
                    RequiresAdmin   = $false
                },
                @{
                    Id              = 'sys-diskview'
                    ShortAlias      = 'diskview'
                    MenuKey         = '7'
                    RegSubKey       = '07_DiskView'
                    Label           = 'DiskView (Disk Sector Map)'
                    Type            = 'Sysinternals'
                    Exe64           = 'DiskView64.exe'
                    Exe32           = 'DiskView.exe'
                    Icon            = '%SystemRoot%\System32\cleanmgr.exe,0'
                    SeparatorBefore = $true
                    RequiresAdmin   = $true
                },
                @{
                    Id              = 'sys-winobj'
                    ShortAlias      = 'winobj'
                    MenuKey         = '8'
                    RegSubKey       = '08_WinObj'
                    Label           = 'WinObj (Object Manager)'
                    Type            = 'Sysinternals'
                    Exe64           = 'Winobj64.exe'
                    Exe32           = 'Winobj.exe'
                    Icon            = '%SystemRoot%\System32\imageres.dll,-109'
                    SeparatorBefore = $false
                    RequiresAdmin   = $false
                },
                @{
                    Id              = 'sys-dbgview'
                    ShortAlias      = 'dbgview'
                    MenuKey         = '9'
                    RegSubKey       = '09_DebugView'
                    Label           = 'DebugView (Debug Monitor)'
                    Type            = 'Sysinternals'
                    Exe64           = 'Dbgview.exe'
                    Exe32           = 'Dbgview.exe'
                    Icon            = '%SystemRoot%\System32\miguiresource.dll,0'
                    SeparatorBefore = $false
                    RequiresAdmin   = $false
                },
                @{
                    Id              = 'sys-zoomit'
                    ShortAlias      = 'zoomit'
                    MenuKey         = '0'
                    RegSubKey       = '10_ZoomIt'
                    Label           = 'ZoomIt (Screen Zoom & Annotate)'
                    Type            = 'Sysinternals'
                    Exe64           = 'ZoomIt64.exe'
                    Exe32           = 'ZoomIt.exe'
                    Icon            = '%SystemRoot%\System32\display.dll,-1'
                    SeparatorBefore = $false
                    RequiresAdmin   = $false
                }
            )
        }
    )

    foreach ($m in $builtIn) {
        $modules.Add($m)
    }

    # Auto-discover drop-in pluggable modules under scripts\modules\*.ps1
    if ($ModulesDir -and (Test-Path -LiteralPath $ModulesDir)) {
        $pluginFiles = Get-ChildItem -LiteralPath $ModulesDir -Filter '*.ps1' -File -ErrorAction SilentlyContinue |
            Where-Object { -not $_.Name.StartsWith('_') -and -not $_.Name.EndsWith('.disabled.ps1') } |
            Sort-Object Name

        foreach ($file in $pluginFiles) {
            $loaded = & $file.FullName
            if ($loaded -is [hashtable] -and $loaded.ContainsKey('RegSubKey') -and $loaded.ContainsKey('Items')) {
                $modules.Add($loaded)
            }
        }
    }

    return @($modules)
}

function Find-WumAction {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$ActionId
    )

    $needle = $ActionId.Trim().ToLowerInvariant()
    foreach ($mod in (Get-WumCatalog)) {
        foreach ($item in $mod.Items) {
            if ($item.Id.ToLowerInvariant() -eq $needle) {
                return $item
            }
            if ($item.ContainsKey('ShortAlias') -and $item.ShortAlias.ToLowerInvariant() -eq $needle) {
                return $item
            }
        }
    }
    return $null
}
