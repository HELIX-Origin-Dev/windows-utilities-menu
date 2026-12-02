<#
.SYNOPSIS
    Native Windows 11 Network & Connectivity actions (PowerShell 7).
#>
param(
    [Parameter(Mandatory)]
    [ValidateSet('net-info', 'net-ports', 'net-ping-test', 'net-renew-ip', 'net-reset-stack', 'wifi-profiles', 'hosts-open')]
    [string]$Action,

    [switch]$DryRun,
    [switch]$NoPause
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_ui-helpers.ps1')

$isDry = $DryRun -or ($env:WUM_DRY_RUN -eq '1')

switch ($Action) {
    'net-info' {
        Write-ActionBanner -Title 'Network Adapters, IP & DNS Summary'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would display active network adapters, IPv4/IPv6 addresses, default gateways, and DNS servers.' -ForegroundColor Yellow
            exit 0
        }

        Write-SectionHeader 'Active Network Adapters'
        $adapters = @(Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' })
        if ($adapters.Count -gt 0) {
            $adapters | Select-Object Name, InterfaceDescription, Status, LinkSpeed, MacAddress |
                Format-Table -AutoSize | Out-String | Write-Host
        }
        else {
            Write-Host '  No active (Up) network adapters detected.' -ForegroundColor Yellow
        }

        Write-SectionHeader 'IP Configuration & DNS'
        $configs = @(Get-NetIPConfiguration -ErrorAction SilentlyContinue | Where-Object { $null -ne $_.NetAdapter -and $_.NetAdapter.Status -eq 'Up' })
        foreach ($cfg in $configs) {
            $ipv4 = ($cfg.IPv4Address | ForEach-Object { "$($_.IPAddress)/$($_.PrefixLength)" }) -join ', '
            $gw   = ($cfg.IPv4DefaultGateway | ForEach-Object { $_.NextHop }) -join ', '
            $dns  = ($cfg.DNSServer | Where-Object { $_.AddressFamily -eq 2 } | ForEach-Object { $_.ServerAddresses }) -join ', '
            Write-Host ("  Adapter : {0}" -f $cfg.InterfaceAlias) -ForegroundColor White
            Write-Host ("    IPv4    : {0}" -f ($(if ($ipv4) { $ipv4 } else { '(none)' }))) -ForegroundColor DarkGray
            Write-Host ("    Gateway : {0}" -f ($(if ($gw) { $gw } else { '(none)' }))) -ForegroundColor DarkGray
            Write-Host ("    DNS     : {0}" -f ($(if ($dns) { $dns } else { '(none)' }))) -ForegroundColor DarkGray
        }

        Wait-WumFinish -NoPause:$NoPause
    }

    'net-ports' {
        Write-ActionBanner -Title 'Active Listening TCP Ports & Owning Processes'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would list listening TCP ports mapped to owning process IDs and names.' -ForegroundColor Yellow
            exit 0
        }

        $procMap = @{}
        Get-Process -ErrorAction SilentlyContinue | ForEach-Object { $procMap[$_.Id] = $_.ProcessName }

        $listeners = @(
            Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue |
            Sort-Object LocalPort |
            ForEach-Object {
                [pscustomobject]@{
                    LocalAddress = $_.LocalAddress
                    Port         = $_.LocalPort
                    PID          = $_.OwningProcess
                    Process      = if ($procMap.ContainsKey($_.OwningProcess)) { $procMap[$_.OwningProcess] } else { '(system)' }
                }
            }
        )

        if ($listeners.Count -gt 0) {
            $listeners | Format-Table -AutoSize | Out-String | Write-Host
            Write-Host "  Total listening TCP endpoints: $($listeners.Count)" -ForegroundColor DarkGray
        }
        else {
            Write-Host '  No listening TCP ports found.' -ForegroundColor Yellow
        }

        Wait-WumFinish -NoPause:$NoPause
    }

    'net-ping-test' {
        Write-ActionBanner -Title 'Network Connectivity, DNS & Latency Check'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would test default gateway reachability, DNS resolution, and latency to 1.1.1.1 / 8.8.8.8 / microsoft.com.' -ForegroundColor Yellow
            exit 0
        }

        $defRoute = Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue | Sort-Object RouteMetric | Select-Object -First 1
        $gw = if ($null -ne $defRoute) { $defRoute.NextHop } else { $null }
        $targets = [System.Collections.Generic.List[hashtable]]::new()
        if ($gw) { $targets.Add(@{ Label = "Default Gateway ($gw)"; Host = $gw }) }
        $targets.Add(@{ Label = 'Cloudflare DNS (1.1.1.1)'; Host = '1.1.1.1' })
        $targets.Add(@{ Label = 'Google DNS (8.8.8.8)';     Host = '8.8.8.8' })
        $targets.Add(@{ Label = 'DNS Resolve (microsoft.com)'; Host = 'www.microsoft.com' })

        foreach ($t in $targets) {
            try {
                $ping = [System.Net.NetworkInformation.Ping]::new()
                try {
                    $reply = $ping.Send($t.Host, 2000)
                    if ($reply.Status -eq [System.Net.NetworkInformation.IPStatus]::Success) {
                        Write-Host ("  [OK]   {0,-32} {1} ms ({2})" -f $t.Label, $reply.RoundtripTime, $reply.Address) -ForegroundColor Green
                    }
                    else {
                        Write-Host ("  [FAIL] {0,-32} Status: {1}" -f $t.Label, $reply.Status) -ForegroundColor Red
                    }
                }
                finally {
                    $ping.Dispose()
                }
            }
            catch {
                Write-Host ("  [FAIL] {0,-32} {1}" -f $t.Label, $_.Exception.Message) -ForegroundColor Red
            }
        }

        Wait-WumFinish -NoPause:$NoPause
    }

    'net-renew-ip' {
        Write-ActionBanner -Title 'Release & Renew DHCP Lease (Admin)'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would run ipconfig /release, ipconfig /renew, and ipconfig /registerdns.' -ForegroundColor Yellow
            exit 0
        }

        $ipcfg = Join-Path $env:SystemRoot 'System32\ipconfig.exe'
        Write-Host '  Releasing current DHCP leases...' -ForegroundColor DarkGray
        & $ipcfg /release
        Write-Host '  Renewing DHCP leases...' -ForegroundColor DarkGray
        & $ipcfg /renew
        Write-Host '  Registering DNS...' -ForegroundColor DarkGray
        & $ipcfg /registerdns
        Write-Host ''
        Write-Host '  [OK] DHCP lease renewed and DNS registered.' -ForegroundColor Green
        Wait-WumFinish -NoPause:$NoPause
    }

    'net-reset-stack' {
        Write-ActionBanner -Title 'Reset Winsock & TCP/IP Stack (Admin)'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would run netsh winsock reset and netsh int ip reset after confirmation.' -ForegroundColor Yellow
            exit 0
        }

        Write-Host '  This resets the Windows Winsock catalog and TCP/IP stack to defaults.' -ForegroundColor Yellow
        Write-Host '  A system reboot is required afterward to complete the reset.' -ForegroundColor Yellow
        Write-Host ''
        if (-not (Confirm-WumAction -Prompt 'Proceed with Winsock & TCP/IP stack reset?')) {
            Write-Host '  [CANCELLED] No changes were made.' -ForegroundColor DarkGray
            Wait-WumFinish -NoPause:$NoPause
            exit 0
        }

        $netsh = Join-Path $env:SystemRoot 'System32\netsh.exe'
        & $netsh winsock reset
        & $netsh int ip reset
        Write-Host ''
        Write-Host '  [OK] Network stack reset completed. Restart Windows to finalize.' -ForegroundColor Green
        Wait-WumFinish -NoPause:$NoPause
    }

    'wifi-profiles' {
        Write-ActionBanner -Title 'Wi-Fi Interface Signal & Saved Profiles'
        if ($isDry) {
            Write-Host '[DRY-RUN] Would run netsh wlan show interfaces and netsh wlan show profiles (no passwords printed).' -ForegroundColor Yellow
            exit 0
        }

        $netsh = Join-Path $env:SystemRoot 'System32\netsh.exe'
        Write-SectionHeader 'Current Wi-Fi Interfaces'
        & $netsh wlan show interfaces
        Write-SectionHeader 'Saved Wi-Fi Profiles'
        & $netsh wlan show profiles
        Wait-WumFinish -NoPause:$NoPause
    }

    'hosts-open' {
        Write-ActionBanner -Title 'Open Windows Hosts File (Admin)'
        $hostsPath = Join-Path $env:SystemRoot 'System32\drivers\etc\hosts'
        if ($isDry) {
            Write-Host "[DRY-RUN] Would open '$hostsPath' in notepad.exe." -ForegroundColor Yellow
            exit 0
        }

        Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\notepad.exe') -ArgumentList "`"$hostsPath`""
        Write-Host "  [OK] Opened $hostsPath in Notepad." -ForegroundColor Green
    }
}
