# Changelog

All notable changes to **Windows Utilities Menu** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [Unreleased]

## [0.1.0] - 2026-12-02

### Added
- **Sleek, Compact PowerShell 7.x TUI & Headless CLI Architecture:** Single-source-of-truth modular catalog (`scripts\catalog.ps1`) powering a flicker-free keyboard-driven TUI (`↑/↓` navigation, `1`–`9` hotkeys, `/` live search across all tools, live `D` Dry-Run and `L` Log toggles, aligned `ADMIN` & CLI-ID columns) and headless CLI flags (`--run`, `--search`, `--list`, `--dry-run`, `--no-pause`, `--log`, `--help`).
- **Extensive Native Windows 11 System Management Suite (9 Categories · 67 Native Tools):**
  - *System Repair (7)*: DISM RestoreHealth, SFC `/scannow`, combined DISM + SFC full repair, DISM WinSxS cleanup, Windows Update & Pending Reboot status (`wu-status`), confirmed Windows Update component reset (`wu-reset`), and online NTFS disk scan (`chkdsk-scan`).
  - *Shell, UI & Audio (7)*: Restart File Explorer, Restart Start Menu & Search, Restart All Shell, Icon & Thumbnail Cache rebuild, Kill Not Responding Tasks, Restart Windows Audio services (`restart-audio`), and Restart Windows Search Indexer (`restart-search`).
  - *Network & NetOps (8)*: Flush DNS (Admin), Network Adapters/IP/DNS summary (`net-info`), Active Listening Ports & PIDs (`net-ports`), Connectivity & Latency check (`net-ping-test`), DHCP lease renew (`net-renew-ip`), confirmed Winsock & TCP/IP stack reset (`net-reset-stack`), Wi-Fi signal & saved profiles (`wifi-profiles`), and elevated Hosts file editor (`hosts-open`).
  - *Storage & Cleanup (8)*: Disk Space, Volumes & SMART Health (`disk-health`), Clear Temp, Clear Clipboard, confirmed Empty Recycle Bin (`empty-recycle-bin`), Disk Cleanup (`cleanmgr`), Windows 11 Storage Settings (`storage-sense`), Optimize/TRIM Fixed Drives (`trim-drives`), and Print Spooler reset.
  - *System Diagnostics (8)*: Hardware, OS & Uptime Dashboard (`sys-overview`), Top Processes by CPU & Memory (`top-processes`), Recent Critical & Error Event Logs (`event-errors`), Startup Programs Audit (`startup-apps`), Problem Devices & Driver Audit (`driver-audit`), Reliability Monitor, DirectX Diagnostic (`dxdiag`), and System Information (`msinfo32`).
  - *Security & Defender (7)*: Microsoft Defender Status (`defender-status`), Update Defender Signatures (`defender-update`), Defender Quick Scan (`defender-quick-scan`), Firewall Profiles & Rules (`firewall-status`), TPM / Secure Boot / BitLocker Status (`tpm-bitlocker`), Local Users & Administrators Audit (`local-accounts`), and Windows Security Center launcher (`security-center`).
  - *Quick Admin Tools (9)*: Elevated Windows Terminal (preferring `pwsh.exe`), Task Manager, Resource Monitor, Services, Event Viewer, Device Manager, Disk Management, Task Scheduler, and Registry Editor.
  - *Power & Boot (8)*: GPU Driver Reset (`Win+Ctrl+Shift+B`), Power Plans Viewer & Switcher (`power-plans`), Battery Health Report (`battery-report`), Modern Standby Sleep Study (`sleep-study`), 60s Energy Diagnostics (`energy-report`), Hibernation Inspector & Toggle (`hibernation-toggle`), BCD Safe Mode Toggle, and confirmed UEFI/BIOS Reboot.
  - *WinGet Maintenance (5, Pluggable `scripts\modules\09_winget.ps1`)*: Check upgrades, confirmed Upgrade All, Refresh Sources, Export package list to Desktop, and WinGet environment info (`winget-info`).
- **Safe `--dry-run` Mode & Optional Diagnostic Logging:** Full `--dry-run` (`WUM_DRY_RUN=1`) coverage across all 67 catalog actions, plus `--log [path]` daily rotating logs (`scripts\logger.ps1`) with 30-day pruning.
- **Release Packaging, Pester 5 CI & Documentation:** Plain-text `README.txt` for lean runtime ZIP releases, Pester 5 test suite (`tests\WindowsUtilitiesMenu.Tests.ps1`), GitHub Actions CI/release/Pages workflows, governance files, and mdBook documentation site under `docs\`.

### Security
- Least-privilege execution by default; UAC elevation is requested only for actions that require Administrator privileges.
- Explicit interactive confirmations protect disruptive actions (`reboot-uefi`, `toggle-safe-mode`, `wu-reset`, `net-reset-stack`, `empty-recycle-bin`, `winget-upgrade-all`).

[Unreleased]: https://github.com/HELIX-Origin-Dev/windows-utilities-menu/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/HELIX-Origin-Dev/windows-utilities-menu/commits/v0.1.0
