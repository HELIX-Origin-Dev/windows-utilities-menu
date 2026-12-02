# Windows Utilities Menu (Windows 11)

A modular **Batch + PowerShell 7** Windows management toolkit with three seamless modes backed by a single catalog (`scripts/catalog.ps1`):

1. **Interactive Menu Mode** — Run `WindowsUtilitiesMenu.bat` to browse categorized modules and launch utilities interactively.
2. **Direct CLI Mode (Headless / Flag-Driven)** — Pass CLI flags (`--run <action-id>`, `--sysinternals <tool-id>`, `--list`, `--install-menu`, `--uninstall-menu`) to execute actions directly without displaying the interactive menu.
3. **Optional Native Windows 11 Desktop Context Menu** — Cascading right-click **System Utilities** menu using official Windows and Sysinternals icons that dispatches scripted actions directly via CLI flags.

See [plan.txt](plan.txt) for the full architecture and design specification.

## CLI Usage

```bat
WindowsUtilitiesMenu.bat                                   :: Open interactive PowerShell 7 menu
WindowsUtilitiesMenu.bat --list                            :: List all modules and CLI action IDs
WindowsUtilitiesMenu.bat --run <action-id> [--no-pause]    :: Run an action directly (no menu)
WindowsUtilitiesMenu.bat --sysinternals <tool-id>          :: Launch a Sysinternals tool directly
WindowsUtilitiesMenu.bat --install-menu [options]          :: Install Desktop context menu
WindowsUtilitiesMenu.bat --uninstall-menu [options]        :: Uninstall Desktop context menu
WindowsUtilitiesMenu.bat --help                            :: Show CLI help and examples
```

Examples:

```bat
WindowsUtilitiesMenu.bat --run dism-repair
WindowsUtilitiesMenu.bat --run restart-start-menu --no-pause
WindowsUtilitiesMenu.bat --run refresh-icon-cache
WindowsUtilitiesMenu.bat --sysinternals procexp
WindowsUtilitiesMenu.bat --install-menu --with-sysinternals --classic-menu
```

## Module Catalog

### 1. System Repair
- `dism-repair` — **DISM Restore Image Health (Admin)**: runs `CheckHealth`, `ScanHealth`, and `RestoreHealth`.
- `sfc-scan` — **SFC Scan System Files (Admin)**: runs `sfc /scannow`.
- `full-repair` — **Full Repair: DISM + SFC (Admin)**: runs `DISM /RestoreHealth` followed by `sfc /scannow`.
- `dism-cleanup` — **DISM Component Store Cleanup (Admin)**: analyzes WinSxS and runs `/StartComponentCleanup`.

### 2. Shell & UI Fixes
- `restart-explorer` — **Restart File Explorer**: restarts `explorer.exe`.
- `restart-start-menu` — **Restart Start Menu & Search**: resets `StartMenuExperienceHost.exe`, `ShellExperienceHost.exe`, and `SearchHost.exe` without closing open Explorer windows.
- `restart-shell-all` — **Restart Explorer & Start Menu (All)**: restarts File Explorer, Start Menu, Shell Experience, and Search together.
- `refresh-icon-cache` — **Refresh Icon & Thumbnail Cache**: stops Explorer, clears `IconCache.db`, `iconcache_*.db`, and `thumbcache_*.db`, signals `ie4uinit.exe -show`, and restarts Explorer.
- `kill-frozen-tasks` — **Kill Not Responding Tasks**: runs `taskkill /f /fi "STATUS eq NOT RESPONDING"`, with an optional elevated retry for frozen Admin apps.

### 3. Network & Cleanup
- `flush-dns` — **Flush DNS Cache**: runs `ipconfig /flushdns`.
- `clear-temp` — **Clear Temporary Files**: safely cleans `%TEMP%` (and optionally `%SystemRoot%\Temp` when elevated), skipping locked files.
- `reset-print-spooler` — **Reset Print Spooler (Admin)**: stops `Spooler`, clears stuck print queue files, and restarts `Spooler`.
- `clear-clipboard` — **Clear Clipboard**: clears the Windows clipboard.

### 4. Quick Admin Tools
- `terminal-admin` — **Windows Terminal (Admin)** (prefers PowerShell 7 `pwsh.exe` on Desktop).
- `task-manager` — **Task Manager** (`taskmgr.exe`).
- `resource-monitor` — **Resource Monitor** (`resmon.exe`).
- `services` — **Services** (`services.msc`).
- `event-viewer` — **Event Viewer** (`eventvwr.msc`).
- `device-manager` — **Device Manager** (`devmgmt.msc`).
- `registry-editor` — **Registry Editor (Admin)** (`regedit.exe`).

### 5. Power & Boot
- `restart-gpu-driver` — **Restart Graphics Driver (Win+Ctrl+Shift+B)**: triggers the official Windows display driver reset shortcut safely via PowerShell 7 Win32 `SendInput`.
- `reboot-uefi` — **Reboot to UEFI / BIOS (Admin)**: confirms before executing `shutdown /r /fw /t 0`.
- `toggle-safe-mode` — **Toggle Safe Mode Boot (Admin)**: inspects and toggles BCD Safe Mode (Minimal, Networking, or Normal Boot).

