# Getting Started

## Prerequisites

- **Windows 11** (`x64` or `ARM64`)
- **PowerShell 7.x (`pwsh.exe`)** — Install via WinGet:
  ```powershell
  winget install --id Microsoft.PowerShell --source winget
  ```
- **Administrator privileges** — Not required for browsing the menu or running read-only/standard utilities; requested automatically via UAC only for elevated repair, network, storage, security, and boot actions.

## Option 1: Interactive Terminal UI

Extract the release ZIP (or clone the repository) and run:

```bat
WindowsUtilitiesMenu.bat
```

Keyboard controls:
- **`↑` / `↓`** (or `j` / `k`) — Move selection
- **`Enter`** or **`1`–`9`** — Open category or run utility immediately
- **`/`** — Open live search across all 67 tools
- **`D`** — Toggle live Dry-Run preview mode (zero system changes)
- **`L`** — Toggle daily diagnostic logging
- **`B` / `Esc` / `←`** — Return to Main Menu; **`Q`** — Quit

## Option 2: Direct CLI, Search & Dry-Run Execution

Pass `--run <action-id>` to run any utility directly without showing the menu, `--search <query>` to filter tools, or append `--dry-run` to preview without making system changes:

```bat
WindowsUtilitiesMenu.bat --list
WindowsUtilitiesMenu.bat --search disk
WindowsUtilitiesMenu.bat --run sys-overview
WindowsUtilitiesMenu.bat --run restart-start-menu --no-pause
WindowsUtilitiesMenu.bat --run dism-repair --dry-run
```

## Option 3: Custom Drop-In Modules

Copy `scripts\modules\_example.disabled.ps1` to `scripts\modules\10_custom_tools.ps1` (or any filename not starting with `_` and not ending with `.disabled.ps1`) to add your own actions to both the interactive menu and CLI automatically. See [Extending modules & tools](../developer/extending.md).
