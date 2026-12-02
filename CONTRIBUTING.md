# Contributing

Contributions are welcome — whether fixing bugs, adding native Windows 11 utilities, building pluggable tool packs, or expanding documentation.

---

## Development Requirements

- Windows 11 (`x64` or `ARM64`)
- **PowerShell 7.x (`pwsh.exe`)**
- Git

---

## Coding Standards

1. **Maintain the Single Source of Truth** (see [docs/developer/architecture.md](docs/developer/architecture.md)):
   - Register core modules in `scripts\catalog.ps1` and optional/pluggable packs under `scripts\modules\*.ps1`.
   - Every utility must work via both the interactive menu and CLI flags (`--run <id>`), and must honor `--dry-run` (`WUM_DRY_RUN=1`) and `--no-pause` (`WUM_NO_PAUSE=1`).
2. **PowerShell 7.x First & Safe Defaults:**
   - Target PowerShell 7.x (`pwsh.exe`) for all `.ps1` scripts.
   - Request Administrator elevation via `scripts\_common.bat` (`require_admin`) only for actions that genuinely require it.
   - Destructive or rebooting actions must require explicit user confirmation.
3. **Preserve Windows CRLF Line Endings:**
   - `.bat`, `.ps1`, and `.txt` files must use CRLF line endings (enforced via `.gitattributes`).
4. **Preserve `README.txt`:**
   - `README.txt` is shipped inside standalone release `.zip` archives (where `.md` files, `docs\`, `.github\`, `tests\`, and `plan.txt` are excluded). Update both `README.md` / `docs\` and `README.txt` when user-facing behavior changes.

---

## Testing Changes Locally

Run safe dry-run checks before opening a pull request:

```powershell
WindowsUtilitiesMenu.bat --help
WindowsUtilitiesMenu.bat --list
WindowsUtilitiesMenu.bat --run dism-repair --dry-run --no-pause
```

If Pester 5 is installed locally:

```powershell
Invoke-Pester -Path .\tests\WindowsUtilitiesMenu.Tests.ps1 -Output Detailed
```

---

## Pull Request Process

1. Fork the repository and create a focused feature/fix branch.
2. Make your changes and update relevant docs (`README.md`, `README.txt`, `docs\`, `CHANGELOG.md` under `[Unreleased]`).
3. Submit a pull request using the repository PR template with verification evidence.
