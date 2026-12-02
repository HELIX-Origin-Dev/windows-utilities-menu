# Security Policy

## Supported Versions

Only the latest release on the default branch is actively maintained with security fixes.

| Version | Supported |
| :--- | :--- |
| Latest release (`main`) | Yes |
| Older releases | No |

---

## Security Design Principles

This project manages native Windows 11 administrative utilities and Desktop shell registry entries with transparent, auditable scripts:

1. **Least Privilege & Scoped Elevation:**
   - Interactive browsing (`WindowsUtilitiesMenu.bat`) and non-admin utilities (Restart File Explorer, Restart Start Menu, Refresh Icon Cache, Clear Clipboard, Flush DNS, GPU driver reset, Task Manager, etc.) run without Administrator privileges.
   - Elevation via UAC is requested only for actions that require it (DISM, SFC, Print Spooler, BCD Safe Mode, UEFI reboot, and `HKLM` context menu installation/uninstallation).
2. **Explicit Confirmation for Disruptive Actions:**
   - Operations that restart the machine or alter boot entries (`reboot-uefi.bat`, `toggle-safe-mode.bat`) require explicit interactive confirmation before executing.
3. **Official Upstream Packages Only:**
   - Optional automatic installations (`Microsoft.PowerShell` and `Microsoft.Sysinternals.Suite` / `9P7KNL5RWT25`) use Microsoft's official WinGet and Microsoft Store channels exclusively.
4. **Scoped Registry & Filesystem Boundaries:**
   - Registry installation and removal are strictly scoped to `HKLM\SOFTWARE\Classes\DesktopBackground\Shell\WindowsUtilities` (plus optional per-user Windows 11 classic context menu CLSID override in `HKCU`).
   - Deployed scripts live exclusively under `%ProgramData%\WindowsUtilitiesMenu\` and are cleanly removed by `Uninstall.bat`.

---

## Reporting a Vulnerability

If you discover a security vulnerability (for example: command injection in batch/PowerShell argument handling, privilege escalation, unsafe registry writes, or unsafe file deletion):

1. **Do not** open a public GitHub issue with exploit details.
2. Use **GitHub Private Vulnerability Reporting** (under the repository's **Security** tab -> **Advisories** -> **Report a vulnerability**) if enabled, or contact the repository maintainer directly.
3. Include:
   - Affected script(s) or `.reg` file(s) and version/commit hash
   - Reproduction steps or proof of concept
   - Expected vs. actual security impact
   - Suggested remediation (if known)

We aim to acknowledge reports within **72 hours** and provide a fix or mitigation plan as quickly as possible.
