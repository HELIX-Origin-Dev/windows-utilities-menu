# CLI Reference

`WindowsUtilitiesMenu.bat` forwards all arguments directly to `scripts\menu.ps1` running on PowerShell 7.x (`pwsh.exe`). When any CLI flag is supplied, the interactive menu is skipped.

## Flags

| Flag | Description |
| :--- | :--- |
| *(none)* | Launches the interactive PowerShell 7 menu. |
| `--help`, `-h`, `/?` | Displays CLI usage and examples (exit `0`). |
| `--list`, `-l` | Prints all modules, action IDs, Admin tags, and short Sysinternals aliases (exit `0`). |
| `--run <action-id>` | Executes the specified action directly without displaying the menu. Exits `2` on unknown IDs. |
| `--dry-run`, `--what-if` | Simulates execution across all actions, `--install-menu`, and `--uninstall-menu` (`WUM_DRY_RUN=1`) without making any system, file, or registry changes. |
| `--no-pause` | Suppresses trailing `pause` / `timeout` prompts in supported batch scripts (`WUM_NO_PAUSE=1`). |
| `--log [path]` | Enables optional diagnostic logging (default: `logs\windows-utilities-menu-YYYY-MM-DD.log`, 30-day retention). |
| `--sysinternals <tool-id>` | Launches a Sysinternals utility by short alias (e.g., `procexp`) or full ID (`sys-procexp`). |
| `--install-menu` | Deploys scripts and installs the Desktop context menu. |
| `--scope <machine\|user>` | Combined with `--install-menu` / `--uninstall-menu`: `machine` (`HKLM` + `%ProgramData%`, Admin) or `user` (`HKCU` + `%LocalAppData%`, no Admin). |
| `--extended-only` | Combined with `--install-menu`: adds `"Extended"=""` so **System Utilities** shows only on `Shift+Right-Click`. |
| `--with-sysinternals` | Combined with `--install-menu`: adds the Sysinternals submenu and auto-installs `Microsoft.Sysinternals.Suite` via WinGet if absent. |
| `--sysinternals-path <folder>` | Combined with `--install-menu --with-sysinternals`: uses a custom Sysinternals folder. |
| `--classic-menu` | Combined with `--install-menu`: enables Windows 11's classic right-click menu and restarts File Explorer. |
| `--uninstall-menu` | Removes Desktop context menu registry keys and deployed files (auto-elevates only if an `HKLM` install exists). |
| `--restore-win11-menu` | Combined with `--uninstall-menu`: restores Windows 11's default compact right-click menu. |

## Action IDs

| Module | Action IDs |
| :--- | :--- |
| **System Repair** | `dism-repair`, `sfc-scan`, `full-repair`, `dism-cleanup` |
| **Shell & UI Fixes** | `restart-explorer`, `restart-start-menu`, `restart-shell-all`, `refresh-icon-cache`, `kill-frozen-tasks` |
| **Network & Cleanup** | `flush-dns`, `clear-temp`, `reset-print-spooler`, `clear-clipboard` |
| **Quick Admin Tools** | `terminal-admin`, `task-manager`, `resource-monitor`, `services`, `event-viewer`, `device-manager`, `registry-editor` |
| **Power & Boot** | `restart-gpu-driver`, `reboot-uefi`, `toggle-safe-mode` |
| **Sysinternals Suite** | `sys-procexp` (`procexp`), `sys-autoruns` (`autoruns`), `sys-procmon` (`procmon`), `sys-tcpview` (`tcpview`), `sys-rammap` (`rammap`), `sys-vmmap` (`vmmap`), `sys-diskview` (`diskview`), `sys-winobj` (`winobj`), `sys-dbgview` (`dbgview`), `sys-zoomit` (`zoomit`) |
| **WinGet Maintenance** | `winget-list-upgrades`, `winget-upgrade-all`, `winget-source-update`, `winget-export` |
