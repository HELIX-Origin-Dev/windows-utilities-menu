# Roadmap

Planned and completed milestones for **Windows Utilities Menu**.

---

## Completed Milestones

- [x] **Optional Per-User (`HKCU`) Context Menu Mode:** Install without Administrator privileges under `HKCU\Software\Classes\DesktopBackground\Shell\WindowsUtilities` + `%LocalAppData%\WindowsUtilitiesMenu\` (`--scope user` or `Install.bat` option `[2]`).
- [x] **Shift+Right-Click (`Extended`) Variant:** `--extended-only` flag, `Install.bat` prompt, and standalone `.reg` toggles (`registry\optional\Win11_ShiftRightClick_Extended_*.reg`) so normal Desktop right-click stays clean.
- [x] **WinGet Maintenance Actions:** Built-in pluggable module (`scripts\modules\07_winget.ps1`) adding `winget-list-upgrades`, `winget-upgrade-all` (confirmed), `winget-source-update`, and `winget-export`.
- [x] **Optional Diagnostic Logging:** `--log [path]` backed by `scripts\logger.ps1` with daily rotation (`logs\windows-utilities-menu-YYYY-MM-DD.log`), `SESSION START` / `SESSION END` framing, and automatic 30-day pruning.
- [x] **Pester 5 Unit Test Suite:** Full automated test suite under `tests\WindowsUtilitiesMenu.Tests.ps1` integrated into `.github\workflows\ci.yml`.
- [x] **Pluggable External Tool Packs:** Auto-discovery of drop-in `scripts\modules\*.ps1` modules in `scripts\catalog.ps1` plus an example template (`scripts\modules\_example.disabled.ps1`).
- [x] **Windows 11 Modern Top-Level Context Menu Bridge Blueprint:** Sparse MSIX manifest (`extras\win11-modern-menu\AppxManifest.xml`), registration helper (`extras\win11-modern-menu\register-sparse-package.ps1`), and architectural evaluation guide ([docs/developer/win11-modern-menu.md](docs/developer/win11-modern-menu.md)).

## Future Ideas

- [ ] **Compiled Optional NativeAOT `IExplorerCommand` Companion Release:** Evaluate publishing a signed optional add-on DLL for users who want top-level compact Windows 11 menu placement without enabling classic mode.
- [ ] **Curated Community Module Packs:** Optional downloadable module packs (e.g., NirSoft network/shell utilities, WSL/Hyper-V quick toggles).
