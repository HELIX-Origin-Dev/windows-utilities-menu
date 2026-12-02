# Privacy Policy

**Windows Utilities Menu** is a 100% local Windows 11 administration toolkit.

## Data Collection

- **Zero Telemetry:** This project does **not** collect, store, transmit, or share any telemetry, analytics, crash reports, usage metrics, or personal information.
- **No Accounts or Tracking:** No sign-in, license check, or phone-home request is ever performed by this project.

## Network Activity

All core native Windows utilities operate locally using built-in Windows components. Outbound network connections occur **only** when triggered by Windows itself or when you explicitly opt in to installing optional Microsoft dependencies:

| Action | Upstream Source |
| :--- | :--- |
| DISM `/RestoreHealth` (when local component store repair fetches clean files) | Windows Update (managed by Windows `dism.exe`) |
| Optional PowerShell 7 installation (`Install.bat` prompt) | Official `Microsoft.PowerShell` package via WinGet |
| Optional Sysinternals Suite installation (`Install.bat` / `--with-sysinternals` / launcher prompt) | Official `Microsoft.Sysinternals.Suite` package via WinGet (or Microsoft Store `9P7KNL5RWT25`) |

## Local State

- Installed scripts and generated `.reg` files are stored locally under `%ProgramData%\WindowsUtilitiesMenu\` and removed cleanly when you run `Uninstall.bat`.
- System repair logs produced by Windows (`%SystemRoot%\Logs\DISM\dism.log` and `%SystemRoot%\Logs\CBS\CBS.log`) are standard native Windows logs and remain strictly local.