### 6. Optional External Suite: Sysinternals Suite
Adds a dedicated **Sysinternals Suite** submenu with individual entries and official embedded icons:
- `sys-procexp` (`procexp`) — **Process Explorer**
- `sys-autoruns` (`autoruns`) — **Autoruns (Startup Manager)**
- `sys-procmon` (`procmon`) — **Process Monitor (ProcMon)**
- `sys-tcpview` (`tcpview`) — **TCPView (Active Connections)**
- `sys-rammap` (`rammap`) — **RAMMap (Memory Analyzer)**
- `sys-vmmap` (`vmmap`) — **VMMap (Virtual Memory)**
- `sys-diskview` (`diskview`) — **DiskView (Disk Sector Map)**
- `sys-winobj` (`winobj`) — **WinObj (Object Manager)**
- `sys-dbgview` (`dbgview`) — **DebugView (Debug Monitor)**
- `sys-zoomit` (`zoomit`) — **ZoomIt (Screen Zoom & Annotate)**

> **Automatic Installation:** If you enable the Sysinternals Suite submenu during `Install.bat` (or `--install-menu --with-sysinternals`) and Sysinternals is not installed, the installer automatically downloads and installs **Microsoft Sysinternals Suite** via WinGet (`Microsoft.Sysinternals.Suite`, with Microsoft Store fallback) and resolves each `.exe` path so every tool displays its genuine official icon and works out of the box.

### 7. WinGet Maintenance & Pluggable Tool Packs (`scripts/modules/`)
Drop-in `scripts/modules/*.ps1` modules are auto-discovered by `scripts/catalog.ps1`:
- `winget-list-upgrades` — **Check Available Package Upgrades** (`winget upgrade`)
- `winget-upgrade-all` — **Upgrade All Packages (Confirmed)** (`winget upgrade --all`)
- `winget-source-update` — **Refresh WinGet Sources** (`winget source update`)
- `winget-export` — **Export Package List to Desktop** (`winget export`)
- Drop custom packs by copying `scripts/modules/_example.disabled.ps1` to e.g. `scripts/modules/08_custom.ps1`.

## Requirements

- **Windows 11** (64-bit)
- **PowerShell 7.x (`pwsh.exe`)** — Strongly recommended and preferred (`Install.bat` offers automatic WinGet installation via `Microsoft.PowerShell` if absent).
- **Administrator privileges** — Optional for installation when using **Per-User (`HKCU`)** scope (`--scope user`); required for All-Users (`HKLM`) installation and elevated repair/boot utilities.

## Installation & Uninstallation

- **Interactive Install**: Run `Install.bat` (choose All Users `HKLM` or Per-User `HKCU` no-Admin scope, Shift+Right-Click `Extended` mode, optional Sysinternals Suite, and optional Win11 classic context menu).
- **Headless CLI Install**:
  - All Users: `WindowsUtilitiesMenu.bat --install-menu --with-sysinternals --classic-menu`
  - Per-User (No Admin, Shift+Right-Click only): `WindowsUtilitiesMenu.bat --install-menu --scope user --extended-only`
- **Dry-Run Testing**: Append `--dry-run` (or `--what-if`) to any command (`--run`, `--sysinternals`, `--install-menu`, `--uninstall-menu`, or interactive menu) to preview execution without making any system, file, or registry changes.
- **Diagnostic Logging**: Append `--log` (or `--log C:\path\to\file.log`) to any CLI command.
- **Uninstall**: Run `Uninstall.bat` or `WindowsUtilitiesMenu.bat --uninstall-menu [--scope user|machine] [--restore-win11-menu]`.

## Standalone Registry Files

All `.reg` templates live under `registry/`:

| File | Purpose |
| --- | --- |
| `registry/WindowsUtilities_Install.reg` | Core native Windows 11 Desktop context menu (`--run <id>` dispatch). |
| `registry/WindowsUtilities_Uninstall.reg` | Removes the entire `System Utilities` menu tree (including Sysinternals). |
| `registry/optional/Sysinternals_Add.reg` | Static template for the `Sysinternals Suite` submenu (`--sysinternals <tool>` dispatch). |
| `registry/optional/Sysinternals_Remove.reg` | Removes only the `Sysinternals Suite` submenu. |
| `registry/optional/Win11_Classic_ContextMenu_Enable.reg` | Enables the full classic Windows 11 right-click menu (current user). |
| `registry/optional/Win11_Classic_ContextMenu_Restore_Default.reg` | Restores Windows 11's default compact right-click menu (current user). |

## Documentation & Project Policies

- [Getting Started](docs/user/getting-started.md) · [CLI Reference](docs/user/cli-reference.md) · [Context Menu & Sysinternals](docs/user/context-menu.md) · [Troubleshooting](docs/user/troubleshooting.md)
- [Architecture](docs/developer/architecture.md) · [Extending Modules](docs/developer/extending.md) · [Release Packaging](docs/developer/release-packaging.md)
- [Changelog](CHANGELOG.md) · [Roadmap](ROADMAP.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Privacy](PRIVACY.md) · [Support](SUPPORT.md) · [License](LICENSE)
