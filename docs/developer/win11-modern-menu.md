# Windows 11 Modern Top-Level Context Menu Bridge (Evaluation & Blueprint)

## Why Classic Registry Verbs Appear Under "Show more options"

Windows 11 introduced a WinUI-based compact top-level right-click menu. Static registry verbs under `DesktopBackground\Shell` remain fully supported by Windows 11, but Explorer groups them inside **Show more options** (`Shift+F10`) unless the user enables the classic right-click menu override (`registry\optional\Win11_Classic_ContextMenu_Enable.reg`).

## What Windows 11 Requires for Top-Level Modern Menu Placement

Microsoft restricts top-level placement in the compact Windows 11 context menu to extensions that satisfy **all three** requirements:

1. **Compiled COM `IExplorerCommand` implementation** (native C++ or NativeAOT C# DLL implementing `IExplorerCommand` and `IEnumExplorerCommand` for cascading submenus).
2. **Package Identity via a Sparse MSIX Package** declaring `desktop4:FileExplorerContextMenus` and `com:ComServer` in `AppxManifest.xml`, registered with `Add-AppxPackage -Path <package>.msix -ExternalLocation <dir>`.
3. **Trusted Code-Signing Certificate** (either a commercial EV/OV certificate or a self-signed certificate explicitly installed into the local machine's Trusted Root store by an Administrator).

## Trade-Offs vs. Default Architecture

| Approach | Zero Dependencies? | Requires Signing Cert? | Works in Pure Batch/PS7? | Top-Level on Stock Win11? |
| :--- | :---: | :---: | :---: | :---: |
| **Default Registry + Classic Menu Toggle** | Yes | No | Yes | Yes (with classic toggle) |
| **Default Registry + `Shift+Right-Click` (`--extended-only`)** | Yes | No | Yes | Inside classic menu on Shift+Right-Click |
| **Sparse MSIX + `IExplorerCommand` COM Bridge** | No (compiled DLL + SDK) | Yes | No | Yes (compact Win11 menu) |

Because maintaining zero compiled binary dependencies and transparent, auditable scripts is a core goal of **Windows Utilities Menu**, the default installation stays pure Batch + PowerShell 7 + `.reg`.

## Experimental Blueprint Kit (`extras/win11-modern-menu/`)

For developers who want to compile and sign a custom top-level bridge for enterprise or personal use, this repository includes a starter blueprint under `extras\win11-modern-menu\`:

- `extras\win11-modern-menu\AppxManifest.xml` — Sparse MSIX manifest declaring `Directory\Background` (`DesktopBackground`) context menu registration and COM surrogate server binding.
- `extras\win11-modern-menu\register-sparse-package.ps1` — PowerShell 7 helper to check status, register (`Add-AppxPackage -ExternalLocation`), or unregister (`Remove-AppxPackage`) the signed bridge package.

### High-Level Build Steps (Requires Windows 11 SDK)

1. Implement `IExplorerCommand` / `IEnumExplorerCommand` in `WindowsUtilitiesExplorerCommand.dll` (reading `scripts\catalog.ps1` or launching `WindowsUtilitiesMenu.bat --run <id>`).
2. Package `AppxManifest.xml` into a sparse `.msix` using `makeappx.exe pack /d . /p WindowsUtilitiesMenu.ModernBridge.msix /nv`.
3. Sign the `.msix` with `signtool.exe` using a trusted certificate matching `Publisher="CN=HELIX-Origin-Dev"`.
4. Place `WindowsUtilitiesExplorerCommand.dll` in your deployed folder (`%LocalAppData%\WindowsUtilitiesMenu` or `%ProgramData%\WindowsUtilitiesMenu`) and run:
   ```powershell
   pwsh -File extras\win11-modern-menu\register-sparse-package.ps1 -Action Register
   ```
5. Restart File Explorer (`WindowsUtilitiesMenu.bat --run restart-explorer`).
