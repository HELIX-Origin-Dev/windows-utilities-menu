# Security Policy

## Supported Versions

Only the latest release on the default branch is actively maintained with security fixes.

| Version | Supported |
| :--- | :--- |
| Latest release (`main`) | Yes |
| Older releases | No |

---

## Security Design Principles

1. **Least Privilege & Scoped Elevation:**
   - Interactive browsing (`WindowsUtilitiesMenu.bat`) and standard/read-only utilities run **without Administrator privileges**.
   - Elevation via UAC is requested only for actions that genuinely require it (DISM, SFC, Windows Update reset, online `chkdsk`, Audio/Search service restarts, Flush DNS, DHCP/Winsock reset, Hosts editor, TRIM, Print Spooler, Defender update/scan, TPM/BitLocker status, Sleep/Energy reports, Hibernation toggle, BCD Safe Mode, UEFI reboot, elevated Windows Terminal).
2. **Explicit Confirmation for Disruptive Actions:**
   - Operations that restart the machine, alter boot or network stack settings, clear caches/Recycle Bin, or bulk-upgrade packages (`reboot-uefi.bat`, `toggle-safe-mode.bat`, `wu-reset`, `net-reset-stack`, `empty-recycle-bin`, `winget-upgrade-all.bat`) require explicit interactive confirmation before executing.
3. **Built-In Windows 11 Tooling Only:**
   - Core actions invoke built-in Windows 11 system executables directly with explicit paths and zero external archive downloads or registry installs.
4. **Safe Dry-Run Verification:**
   - Every catalog action honors `--dry-run` (`WUM_DRY_RUN=1`) so scripts and CI checks can verify behavior without mutating the host system.

---

## Reporting a Vulnerability

If you discover a security vulnerability:

1. **Do not** open a public GitHub issue with exploit details.
2. Use **GitHub Private Vulnerability Reporting** (under the repository's **Security** tab -> **Advisories** -> **Report a vulnerability**) if enabled, or contact the repository maintainer directly.
3. Include affected script(s), version/commit hash, reproduction steps, and security impact.

This is a personal hobby project maintained on a best-effort basis. There is no guaranteed response window or timeline — reports will be reviewed and addressed when the maintainer is able.
