<#
.SYNOPSIS
    Single source of truth for all Windows Utilities Menu categories and actions.
.DESCRIPTION
    Defines every native Windows 11 management module, CLI action ID, interactive
    menu hotkey, and elevation flag. Automatically discovers drop-in pluggable
    modules under scripts\modules\*.ps1 (ignoring _*.ps1 and *.disabled.ps1).
#>

function Get-WumCatalog {
    [CmdletBinding()]
    param(
        [string]$ModulesDir = (Join-Path $PSScriptRoot 'modules')
    )

    $modules = [System.Collections.Generic.List[hashtable]]::new()
    $builtIn = @(
        @{
            MenuKey     = '1'
            ModuleId    = 'repair'
            Name        = 'System Repair'
            Description = 'DISM, SFC, WinUpdate reset, online chkdsk'
            Optional    = $false
            Items       = @(
                @{ Id = 'dism-repair';  MenuKey = '1'; Label = 'DISM Restore Image Health (Admin)';        Type = 'Batch';      Script = 'dism-repair.bat';        RequiresAdmin = $true  },
                @{ Id = 'sfc-scan';     MenuKey = '2'; Label = 'SFC Scan System Files (Admin)';            Type = 'Batch';      Script = 'sfc-scan.bat';           RequiresAdmin = $true  },
                @{ Id = 'full-repair';  MenuKey = '3'; Label = 'Full Repair: DISM + SFC (Admin)';          Type = 'Batch';      Script = 'full-system-repair.bat'; RequiresAdmin = $true  },
                @{ Id = 'dism-cleanup'; MenuKey = '4'; Label = 'DISM Component Store Cleanup (Admin)';     Type = 'Batch';      Script = 'dism-cleanup.bat';       RequiresAdmin = $true  },
                @{ Id = 'wu-status';    MenuKey = '5'; Label = 'Windows Update & Pending Reboot Status';   Type = 'PowerShell'; Script = 'ps\repair.ps1'; Action = 'wu-status';   RequiresAdmin = $false },
                @{ Id = 'wu-reset';     MenuKey = '6'; Label = 'Reset Windows Update Components (Admin)';  Type = 'PowerShell'; Script = 'ps\repair.ps1'; Action = 'wu-reset';    RequiresAdmin = $true  },
                @{ Id = 'chkdsk-scan';  MenuKey = '7'; Label = 'Online NTFS Disk Check (chkdsk /scan)';    Type = 'PowerShell'; Script = 'ps\repair.ps1'; Action = 'chkdsk-scan'; RequiresAdmin = $true  }
            )
        },
        @{
            MenuKey     = '2'
            ModuleId    = 'shell-ui'
            Name        = 'Shell, UI & Audio'
            Description = 'Explorer, Start, icons, audio, search'
            Optional    = $false
            Items       = @(
                @{ Id = 'restart-explorer';   MenuKey = '1'; Label = 'Restart File Explorer';               Type = 'Batch';      Script = 'restart-explorer.bat';   RequiresAdmin = $false },
                @{ Id = 'restart-start-menu'; MenuKey = '2'; Label = 'Restart Start Menu & Search';         Type = 'Batch';      Script = 'restart-start-menu.bat'; RequiresAdmin = $false },
                @{ Id = 'restart-shell-all';  MenuKey = '3'; Label = 'Restart Explorer & Start Menu (All)'; Type = 'Batch';      Script = 'restart-shell-all.bat';  RequiresAdmin = $false },
                @{ Id = 'refresh-icon-cache'; MenuKey = '4'; Label = 'Refresh Icon & Thumbnail Cache';      Type = 'Batch';      Script = 'refresh-icon-cache.bat'; RequiresAdmin = $false },
                @{ Id = 'kill-frozen-tasks';  MenuKey = '5'; Label = 'Kill Not Responding Tasks';           Type = 'Batch';      Script = 'kill-frozen-tasks.bat';  RequiresAdmin = $false },
                @{ Id = 'restart-audio';      MenuKey = '6'; Label = 'Restart Windows Audio Services';      Type = 'PowerShell'; Script = 'ps\shell.ps1'; Action = 'restart-audio';  RequiresAdmin = $true  },
                @{ Id = 'restart-search';     MenuKey = '7'; Label = 'Restart Windows Search Indexer';      Type = 'PowerShell'; Script = 'ps\shell.ps1'; Action = 'restart-search'; RequiresAdmin = $true  }
            )
        },
        @{
            MenuKey     = '3'
            ModuleId    = 'network'
            Name        = 'Network & NetOps'
            Description = 'DNS, IP, ports, latency, DHCP, Wi-Fi'
            Optional    = $false
            Items       = @(
                @{ Id = 'flush-dns';       MenuKey = '1'; Label = 'Flush DNS Cache (Admin)';              Type = 'Batch';      Script = 'flush-dns.bat'; RequiresAdmin = $true  },
                @{ Id = 'net-info';        MenuKey = '2'; Label = 'Network Adapters, IP & DNS Summary';   Type = 'PowerShell'; Script = 'ps\network.ps1'; Action = 'net-info';        RequiresAdmin = $false },
                @{ Id = 'net-ports';       MenuKey = '3'; Label = 'Active Listening Ports & Processes';   Type = 'PowerShell'; Script = 'ps\network.ps1'; Action = 'net-ports';       RequiresAdmin = $false },
                @{ Id = 'net-ping-test';   MenuKey = '4'; Label = 'Connectivity, DNS & Latency Check';    Type = 'PowerShell'; Script = 'ps\network.ps1'; Action = 'net-ping-test';   RequiresAdmin = $false },
                @{ Id = 'net-renew-ip';    MenuKey = '5'; Label = 'Release & Renew DHCP Lease (Admin)';   Type = 'PowerShell'; Script = 'ps\network.ps1'; Action = 'net-renew-ip';    RequiresAdmin = $true  },
                @{ Id = 'net-reset-stack'; MenuKey = '6'; Label = 'Reset Winsock & TCP/IP Stack (Admin)'; Type = 'PowerShell'; Script = 'ps\network.ps1'; Action = 'net-reset-stack'; RequiresAdmin = $true  },
                @{ Id = 'wifi-profiles';   MenuKey = '7'; Label = 'Wi-Fi Signal & Saved Profiles';        Type = 'PowerShell'; Script = 'ps\network.ps1'; Action = 'wifi-profiles';   RequiresAdmin = $false },
                @{ Id = 'hosts-open';      MenuKey = '8'; Label = 'Edit Windows Hosts File (Admin)';      Type = 'PowerShell'; Script = 'ps\network.ps1'; Action = 'hosts-open';      RequiresAdmin = $true  }
            )
        },
        @{
            MenuKey     = '4'
            ModuleId    = 'storage'
            Name        = 'Storage & Cleanup'
            Description = 'SMART health, temp, TRIM, spooler, bin'
            Optional    = $false
            Items       = @(
                @{ Id = 'disk-health';         MenuKey = '1'; Label = 'Disk Space, Volumes & SMART Health'; Type = 'PowerShell'; Script = 'ps\storage.ps1'; Action = 'disk-health';       RequiresAdmin = $false },
                @{ Id = 'clear-temp';          MenuKey = '2'; Label = 'Clear Temporary Files';              Type = 'Batch';      Script = 'clear-temp.bat';                                RequiresAdmin = $false },
                @{ Id = 'clear-clipboard';     MenuKey = '3'; Label = 'Clear Clipboard';                    Type = 'Batch';      Script = 'clear-clipboard.bat';                           RequiresAdmin = $false },
                @{ Id = 'empty-recycle-bin';   MenuKey = '4'; Label = 'Empty Recycle Bin (Confirmed)';      Type = 'PowerShell'; Script = 'ps\storage.ps1'; Action = 'empty-recycle-bin'; RequiresAdmin = $false },
                @{ Id = 'disk-cleanup';        MenuKey = '5'; Label = 'Disk Cleanup (cleanmgr)';            Type = 'NativeExe';  Exe = 'cleanmgr.exe'; Args = @();                            RequiresAdmin = $false },
                @{ Id = 'storage-sense';       MenuKey = '6'; Label = 'Windows 11 Storage Settings';        Type = 'PowerShell'; Script = 'ps\storage.ps1'; Action = 'storage-sense';     RequiresAdmin = $false },
                @{ Id = 'trim-drives';         MenuKey = '7'; Label = 'Optimize / TRIM Fixed Drives';       Type = 'PowerShell'; Script = 'ps\storage.ps1'; Action = 'trim-drives';       RequiresAdmin = $true  },
                @{ Id = 'reset-print-spooler'; MenuKey = '8'; Label = 'Reset Print Spooler (Admin)';        Type = 'Batch';      Script = 'reset-print-spooler.bat';                       RequiresAdmin = $true  }
            )
        },
        @{
            MenuKey     = '5'
            ModuleId    = 'diagnostics'
            Name        = 'System Diagnostics'
            Description = 'OS/HW specs, top procs, events, startup'
            Optional    = $false
            Items       = @(
                @{ Id = 'sys-overview';        MenuKey = '1'; Label = 'Hardware, OS & Uptime Dashboard';   Type = 'PowerShell'; Script = 'ps\diagnostics.ps1'; Action = 'sys-overview';  RequiresAdmin = $false },
                @{ Id = 'top-processes';       MenuKey = '2'; Label = 'Top Processes by CPU & Memory';     Type = 'PowerShell'; Script = 'ps\diagnostics.ps1'; Action = 'top-processes'; RequiresAdmin = $false },
                @{ Id = 'event-errors';        MenuKey = '3'; Label = 'Recent Critical & Error Events';    Type = 'PowerShell'; Script = 'ps\diagnostics.ps1'; Action = 'event-errors';  RequiresAdmin = $false },
                @{ Id = 'startup-apps';        MenuKey = '4'; Label = 'Inspect Startup Programs';          Type = 'PowerShell'; Script = 'ps\diagnostics.ps1'; Action = 'startup-apps';  RequiresAdmin = $false },
                @{ Id = 'driver-audit';        MenuKey = '5'; Label = 'Problem Devices & Driver Audit';    Type = 'PowerShell'; Script = 'ps\diagnostics.ps1'; Action = 'driver-audit';  RequiresAdmin = $false },
                @{ Id = 'reliability-monitor'; MenuKey = '6'; Label = 'Reliability Monitor (perfmon)';     Type = 'NativeExe';  Exe = 'perfmon.exe'; Args = @('/rel');                    RequiresAdmin = $false },
                @{ Id = 'directx-diag';        MenuKey = '7'; Label = 'DirectX Diagnostic (dxdiag)';       Type = 'NativeExe';  Exe = 'dxdiag.exe';  Args = @();                          RequiresAdmin = $false },
                @{ Id = 'sys-info-gui';        MenuKey = '8'; Label = 'System Information (msinfo32)';     Type = 'NativeExe';  Exe = 'msinfo32.exe'; Args = @();                         RequiresAdmin = $false }
            )
        },
        @{
            MenuKey     = '6'
            ModuleId    = 'security'
            Name        = 'Security & Defender'
            Description = 'Defender, Firewall, TPM/BitLocker, users'
            Optional    = $false
            Items       = @(
                @{ Id = 'defender-status';     MenuKey = '1'; Label = 'Microsoft Defender Status';           Type = 'PowerShell'; Script = 'ps\security.ps1'; Action = 'defender-status';     RequiresAdmin = $false },
                @{ Id = 'defender-update';     MenuKey = '2'; Label = 'Update Defender Signatures (Admin)';  Type = 'PowerShell'; Script = 'ps\security.ps1'; Action = 'defender-update';     RequiresAdmin = $true  },
                @{ Id = 'defender-quick-scan'; MenuKey = '3'; Label = 'Run Defender Quick Scan (Admin)';     Type = 'PowerShell'; Script = 'ps\security.ps1'; Action = 'defender-quick-scan'; RequiresAdmin = $true  },
                @{ Id = 'firewall-status';     MenuKey = '4'; Label = 'Windows Firewall Profiles & Rules';   Type = 'PowerShell'; Script = 'ps\security.ps1'; Action = 'firewall-status';     RequiresAdmin = $false },
                @{ Id = 'tpm-bitlocker';       MenuKey = '5'; Label = 'TPM, Secure Boot & BitLocker (Admin)'; Type = 'PowerShell'; Script = 'ps\security.ps1'; Action = 'tpm-bitlocker';       RequiresAdmin = $true  },
                @{ Id = 'local-accounts';      MenuKey = '6'; Label = 'Local Users & Administrators Audit';  Type = 'PowerShell'; Script = 'ps\security.ps1'; Action = 'local-accounts';      RequiresAdmin = $false },
                @{ Id = 'security-center';     MenuKey = '7'; Label = 'Open Windows Security App';           Type = 'PowerShell'; Script = 'ps\security.ps1'; Action = 'security-center';     RequiresAdmin = $false }
            )
        },
        @{
            MenuKey     = '7'
            ModuleId    = 'admin-tools'
            Name        = 'Quick Admin Tools'
            Description = 'Terminal, TaskMgr, ResMon, MMC, Regedit'
            Optional    = $false
            Items       = @(
                @{ Id = 'terminal-admin';   MenuKey = '1'; Label = 'Windows Terminal (Admin)'; Type = 'Batch';     Script = 'open-terminal-admin.bat'; RequiresAdmin = $true  },
                @{ Id = 'task-manager';     MenuKey = '2'; Label = 'Task Manager';             Type = 'NativeExe'; Exe = 'taskmgr.exe'; Args = @();                 RequiresAdmin = $false },
                @{ Id = 'resource-monitor'; MenuKey = '3'; Label = 'Resource Monitor';         Type = 'NativeExe'; Exe = 'resmon.exe';  Args = @();                 RequiresAdmin = $false },
                @{ Id = 'services';         MenuKey = '4'; Label = 'Services';                 Type = 'NativeExe'; Exe = 'mmc.exe';     Args = @('services.msc');   RequiresAdmin = $false },
                @{ Id = 'event-viewer';     MenuKey = '5'; Label = 'Event Viewer';             Type = 'NativeExe'; Exe = 'mmc.exe';     Args = @('eventvwr.msc');   RequiresAdmin = $false },
                @{ Id = 'device-manager';   MenuKey = '6'; Label = 'Device Manager';           Type = 'NativeExe'; Exe = 'mmc.exe';     Args = @('devmgmt.msc');    RequiresAdmin = $false },
                @{ Id = 'disk-mgmt';        MenuKey = '7'; Label = 'Disk Management';          Type = 'NativeExe'; Exe = 'mmc.exe';     Args = @('diskmgmt.msc');   RequiresAdmin = $false },
                @{ Id = 'task-scheduler';   MenuKey = '8'; Label = 'Task Scheduler';           Type = 'NativeExe'; Exe = 'mmc.exe';     Args = @('taskschd.msc');   RequiresAdmin = $false },
                @{ Id = 'registry-editor';  MenuKey = '9'; Label = 'Registry Editor (Admin)';  Type = 'NativeExe'; Exe = 'regedit.exe'; Args = @();                 RequiresAdmin = $true  }
            )
        },
        @{
            MenuKey     = '8'
            ModuleId    = 'power-boot'
            Name        = 'Power & Boot'
            Description = 'GPU reset, plans, battery, sleep, UEFI'
            Optional    = $false
            Items       = @(
                @{ Id = 'restart-gpu-driver'; MenuKey = '1'; Label = 'Restart Graphics Driver (Win+Ctrl+Shift+B)'; Type = 'Batch';      Script = 'restart-gpu-driver.bat';                       RequiresAdmin = $false },
                @{ Id = 'power-plans';        MenuKey = '2'; Label = 'View & Switch Power Plans';                  Type = 'PowerShell'; Script = 'ps\power.ps1'; Action = 'power-plans';        RequiresAdmin = $false },
                @{ Id = 'battery-report';     MenuKey = '3'; Label = 'Generate Battery Health Report';             Type = 'PowerShell'; Script = 'ps\power.ps1'; Action = 'battery-report';     RequiresAdmin = $false },
                @{ Id = 'sleep-study';        MenuKey = '4'; Label = 'Generate Sleep Study Report (Admin)';        Type = 'PowerShell'; Script = 'ps\power.ps1'; Action = 'sleep-study';        RequiresAdmin = $true  },
                @{ Id = 'energy-report';      MenuKey = '5'; Label = 'Run 60s Energy Diagnostics (Admin)';         Type = 'PowerShell'; Script = 'ps\power.ps1'; Action = 'energy-report';      RequiresAdmin = $true  },
                @{ Id = 'hibernation-toggle'; MenuKey = '6'; Label = 'Inspect & Toggle Hibernation (Admin)';       Type = 'PowerShell'; Script = 'ps\power.ps1'; Action = 'hibernation-toggle'; RequiresAdmin = $true  },
                @{ Id = 'toggle-safe-mode';   MenuKey = '7'; Label = 'Toggle Safe Mode Boot (Admin)';              Type = 'Batch';      Script = 'toggle-safe-mode.bat';                         RequiresAdmin = $true  },
                @{ Id = 'reboot-uefi';        MenuKey = '8'; Label = 'Reboot to UEFI / BIOS (Admin)';              Type = 'Batch';      Script = 'reboot-uefi.bat';                              RequiresAdmin = $true  }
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
            if ($loaded -is [hashtable] -and $loaded.ContainsKey('ModuleId') -and $loaded.ContainsKey('Items')) {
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

function Search-WumCatalog {
    [CmdletBinding()]
    param(
        [string]$Query = ''
    )

    $q = $Query.Trim().ToLowerInvariant()
    $results = [System.Collections.Generic.List[hashtable]]::new()
    foreach ($mod in (Get-WumCatalog)) {
        foreach ($item in $mod.Items) {
            if ([string]::IsNullOrWhiteSpace($q) -or
                $item.Id.ToLowerInvariant().Contains($q) -or
                $item.Label.ToLowerInvariant().Contains($q) -or
                $mod.Name.ToLowerInvariant().Contains($q) -or
                $mod.ModuleId.ToLowerInvariant().Contains($q)) {
                $results.Add(@{
                    ModuleName = $mod.Name
                    ModuleId   = $mod.ModuleId
                    Item       = $item
                })
            }
        }
    }
    return @($results)
}
