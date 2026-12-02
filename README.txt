================================================================================
Windows Utilities Menu (PowerShell 7.x)
================================================================================

A modular, self-contained Windows 11 system maintenance toolkit combining a
PowerShell 7.x interactive menu, headless CLI flag execution, and optional
native Desktop right-click context menu integration with official Windows and
Sysinternals icons.


REQUIREMENTS
--------------------------------------------------------------------------------
- Windows 11 (64-bit / x64)
- PowerShell 7.x (pwsh.exe) in PATH
  * PowerShell 7.x is the primary supported runtime (preferred over legacy
    Windows PowerShell 5.1).
  * Install via winget:  winget install --id Microsoft.PowerShell --source winget
  * Install.bat also offers automatic WinGet installation if pwsh.exe is absent.
- Administrator privileges
  * Required once when installing or uninstalling the Desktop context menu, and
    automatically requested via UAC for elevated system repair/boot tools.


RELEASE PACKAGE STRUCTURE
--------------------------------------------------------------------------------
{ROOT}\
├── README.txt                                    (this release guide)
├── WindowsUtilitiesMenu.bat                      (unified menu & CLI entrypoint)
├── Install.bat                                   (interactive context menu installer)
├── Uninstall.bat                                 (clean context menu & file remover)
├── registry\
│   ├── WindowsUtilities_Install.reg              (core native Desktop context menu)
│   ├── WindowsUtilities_Uninstall.reg            (full HKLM context menu removal)
│   └── optional\
│       ├── Sysinternals_Add.reg                  (optional Sysinternals Suite submenu)
│       ├── Sysinternals_Remove.reg               (removes only Sysinternals submenu)
│       ├── Win11_Classic_ContextMenu_Enable.reg  (restores classic Win11 right-click)
│       ├── Win11_Classic_ContextMenu_Restore_Default.reg
│       ├── Win11_ShiftRightClick_Extended_Enable.reg
│       ├── Win11_ShiftRightClick_Extended_Disable.reg
│       └── WindowsUtilities_Uninstall_User.reg   (removes HKCU per-user menu)
└── scripts\
    ├── _common.bat                               (shared UAC elevation & pwsh.exe lookup)
    ├── catalog.ps1                               (single-source-of-truth catalog + plugin loader)
    ├── logger.ps1                                (optional daily diagnostic logger + 30-day pruning)
    ├── menu.ps1                                  (PowerShell 7 CLI dispatcher & TUI menu)
    ├── configure-menu.ps1                        (HKLM/HKCU, Extended, icon & WinGet configurator)
    ├── modules\                                  (pluggable drop-in modules; auto-discovered)
    │   ├── 07_winget.ps1                         (WinGet Package Maintenance module)
    │   └── _example.disabled.ps1                 (template for custom user/NirSoft packs)
    ├── dism-repair.bat                           (DISM CheckHealth / ScanHealth / RestoreHealth)
    ├── sfc-scan.bat                              (System File Checker: sfc /scannow)
    ├── full-system-repair.bat                    (combined DISM RestoreHealth + SFC)
    ├── dism-cleanup.bat                          (DISM WinSxS Analyze & StartComponentCleanup)
    ├── restart-explorer.bat                      (restart File Explorer)
    ├── restart-start-menu.bat                    (restart Start Menu, Shell Experience & Search)
    ├── restart-shell-all.bat                     (restart Explorer + Start Menu + Search)
    ├── refresh-icon-cache.bat                    (rebuild Windows 11 icon & thumbnail cache)
    ├── kill-frozen-tasks.bat                     (terminate not-responding tasks + Admin retry)
    ├── flush-dns.bat                             (flush Windows DNS resolver cache)
    ├── clear-temp.bat                            (safely clear user & system temp folders)
    ├── reset-print-spooler.bat                   (stop Spooler, clear stuck jobs, restart)
    ├── clear-clipboard.bat                       (clear current Windows clipboard)
    ├── open-terminal-admin.bat                   (elevated Windows Terminal, prefers pwsh.exe)
    ├── restart-gpu-driver.bat                    (GPU reset wrapper)
    ├── restart-gpu-driver.ps1                    (Win32 SendInput Win+Ctrl+Shift+B reset)
    ├── reboot-uefi.bat                           (confirmed reboot into UEFI / BIOS firmware)
    ├── toggle-safe-mode.bat                      (inspect & toggle BCD Safe Mode boot)
    ├── winget-list-upgrades.bat                  (check available WinGet package upgrades)
    ├── winget-upgrade-all.bat                    (confirmed upgrade all WinGet packages)
    ├── winget-source-update.bat                  (refresh WinGet source indexes)
    ├── winget-export.bat                         (export installed WinGet packages to Desktop)
    └── launch-sysinternals.bat                   (smart Sysinternals locator + WinGet install)


