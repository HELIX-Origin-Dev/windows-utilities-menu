<#
.SYNOPSIS
    Example drop-in external tool pack template (disabled by default).
.DESCRIPTION
    Any file matching scripts\modules\*.ps1 that does NOT start with '_' and
    does NOT end with '.disabled.ps1' is automatically loaded by catalog.ps1
    and appears in the interactive menu, CLI (--list / --run), and generated
    Desktop context menu on the next Install.bat run.

    To activate this example:
      1. Copy or rename it to e.g. scripts\modules\08_custom_tools.ps1
      2. Update the executable paths, icons, and labels below.
      3. Run WindowsUtilitiesMenu.bat --list to confirm it was discovered.
#>

@{
    MenuKey         = '8'
    RegSubKey       = '08_CustomTools'
    Name            = 'Custom External Tools'
    Description     = 'Example drop-in module for NirSoft or custom local admin tools'
    Icon            = '%SystemRoot%\System32\imageres.dll,-114'
    SeparatorBefore = $true
    Optional        = $false
    Items           = @(
        @{
            Id              = 'custom-notepad'
            MenuKey         = '1'
            RegSubKey       = '01_Notepad'
            Label           = 'Notepad (Example)'
            Type            = 'NativeExe'
            Exe             = 'notepad.exe'
            Args            = @()
            Icon            = '%SystemRoot%\System32\notepad.exe,0'
            SeparatorBefore = $false
            RequiresAdmin   = $false
        }
    )
}
