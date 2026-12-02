<#
.SYNOPSIS
    Pluggable module: WinGet Package Maintenance.
.DESCRIPTION
    Automatically discovered by scripts\catalog.ps1 from scripts\modules\*.ps1.
#>

@{
    MenuKey     = '9'
    ModuleId    = 'winget'
    Name        = 'WinGet Maintenance'
    Description = 'Upgrades, sources, export, WinGet info'
    Optional    = $false
    Items       = @(
        @{ Id = 'winget-list-upgrades'; MenuKey = '1'; Label = 'Check Available Package Upgrades';  Type = 'Batch';      Script = 'winget-list-upgrades.bat';                     RequiresAdmin = $false },
        @{ Id = 'winget-upgrade-all';   MenuKey = '2'; Label = 'Upgrade All Packages (Confirmed)';  Type = 'Batch';      Script = 'winget-upgrade-all.bat';                       RequiresAdmin = $false },
        @{ Id = 'winget-source-update'; MenuKey = '3'; Label = 'Refresh WinGet Sources';            Type = 'Batch';      Script = 'winget-source-update.bat';                     RequiresAdmin = $false },
        @{ Id = 'winget-export';        MenuKey = '4'; Label = 'Export Package List to Desktop';    Type = 'Batch';      Script = 'winget-export.bat';                            RequiresAdmin = $false },
        @{ Id = 'winget-info';          MenuKey = '5'; Label = 'WinGet Version & Environment Info'; Type = 'PowerShell'; Script = 'ps\winget.ps1'; Action = 'winget-info';        RequiresAdmin = $false }
    )
}