QUICK START
--------------------------------------------------------------------------------
1. Interactive Menu (No installation required):
   Run WindowsUtilitiesMenu.bat to browse all 6 utility modules interactively.

2. Optional Native Windows 11 Desktop Context Menu:
   Run Install.bat (auto-elevates via UAC) to:
   - Deploy scripts to %ProgramData%\WindowsUtilitiesMenu\
   - Resolve the official Windows Terminal icon automatically
   - Optionally add the 10-tool Sysinternals Suite submenu (automatically
     installs Microsoft.Sysinternals.Suite via WinGet if not already present)
   - Optionally enable the classic Windows 11 right-click menu so
     "System Utilities" appears immediately instead of under "Show more options"

3. Uninstall Anytime:
   Run Uninstall.bat (or WindowsUtilitiesMenu.bat --uninstall-menu) to remove
   all Desktop context menu keys and delete %ProgramData%\WindowsUtilitiesMenu\.


UTILITY MODULES INCLUDED
--------------------------------------------------------------------------------
1. System Repair (Admin)
   dism-repair, sfc-scan, full-repair, dism-cleanup

2. Shell & UI Fixes
   restart-explorer, restart-start-menu, restart-shell-all,
   refresh-icon-cache, kill-frozen-tasks

3. Network & Cleanup
   flush-dns, clear-temp, reset-print-spooler, clear-clipboard

4. Quick Admin Tools
   terminal-admin, task-manager, resource-monitor, services,
   event-viewer, device-manager, registry-editor

5. Power & Boot
   restart-gpu-driver, reboot-uefi, toggle-safe-mode

6. Optional External Suite: Sysinternals Suite (Dedicated Submenu)
   procexp (Process Explorer), autoruns (Autoruns), procmon (Process Monitor),
   tcpview (TCPView), rammap (RAMMap), vmmap (VMMap), diskview (DiskView),
   winobj (WinObj), dbgview (DebugView), zoomit (ZoomIt)

7. WinGet Maintenance (Pluggable Module: scripts\modules\07_winget.ps1)
   winget-list-upgrades, winget-upgrade-all, winget-source-update, winget-export


DEPLOYED CONTEXT MENU LAYOUT
--------------------------------------------------------------------------------
All-Users Scope (--scope machine, default, requires Admin):
  - Files    : %ProgramData%\WindowsUtilitiesMenu\
  - Registry : HKLM\SOFTWARE\Classes\DesktopBackground\Shell\WindowsUtilities

Per-User Scope (--scope user, NO Admin required):
  - Files    : %LocalAppData%\WindowsUtilitiesMenu\
  - Registry : HKCU\Software\Classes\DesktopBackground\Shell\WindowsUtilities

Shift+Right-Click Only (--extended-only):
  - Sets "Extended"="" so System Utilities stays hidden on normal right-click.


CLI EXAMPLES
--------------------------------------------------------------------------------
  WindowsUtilitiesMenu.bat
  WindowsUtilitiesMenu.bat --help
  WindowsUtilitiesMenu.bat --list
  WindowsUtilitiesMenu.bat --run dism-repair --dry-run
  WindowsUtilitiesMenu.bat --run dism-repair --log
  WindowsUtilitiesMenu.bat --run sfc-scan --no-pause
  WindowsUtilitiesMenu.bat --run restart-explorer --no-pause
  WindowsUtilitiesMenu.bat --run restart-start-menu --no-pause
  WindowsUtilitiesMenu.bat --run refresh-icon-cache
  WindowsUtilitiesMenu.bat --run kill-frozen-tasks
  WindowsUtilitiesMenu.bat --run winget-list-upgrades
  WindowsUtilitiesMenu.bat --sysinternals procexp
  WindowsUtilitiesMenu.bat --install-menu --scope user --extended-only --dry-run
  WindowsUtilitiesMenu.bat --install-menu --with-sysinternals --classic-menu
  WindowsUtilitiesMenu.bat --uninstall-menu --restore-win11-menu
