# Changelog

All notable changes to **Windows Utilities Menu** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [Unreleased]

### Added
- **Unified PowerShell 7.x & Batch Architecture:** Single-source-of-truth modular catalog (`scripts\catalog.ps1`) powering both the interactive terminal menu (`WindowsUtilitiesMenu.bat` / `scripts\menu.ps1`) and headless CLI flag execution (`--run`, `--sysinternals`, `--list`, `--install-menu`, `--uninstall-menu`, `--help`, `--no-pause`).
- **5 Native Windows 11 Utility Modules (23 Native Actions):**
  - *System Repair*: DISM RestoreHealth (`CheckHealth`/`ScanHealth`/`RestoreHealth`), SFC `/scannow`, combined DISM + SFC full repair, and DISM WinSxS component store cleanup.
  - *Shell & UI Fixes*: Separate **Restart File Explorer**, **Restart Start Menu & Search**, and **Restart Explorer & Start Menu (All)** actions, Windows 11 Icon & Thumbnail Cache rebuild (`ie4uinit.exe` + Explorer cache cleanup), and **Kill Not Responding Tasks** with optional elevated retry.
  - *Network & Cleanup*: Flush DNS resolver cache, safe temporary file cleanup, Print Spooler reset, and clipboard clear.
  - *Quick Admin Tools*: Elevated Windows Terminal (preferring PowerShell 7 `pwsh.exe`), Task Manager, Resource Monitor, Services, Event Viewer, Device Manager, and Registry Editor.
  - *Power & Boot*: Graphics driver reset (`Win+Ctrl+Shift+B` via PowerShell 7 Win32 `SendInput`), confirmed Reboot to UEFI/BIOS, and interactive BCD Safe Mode toggle (Minimal / Networking / Normal).
- **Optional Sysinternals Suite Submenu (10 Curated Utilities):** Dedicated submenu exposing Process Explorer, Autoruns, Process Monitor, TCPView, RAMMap, VMMap, DiskView, WinObj, DebugView, and ZoomIt with official embedded `.exe` icons and automatic WinGet installation (`Microsoft.Sysinternals.Suite`, with Microsoft Store fallback `9P7KNL5RWT25`) when toggled on without an existing install.
- **Pluggable External Tool Packs & WinGet Maintenance Module:** Automatic module discovery under `scripts\modules\*.ps1` (ignoring `_*.ps1` / `*.disabled.ps1`), shipping `07_winget.ps1` (`winget-list-upgrades`, `winget-upgrade-all`, `winget-source-update`, `winget-export`) and an example drop-in template (`_example.disabled.ps1`).
- **Per-User (`HKCU`) & Shift+Right-Click (`Extended`) Context Menu Modes:** Support non-admin per-user installation (`--scope user` -> `HKCU` + `%LocalAppData%\WindowsUtilitiesMenu\`) alongside machine-wide `HKLM`, plus `--extended-only` (`"Extended"=""`) and standalone `.reg` toggles.
- **Safe `--dry-run` Mode & End-to-End Dry-Run Testing:** Full `--dry-run` (`WUM_DRY_RUN=1`) support across all 37 catalog actions, `--install-menu`, `--uninstall-menu`, and interactive menu mode so testing exercises the complete execution pipeline without modifying the host system.
- **Optional Diagnostic Logging:** `--log [path]` via `scripts\logger.ps1` with daily logs (`logs\windows-utilities-menu-YYYY-MM-DD.log`) and automatic 30-day log pruning.
- **Native Windows 11 Desktop Context Menu Integration & Modern Menu Blueprint:** Cascading `DesktopBackground\Shell\WindowsUtilities` registry structure dispatching scripted utilities directly via CLI flags, official icon resolution (including Store `WindowsTerminal.exe`), optional Windows 11 classic right-click menu toggle (`registry\optional\Win11_Classic_ContextMenu_*.reg`), and an experimental Sparse MSIX + `IExplorerCommand` blueprint under `extras\win11-modern-menu\`.
- **Release Packaging, Pester 5 CI & Documentation:** Plain-text `README.txt` for clean runtime ZIP releases, Pester 5 test suite (`tests\WindowsUtilitiesMenu.Tests.ps1`), GitHub Actions CI & release packaging workflows, governance files, and mdBook documentation site under `docs\`.
