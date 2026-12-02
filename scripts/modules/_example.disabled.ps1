<#
.SYNOPSIS
    Example drop-in external tool pack template (disabled by default).
.DESCRIPTION
    Any file matching scripts\modules\*.ps1 that does NOT start with '_' and
    does NOT end with '.disabled.ps1' is automatically loaded by catalog.ps1
    and appears in the interactive menu and CLI (--list / --run).

    To activate this example:
      1. Copy or rename it to e.g. scripts\modules\10_custom_tools.ps1
      2. Update the executable paths and labels below.
      3. Run WindowsUtilitiesMenu.bat --list to confirm it was discovered.
#>

@{
    MenuKey     = '0'
    ModuleId    = 'custom-tools'
    Name        = 'Custom Tools'
    Description = 'Example drop-in module for custom local Windows utilities'
    Optional    = $false
    Items       = @(
        @{ Id = 'custom-notepad'; MenuKey = '1'; Label = 'Notepad (Example)'; Type = 'NativeExe'; Exe = 'notepad.exe'; Args = @(); RequiresAdmin = $false }
    )
}
