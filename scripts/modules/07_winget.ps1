<#
.SYNOPSIS
    Pluggable module: WinGet Package Maintenance.
.DESCRIPTION
    Automatically discovered by scripts\catalog.ps1 from scripts\modules\*.ps1.
    Returns a standard module hashtable consumed by the interactive menu, CLI
    dispatcher (--run <id>), and Desktop context menu generator.
#>

@{
    MenuKey         = '7'
    RegSubKey       = '07_WinGet'
    Name            = 'WinGet Maintenance'
    Description     = 'Check package upgrades, upgrade all packages, refresh sources, export package list'
    Icon            = '%SystemRoot%\System32\imageres.dll,-165'
    SeparatorBefore = $false
    Optional        = $false
    Items           = @(
        @{
            Id              = 'winget-list-upgrades'
            MenuKey         = '1'
            RegSubKey       = '01_WinGet_List_Upgrades'
            Label           = 'Check Available Package Upgrades'
            Type            = 'Batch'
            Script          = 'winget-list-upgrades.bat'
            Icon            = '%SystemRoot%\System32\shell32.dll,-238'
            SeparatorBefore = $false
            RequiresAdmin   = $false
        },
        @{
            Id              = 'winget-upgrade-all'
            MenuKey         = '2'
            RegSubKey       = '02_WinGet_Upgrade_All'
            Label           = 'Upgrade All Packages (Confirmed)'
            Type            = 'Batch'
            Script          = 'winget-upgrade-all.bat'
            Icon            = '%SystemRoot%\System32\imageres.dll,-165'
            SeparatorBefore = $false
            RequiresAdmin   = $false
        },
        @{
            Id              = 'winget-source-update'
            MenuKey         = '3'
            RegSubKey       = '03_WinGet_Source_Update'
            Label           = 'Refresh WinGet Sources'
            Type            = 'Batch'
            Script          = 'winget-source-update.bat'
            Icon            = '%SystemRoot%\System32\netcenter.dll,-1'
            SeparatorBefore = $true
            RequiresAdmin   = $false
        },
        @{
            Id              = 'winget-export'
            MenuKey         = '4'
            RegSubKey       = '04_WinGet_Export'
            Label           = 'Export Package List to Desktop'
            Type            = 'Batch'
            Script          = 'winget-export.bat'
            Icon            = '%SystemRoot%\System32\imageres.dll,-109'
            SeparatorBefore = $false
            RequiresAdmin   = $false
        }
    )
}
