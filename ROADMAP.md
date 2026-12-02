# Roadmap

Completed and planned milestones for **Windows Utilities Menu**.

---

## Completed Milestones

- [x] **Sleek Compact PowerShell 7.x TUI & Headless CLI Dispatcher:** Flicker-free keyboard navigation (`↑/↓`, `1`–`9` hotkeys, `/` live search, live `D` Dry-Run and `L` Log toggles) plus `--run`, `--search`, `--list`, `--dry-run`, `--no-pause`, `--log`.
- [x] **Extensive Native Windows 11 Management Suite (9 Categories · 67 Tools):** System Repair & Windows Update, Shell/UI/Audio, Network & NetOps, Storage & SMART Health, System Diagnostics & Event Logs, Security & Defender, Quick Admin Tools, Power/Battery/Boot, and WinGet Maintenance.
- [x] **Pluggable Drop-In Module Loader:** Auto-discovery of `scripts\modules\*.ps1` packs with built-in `09_winget.ps1` and `_example.disabled.ps1`.
- [x] **Safe `--dry-run` Mode & Optional Diagnostic Logging:** Full `WUM_DRY_RUN=1` coverage across all 67 catalog actions plus `--log [path]` daily rotation with 30-day pruning.
- [x] **Pester 5 Unit & Integration Test Suite:** 100% dry-run-safe Pester 5 suite (`tests\WindowsUtilitiesMenu.Tests.ps1`) integrated into `.github\workflows\ci.yml`.

## Future Ideas

- [ ] **JSON / Report Export Mode:** Optional `--json` or snapshot export bundle (hardware, disk health, network, Defender, pending reboot) for troubleshooting reports.
- [ ] **WSL & Hyper-V / Optional Features Module:** Dedicated pluggable module for managing Windows Optional Features, WSL distros, and Hyper-V/Sandbox status.
