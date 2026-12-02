# Privacy Policy

**Windows Utilities Menu** is a 100% local Windows 11 administration toolkit.

## Data Collection

- **Zero Telemetry:** This project does **not** collect, store, transmit, or share any telemetry, analytics, crash reports, usage metrics, or personal information.
- **No Accounts or Tracking:** No sign-in, license check, or phone-home request is ever performed by this project.

## Network Activity

All core native utilities operate locally. Outbound network connections occur **only** when triggered by Windows itself or when you explicitly run a network diagnostic, Defender update, or WinGet command:

| Action | Upstream Source |
| :--- | :--- |
| DISM `/RestoreHealth` (when fetching clean component files) | Windows Update (managed by Windows `dism.exe`) |
| `net-ping-test` (connectivity & latency check) | ICMP echo probes to your local default gateway, `1.1.1.1`, `8.8.8.8`, and `www.microsoft.com` |
| `defender-update` (`Update-MpSignature`) | Microsoft Security Intelligence updates (managed by Microsoft Defender) |
| WinGet maintenance actions (`winget-*`) | Official WinGet sources (managed by Windows `winget.exe`) |

## Local State

- Optional diagnostic logs (`--log`) are written locally to `logs\windows-utilities-menu-YYYY-MM-DD.log` and automatically pruned after 30 days.
