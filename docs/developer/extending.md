# Extending Modules & Tools

## Adding a New Native Utility

1. **Create the script** under `scripts\<action-id>.bat` (and an optional companion `.ps1` if PowerShell 7 Win32/CIM APIs are helpful):
   - Use `call "%~dp0_common.bat" require_admin "%~f0"` if the action requires elevation.
   - Respect `if not "%WUM_NO_PAUSE%"=="1"` before trailing `pause` or `timeout` commands so `--no-pause` works cleanly.
   - Save with Windows CRLF line endings.
2. **Register it in `scripts\catalog.ps1`**:
   - Add an entry under the appropriate module's `Items` array with a unique `Id`, `MenuKey`, ordered `RegSubKey`, `Label`, `Type = 'Batch'`, `Script`, verified `Icon`, `SeparatorBefore`, and `RequiresAdmin`.
3. **Sync the static template** in `registry\WindowsUtilities_Install.reg` (or generate via `Build-CoreMenuReg`).
4. **Update documentation**: `README.md`, `README.txt`, `docs\user\cli-reference.md`, and `CHANGELOG.md` under `[Unreleased]`.

## Adding a New External Tool Suite

1. Add a new optional module in `scripts\catalog.ps1` with `Optional = $true` and a new ordered `RegSubKey` (e.g., `07_CustomSuite`).
2. Add discovery / WinGet auto-install helpers and a `.reg` builder in `scripts\configure-menu.ps1`.
3. Add matching static templates under `registry\optional\`.
4. Verify all checks pass in CI (`.github\workflows\ci.yml`).
