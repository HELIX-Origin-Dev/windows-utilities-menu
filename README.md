# Windows Utilities Menu (Windows 11)

![Windows Utilities Menu Interactive TUI Preview](docs/assets/preview.png)

An extensive, portable **PowerShell 7.x + Batch** Windows 11 system management CLI and interactive TUI toolkit exposing **67 native Windows 11 utilities across 9 categories** from a single catalog (`scripts/catalog.ps1`):

1. **Sleek Interactive Terminal UI** — Run `WindowsUtilitiesMenu.bat` for a compact, flicker-free keyboard-driven TUI (`↑/↓` navigation, `1`–`9` instant hotkeys, `/` live search across all tools, live `D` Dry-Run and `L` Log toggles).
2. **Direct Headless CLI Execution** — Pass CLI flags (`--run <action-id>`, `--search <query>`, `--list`, `--dry-run`, `--no-pause`, `--log`) to execute any system tool directly without displaying the menu.
3. **100% Native Windows 11 Tooling + Pluggable Modules** — Built exclusively on native Windows 11 & PowerShell 7 APIs, with auto-discovered drop-in packs under `scripts/modules/*.ps1`.

See [plan.txt](plan.txt) for the architecture and design specification.

## CLI Usage

```bat
WindowsUtilitiesMenu.bat                                 :: Open sleek interactive PowerShell 7 TUI
WindowsUtilitiesMenu.bat --list                          :: List all 9 modules and 67 CLI action IDs
WindowsUtilitiesMenu.bat --search <query>                :: Search tools by keyword, module, or ID
WindowsUtilitiesMenu.bat --run <action-id> [options]     :: Run an action directly (no menu)
WindowsUtilitiesMenu.bat --help                          :: Show CLI help and examples
```

Useful flags:
- `--dry-run` / `--what-if` — Preview any action with zero system changes.
- `--no-pause` — Skip trailing `pause`/`timeout` prompts in supported scripts.
- `--log [path]` — Write timestamped diagnostic logs (`logs\windows-utilities-menu-YYYY-MM-DD.log`, 30-day pruning).

## Module Catalog (9 Categories · 67 Native Tools)

### 1. System Repair (`repair`)
- `dism-repair` (Admin) — DISM `CheckHealth`, `ScanHealth`, and `RestoreHealth`
- `sfc-scan` (Admin) — System File Checker (`sfc /scannow`)
- `full-repair` (Admin) — Combined `DISM /RestoreHealth` + `sfc /scannow`
- `dism-cleanup` (Admin) — WinSxS `AnalyzeComponentStore` + `StartComponentCleanup`
- `wu-status` — Windows Update services, pending reboot checks, and recent installed hotfixes
- `wu-reset` (Admin, confirmed) — Reset Windows Update (`SoftwareDistribution` / `catroot2` backup + service restart)
- `chkdsk-scan` (Admin) — Non-destructive online NTFS disk scan (`chkdsk /scan`)

### 2. Shell, UI & Audio (`shell-ui`)
- `restart-explorer`, `restart-start-menu`, `restart-shell-all`, `refresh-icon-cache`, `kill-frozen-tasks`
- `restart-audio` (Admin) — Restart `Audiosrv` & `AudioEndpointBuilder`
- `restart-search` (Admin) — Restart Windows Search Indexer (`WSearch`)

### 3. Network & NetOps (`network`)
- `flush-dns` (Admin), `net-info` (adapters/IP/gateway/DNS), `net-ports` (listening TCP ports + owning PIDs), `net-ping-test` (gateway/DNS/latency check)
- `net-renew-ip` (Admin), `net-reset-stack` (Admin, confirmed Winsock & TCP/IP reset), `wifi-profiles` (signal & saved profiles), `hosts-open` (Admin)

### 4. Storage & Cleanup (`storage`)
- `disk-health` (volumes, free space, physical disk & SMART counters), `clear-temp`, `clear-clipboard`, `empty-recycle-bin` (confirmed)
- `disk-cleanup` (`cleanmgr`), `storage-sense` (Windows 11 Storage Settings), `trim-drives` (Admin `Optimize-Volume -ReTrim`), `reset-print-spooler` (Admin)

### 5. System Diagnostics (`diagnostics`)
- `sys-overview` (OS build, uptime, CPU, RAM, GPU, BIOS), `top-processes` (top CPU & RAM consumers), `event-errors` (recent Critical/Error System & Application events)
- `startup-apps` (HKCU/HKLM Run keys & Startup folders), `driver-audit` (problem PnP devices & signed drivers)
- `reliability-monitor` (`perfmon /rel`), `directx-diag` (`dxdiag`), `sys-info-gui` (`msinfo32`)

### 6. Security & Defender (`security`)
- `defender-status`, `defender-update` (Admin), `defender-quick-scan` (Admin)
- `firewall-status`, `tpm-bitlocker` (Admin — TPM, Secure Boot & BitLocker), `local-accounts` (local users & Administrators audit), `security-center`

### 7. Quick Admin Tools (`admin-tools`)
- `terminal-admin` (Admin), `task-manager`, `resource-monitor`, `services`, `event-viewer`, `device-manager`, `disk-mgmt`, `task-scheduler`, `registry-editor` (Admin)

### 8. Power & Boot (`power-boot`)
- `restart-gpu-driver` (`Win+Ctrl+Shift+B`), `power-plans` (view/switch power schemes), `battery-report`, `sleep-study` (Admin), `energy-report` (Admin, 60s trace)
- `hibernation-toggle` (Admin), `toggle-safe-mode` (Admin), `reboot-uefi` (Admin, confirmed)

### 9. WinGet Maintenance & Pluggable Modules (`scripts/modules/`)
- `winget-list-upgrades`, `winget-upgrade-all` (confirmed), `winget-source-update`, `winget-export`, `winget-info`
- Drop custom packs into `scripts/modules/*.ps1` (see `scripts/modules/_example.disabled.ps1`).

## Documentation & Project Policies

- [Getting Started](docs/user/getting-started.md) · [CLI Reference](docs/user/cli-reference.md) · [Troubleshooting](docs/user/troubleshooting.md)
- [Architecture](docs/developer/architecture.md) · [Extending Modules](docs/developer/extending.md) · [Release Packaging](docs/developer/release-packaging.md)
- [Changelog](CHANGELOG.md) · [Roadmap](ROADMAP.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Privacy](PRIVACY.md) · [Support](SUPPORT.md) · [License](LICENSE)
