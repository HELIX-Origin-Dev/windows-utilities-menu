# Desktop Context Menu & Sysinternals

## Registry Structure & Install Scopes

The Desktop context menu supports two installation scopes:

- **All Users (`--scope machine`, default, requires Admin)**:
  - Registry: `HKEY_LOCAL_MACHINE\SOFTWARE\Classes\DesktopBackground\Shell\WindowsUtilities`
  - Files: `%ProgramData%\WindowsUtilitiesMenu\`
- **Current User Only (`--scope user`, NO Admin required)**:
  - Registry: `HKEY_CURRENT_USER\Software\Classes\DesktopBackground\Shell\WindowsUtilities`
  - Files: `%LocalAppData%\WindowsUtilitiesMenu\`

Both use native Windows 11 cascading `SubCommands=""` with ordered `\shell\` subkeys and `CommandFlags` separators (`dword:00000020` / `dword:00000040`). Scripted items dispatch directly via `WindowsUtilitiesMenu.bat --run <action-id>`.

## Shift+Right-Click Only (`Extended` Mode)

Pass `--extended-only` (or opt in during `Install.bat`, or import `registry\optional\Win11_ShiftRightClick_Extended_Enable.reg`) to write `"Extended"=""` on the root key. Your normal Desktop right-click stays uncluttered, and holding `Shift` while right-clicking reveals **System Utilities**.

## Windows 11 Modern vs. Classic Right-Click Menu

On stock Windows 11, classic `DesktopBackground\Shell` entries appear under **Show more options** (`Shift+F10`). To display **System Utilities** immediately on your first right-click:

- Opt in during `Install.bat` (or pass `--classic-menu` to `--install-menu`), **or**
- Import `registry\optional\Win11_Classic_ContextMenu_Enable.reg` and restart File Explorer.

To revert to Windows 11's default compact menu at any time, import `registry\optional\Win11_Classic_ContextMenu_Restore_Default.reg` (or pass `--restore-win11-menu` to `--uninstall-menu`) and restart File Explorer. For developers evaluating a compiled top-level compact menu bridge, see [Windows 11 modern menu bridge](../developer/win11-modern-menu.md).

## Optional Sysinternals Suite Submenu

When enabled during installation (`Install.bat` or `--install-menu --with-sysinternals`), `scripts\configure-menu.ps1`:

1. Searches for an existing Sysinternals installation across custom path, Microsoft Store Appx (`InstallLocation\Tools\`), WinGet Packages (`%ProgramFiles%\WinGet\Packages` & `%LocalAppData%\Microsoft\WinGet\Packages`), common manual folders (`C:\Tools\Sysinternals`, `C:\Sysinternals`, `%ProgramFiles%\Sysinternals`), and `PATH`.
2. If not found, automatically installs **Microsoft Sysinternals Suite** via WinGet (`Microsoft.Sysinternals.Suite`, with Microsoft Store fallback `9P7KNL5RWT25`).
3. Resolves the real `.exe` path for each of the 10 curated tools so every submenu item displays its genuine embedded Sysinternals icon and launches directly without a console flash.

To remove only the Sysinternals submenu while keeping the native utilities, import `registry\optional\Sysinternals_Remove.reg`.
