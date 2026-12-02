================================================================================
Windows Utilities Menu (PowerShell 7.x)
================================================================================

An extensive, portable Windows 11 system management CLI and interactive TUI
toolkit powered by PowerShell 7.x and Batch. Exposes 67 native Windows 11
tools across 9 categories with '/' live search, headless CLI flag execution,
safe --dry-run testing, optional diagnostic logging, and pluggable modules.


REQUIREMENTS
--------------------------------------------------------------------------------
- Windows 11 (x64 or ARM64)
- PowerShell 7.x (pwsh.exe) in PATH
  * PowerShell 7.x is the primary supported runtime (preferred over legacy
    Windows PowerShell 5.1).
  * Install via winget:  winget install --id Microsoft.PowerShell --source winget
- Administrator privileges
  * NOT required for browsing the menu or running read-only / non-admin tools.
  * Automatically requested via UAC only for elevated repair, network, security,
    storage, and boot utilities.


RELEASE PACKAGE STRUCTURE
--------------------------------------------------------------------------------
{ROOT}\
├── README.txt                          (this release guide)
├── WindowsUtilitiesMenu.bat            (unified TUI menu & CLI entrypoint)
└── scripts\
    ├── _common.bat                     (shared UAC elevation & pwsh.exe lookup)
    ├── catalog.ps1                     (single-source-of-truth catalog + search + plugins)
    ├── logger.ps1                      (optional daily diagnostic logger + 30-day pruning)
    ├── menu.ps1                        (PowerShell 7 CLI dispatcher & compact TUI)
    ├── modules\                        (pluggable drop-in modules; auto-discovered)
    │   ├── 09_winget.ps1               (WinGet Package Maintenance module)
    │   └── _example.disabled.ps1       (template for custom user modules)
    ├── ps\                             (native PowerShell 7 domain handlers)
    │   ├── _ui-helpers.ps1             (shared banners, confirmations, pause helpers)
    │   ├── repair.ps1                  (Windows Update status/reset, online chkdsk)
    │   ├── shell.ps1                   (Audio & Windows Search service restarts)
    │   ├── network.ps1                 (IP/DNS, listening ports, ping, DHCP, Winsock, Wi-Fi, hosts)
    │   ├── storage.ps1                 (Disk/SMART health, Recycle Bin, Storage Sense, TRIM)
    │   ├── diagnostics.ps1             (OS/HW dashboard, top procs, events, startup, drivers)
    │   ├── security.ps1                (Defender, Firewall, TPM/BitLocker, local accounts)
    │   ├── power.ps1                   (Power plans, battery/sleep/energy reports, hibernation)
    │   └── winget.ps1                  (WinGet environment info)
    └── *.bat / restart-gpu-driver.ps1  (DISM, SFC, Shell, DNS, Temp, Spooler, Boot, WinGet)


QUICK START
--------------------------------------------------------------------------------
1. Interactive TUI Menu:
   Run WindowsUtilitiesMenu.bat
   - Arrow keys (or j/k) move, Enter opens/runs, 1-9 jump directly
   - Press '/' to live-search across all 67 tools
   - Press 'D' to toggle Dry-Run preview mode, 'L' to toggle logging, 'Q' to quit

2. Direct CLI / Search / Dry-Run Execution:
     WindowsUtilitiesMenu.bat --list
     WindowsUtilitiesMenu.bat --search disk
     WindowsUtilitiesMenu.bat --run sys-overview
     WindowsUtilitiesMenu.bat --run dism-repair --dry-run
     WindowsUtilitiesMenu.bat --run restart-start-menu --no-pause

3. Custom Drop-In Modules:
   Copy scripts\modules\_example.disabled.ps1 to e.g.
   scripts\modules\10_custom_tools.ps1 to add your own actions automatically.


CLI EXAMPLES
--------------------------------------------------------------------------------
  WindowsUtilitiesMenu.bat
  WindowsUtilitiesMenu.bat --help
  WindowsUtilitiesMenu.bat --list
  WindowsUtilitiesMenu.bat --search defender
  WindowsUtilitiesMenu.bat --run sys-overview
  WindowsUtilitiesMenu.bat --run disk-health
  WindowsUtilitiesMenu.bat --run net-ports
  WindowsUtilitiesMenu.bat --run defender-status
  WindowsUtilitiesMenu.bat --run dism-repair --dry-run
  WindowsUtilitiesMenu.bat --run dism-repair --log
  WindowsUtilitiesMenu.bat --run restart-start-menu --no-pause
  WindowsUtilitiesMenu.bat --run winget-list-upgrades
