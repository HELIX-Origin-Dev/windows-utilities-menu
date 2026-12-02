# Architecture

Windows Utilities Menu uses a single-source-of-truth modular architecture so the interactive menu, headless CLI dispatcher, and generated Windows 11 Desktop context menu remain synchronized.

```mermaid
flowchart TD
    Entry["WindowsUtilitiesMenu.bat"] --> Menu["scripts/menu.ps1 (CLI + TUI)"]
    Context["Desktop Context Menu (.reg)"] -->|"--run &lt;id&gt; / --sysinternals &lt;tool&gt;"| Entry
    Install["Install.bat"] --> Config["scripts/configure-menu.ps1"]
    Catalog["scripts/catalog.ps1 (Single Source of Truth)"] --> Menu
    Catalog --> Config
    Menu --> Scripts["scripts/*.bat &amp; scripts/*.ps1"]
    Config --> RegGen["%ProgramData%/WindowsUtilitiesMenu/registry/*.reg"]
```

## Key Components

- **`scripts\catalog.ps1`**: Defines all categories (`01_Repair` through `06_Sysinternals`), CLI action IDs, aliases, menu hotkeys, script/executable targets, elevation flags, separators, and verified official icons.
- **`WindowsUtilitiesMenu.bat`**: Thin Batch bootstrapper that discovers `pwsh.exe` via `scripts\_common.bat` and forwards all arguments to `scripts\menu.ps1`.
- **`scripts\menu.ps1`**: Dual-mode PowerShell 7 entrypoint. Dispatches CLI flags (`--run`, `--sysinternals`, `--list`, `--install-menu`, `--uninstall-menu`, `--help`) immediately, or enters the interactive TUI when invoked with no arguments.
- **`scripts\configure-menu.ps1`**: Consumes `catalog.ps1`, resolves Store/WinGet executable paths for official icons (`WindowsTerminal.exe` and Sysinternals `.exe` binaries), auto-installs `Microsoft.Sysinternals.Suite` via WinGet when requested and missing, generates UTF-16 LE `.reg` files, and imports them cleanly.
- **`scripts\_common.bat`**: Shared UAC elevation (`require_admin`), `pwsh.exe` discovery (`find_pwsh`), and console header formatting (`banner`).
