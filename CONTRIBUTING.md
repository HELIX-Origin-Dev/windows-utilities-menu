# Contributing

Contributions are welcome — whether fixing bugs, adding native Windows 11 utilities, expanding optional external tool suites, or improving documentation.

---

## Development Requirements

- Windows 11 (64-bit / x64)
- **PowerShell 7.x (`pwsh.exe`)**
- Git

---

## Coding Standards

1. **Maintain the Single Source of Truth** (see [docs/developer/architecture.md](docs/developer/architecture.md)):
   - Define every category, CLI action ID, hotkey, registry subkey, and icon in `scripts\catalog.ps1`.
   - Keep `scripts\menu.ps1` (interactive TUI + CLI dispatcher) and `scripts\configure-menu.ps1` (registry generator) driven by `scripts\catalog.ps1`.
   - Keep static templates under `registry\` synchronized with `scripts\catalog.ps1`.
2. **PowerShell 7.x First & Safe Defaults:**
   - Target PowerShell 7.x (`pwsh.exe`) for all `.ps1` scripts.
   - Request Administrator elevation via `scripts\_common.bat` (`require_admin`) only for actions that genuinely require it.
   - Destructive or rebooting operations (such as UEFI reboot or Safe Mode changes) must require explicit user confirmation before executing.
   - Always use environment variables (`%SystemRoot%`, `%ProgramData%`, `%LocalAppData%`, `%TEMP%`) — never hardcode user profiles or machine-specific paths.
3. **Preserve Windows CRLF Line Endings:**
   - `.bat`, `.reg`, `.ps1`, and `.txt` files must use CRLF line endings (enforced via `.gitattributes`).
4. **Preserve `README.txt`:**
   - `README.txt` is shipped inside standalone release `.zip` archives (where `.md` files, `docs\`, `.github\`, and `plan.txt` are excluded). Update both `README.md` / `docs\` and `README.txt` when user-facing behavior changes.

---

## Testing Changes Locally

Before opening a pull request, verify:

1. **PowerShell 7 AST syntax validation across all scripts:**
   ```powershell
   Get-ChildItem .\scripts -Filter '*.ps1' -Recurse | ForEach-Object {
       $t = $null; $e = $null
       $null = [System.Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$t, [ref]$e)
       if ($e.Count -gt 0) { throw "Syntax error in $($_.FullName): $($e[0].Message)" }
   }
   ```
2. **Non-destructive CLI smoke checks:**
   - `WindowsUtilitiesMenu.bat --help` (exits `0`)
   - `WindowsUtilitiesMenu.bat --list` (exits `0`, lists all modules and action IDs)
   - `WindowsUtilitiesMenu.bat --run nonexistent-action` (clean stderr message, exits `2`)
   - Verify generated `.reg` output from `Build-CoreMenuReg` and `Build-SysinternalsReg` in a temporary directory.

---

## Pull Request Process

1. Fork the repository and create a focused feature/fix branch.
2. Make your changes and update relevant docs (`README.md`, `README.txt`, `docs\`, `CHANGELOG.md` under `[Unreleased]`).
3. Submit a pull request using the repository PR template with a clear description and verification evidence.
