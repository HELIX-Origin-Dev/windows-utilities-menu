# Troubleshooting

## "System Utilities" Does Not Appear on First Right-Click

On default Windows 11, classic Desktop registry verbs live under **Show more options** (`Shift+F10`). Either click **Show more options**, or enable the classic menu via `registry\optional\Win11_Classic_ContextMenu_Enable.reg` (followed by restarting File Explorer).

## PowerShell 7 (`pwsh.exe`) Not Found

Install PowerShell 7 via WinGet and open a new terminal:

```powershell
winget install --id Microsoft.PowerShell --source winget
```

## Sysinternals Icons Show Fallback Windows Icons Instead of Official Icons

If you manually imported `registry\optional\Sysinternals_Add.reg`, that static template uses generic Windows fallback icons because Sysinternals install paths vary by machine. Re-run `Install.bat` (or `WindowsUtilitiesMenu.bat --install-menu --with-sysinternals`) so `scripts\configure-menu.ps1` resolves the exact `.exe` paths and injects each tool's embedded icon.

## Icon Cache Refresh Reports Skipped Files

Some `thumbcache_*.db` or `iconcache_*.db` files may remain locked if another application (such as a third-party shell utility or cloud sync client) holds an open handle. Signing out and back in releases all handles cleanly.

## DISM or SFC Reports Errors

- Inspect `%SystemRoot%\Logs\DISM\dism.log` for DISM details.
- Inspect `%SystemRoot%\Logs\CBS\CBS.log` for SFC details.
- Running `full-repair` (`DISM /RestoreHealth` followed by `sfc /scannow`) ensures the Windows component store is healthy before SFC repairs system files.

## Reboot to UEFI / BIOS Fails

`shutdown /r /fw /t 0` requires a UEFI-booted Windows 11 installation. Systems booted in Legacy BIOS / CSM mode do not expose a UEFI firmware reboot target.
