# Getting Started

## Prerequisites

- **Windows 11** (64-bit / x64)
- **PowerShell 7.x (`pwsh.exe`)** — Install via WinGet:
  ```powershell
  winget install --id Microsoft.PowerShell --source winget
  ```
- **Administrator privileges** — Required only when installing/uninstalling the Desktop context menu or running elevated repair/boot utilities (requested automatically via UAC).

## Option 1: Run Without Installing (Interactive Menu)

Extract the release ZIP (or clone the repository) and run:

```bat
WindowsUtilitiesMenu.bat
```

Select any module number (`1`–`6`) to launch tools interactively, or press `C` to open the built-in **Desktop Context Menu Manager**.

## Option 2: Run Single Actions via CLI

Pass `--run <action-id>` to run any utility directly without displaying the menu:

```bat
WindowsUtilitiesMenu.bat --list
WindowsUtilitiesMenu.bat --run restart-start-menu --no-pause
WindowsUtilitiesMenu.bat --run dism-repair
WindowsUtilitiesMenu.bat --sysinternals procexp
```

See the [CLI reference](cli-reference.md) for all flags and action IDs.

## Option 3: Install the Desktop Right-Click Menu

Run `Install.bat` (or `WindowsUtilitiesMenu.bat --install-menu --with-sysinternals --classic-menu`):

1. Copies runtime scripts to `%ProgramData%\WindowsUtilitiesMenu\`.
2. Resolves official icons (including Store-installed `WindowsTerminal.exe`).
3. Imports the cascading `System Utilities` Desktop context menu.
4. Optionally installs **Microsoft Sysinternals Suite** via WinGet (if missing) and adds its 10-tool submenu.
5. Optionally enables the Windows 11 classic right-click menu.

To remove everything cleanly, run `Uninstall.bat` or `WindowsUtilitiesMenu.bat --uninstall-menu`.
