<#
.SYNOPSIS
    Unified PowerShell 7 CLI dispatcher and interactive menu for Windows Utilities Menu.
.DESCRIPTION
    Backed by scripts\catalog.ps1 (including pluggable modules under scripts\modules\*.ps1).
    - No flags: launches the interactive categorized PowerShell 7 TUI menu with '/' live search.
    - CLI flags (--run, --search, --list, --dry-run, --no-pause, --log, --help): executes
      directly without displaying the interactive menu.
#>
param(
    [string]$BaseDir = (Split-Path -Path $PSScriptRoot -Parent),

    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$CliArgs = @()
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

try {
    [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
    [Console]::InputEncoding  = [System.Text.UTF8Encoding]::new($false)
}
catch {
    # Ignore console encoding errors in redirected / non-interactive hosts
}

$ScriptsDir = Join-Path $BaseDir 'scripts'

# Load single-source-of-truth modular catalog & optional diagnostic logger
. (Join-Path $ScriptsDir 'catalog.ps1')
. (Join-Path $ScriptsDir 'logger.ps1')

# ============================================================================
# ANSI Styling Palette (256-color sleek dark-terminal hierarchy)
# ============================================================================
$script:UseAnsi = $true
try {
    if ([Console]::IsOutputRedirected -or $env:NO_COLOR) {
        $script:UseAnsi = $false
    }
}
catch {
    $script:UseAnsi = $false
}

$E = [char]27
$script:C = if ($script:UseAnsi) {
    @{
        Reset   = "$E[0m"
        Bold    = "$E[1m"
        Norm    = "$E[22m"
        Border  = "$E[38;5;240m"
        Muted   = "$E[38;5;245m"
        Dim     = "$E[38;5;242m"
        Text    = "$E[38;5;252m"
        Bright  = "$E[1;97m"
        Accent  = "$E[38;5;81m"
        AccentB = "$E[1;38;5;81m"
        Amber   = "$E[38;5;214m"
        AmberB  = "$E[1;38;5;214m"
        Green   = "$E[38;5;78m"
        Red     = "$E[38;5;203m"
        SelBg   = "$E[48;5;236m"
        ClearLn = "$E[K"
        ClearDn = "$E[J"
        Home    = "$E[H"
        ClrAll  = "$E[2J$E[H"
    }
}
else {
    @{
        Reset   = ''; Bold = ''; Norm = ''; Border = ''; Muted = ''; Dim = ''; Text = ''
        Bright  = ''; Accent = ''; AccentB = ''; Amber = ''; AmberB = ''
        Green   = ''; Red = ''; SelBg = ''; ClearLn = ''; ClearDn = ''; Home = ''; ClrAll = ''
    }
}

function Test-IsAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Format-Truncate {
    param(
        [string]$Text,
        [int]$MaxLen
    )
    if ($MaxLen -le 0) { return '' }
    if ($Text.Length -le $MaxLen) { return $Text }
    if ($MaxLen -eq 1) { return $Text.Substring(0, 1) }
    return ($Text.Substring(0, $MaxLen - 1) + ([char]0x2026))
}

function Get-UiWidth {
    try {
        $w = [Console]::WindowWidth
        if ($w -gt 0) {
            return [Math]::Max(68, [Math]::Min(84, $w - 2))
        }
    }
    catch {
        # Fallback when WindowWidth is unavailable
    }
    return 78
}

function Show-CliHelp {
    $c = $script:C
    @"
$($c.AccentB)Windows Utilities Menu$($c.Reset) $($c.Muted)(Windows 11 · PowerShell 7.x & Batch System Management CLI)$($c.Reset)

$($c.Bright)USAGE$($c.Reset)
  WindowsUtilitiesMenu.bat                                 Open interactive TUI menu (press '/' to search)
  WindowsUtilitiesMenu.bat --run <action-id> [options]     Run utility directly (no menu)
  WindowsUtilitiesMenu.bat --search <query>                Search utilities by keyword, module, or ID
  WindowsUtilitiesMenu.bat --list                          List all modules & action IDs
  WindowsUtilitiesMenu.bat --help                          Show this help

$($c.Bright)OPTIONS$($c.Reset)
  --dry-run, --what-if      Simulate execution without making any system or file changes
  --no-pause                Skip trailing pause/timeout prompts in supported scripts
  --log [path]              Enable diagnostic logging (default: logs\windows-utilities-menu-YYYY-MM-DD.log)

$($c.Bright)EXAMPLES$($c.Reset)
  WindowsUtilitiesMenu.bat --list
  WindowsUtilitiesMenu.bat --search disk
  WindowsUtilitiesMenu.bat --run sys-overview
  WindowsUtilitiesMenu.bat --run dism-repair --dry-run
  WindowsUtilitiesMenu.bat --run restart-start-menu --no-pause
  WindowsUtilitiesMenu.bat --run defender-status
  WindowsUtilitiesMenu.bat --run winget-list-upgrades
"@ | Write-Output
}

function Show-ActionList {
    $c = $script:C
    $catalog = Get-WumCatalog
    $total = ($catalog | ForEach-Object { $_.Items.Count } | Measure-Object -Sum).Sum

    Write-Host ''
    Write-Host ("  {0}Windows Utilities Menu{1}  {2}({3} modules, {4} actions){1}" -f $c.AccentB, $c.Reset, $c.Muted, $catalog.Count, $total)

    foreach ($mod in $catalog) {
        $tag = if ($mod.Optional) { ' (Optional)' } else { '' }
        Write-Host ''
        Write-Host ("  {0}[{1}]{2} {3}{4}{5}{2}  {6}({7} tools){2}" -f $c.Accent, $mod.MenuKey, $c.Reset, $c.Bright, $mod.Name, $tag, $c.Muted, $mod.Items.Count)
        foreach ($item in $mod.Items) {
            $cleanLabel = ($item.Label -replace '\s*\(Admin\)\s*$', '').Trim()
            $adminCol = if ($item.RequiresAdmin) { "$($c.Amber)ADMIN$($c.Reset)" } else { '     ' }
            Write-Host ("      {0}{1,-22}{2}  {3}  {4}{5}{2}" -f $c.Accent, $item.Id, $c.Reset, $adminCol, $c.Text, $cleanLabel)
        }
    }
    Write-Host ''
}

function Show-SearchResultsCli {
    param([string]$Query)

    $c = $script:C
    $hits = @(Search-WumCatalog -Query $Query)
    Write-Host ''
    Write-Host ("  {0}Search results for '{1}'{2}  {3}({4} match(es)){2}" -f $c.AccentB, $Query, $c.Reset, $c.Muted, $hits.Count)
    Write-Host ''
    if ($hits.Count -eq 0) {
        Write-Host ("  {0}No matching utilities found. Run '--list' to browse all actions.{1}" -f $c.Muted, $c.Reset)
        Write-Host ''
        return
    }

    foreach ($h in $hits) {
        $item = $h.Item
        $cleanLabel = ($item.Label -replace '\s*\(Admin\)\s*$', '').Trim()
        $adminCol = if ($item.RequiresAdmin) { "$($c.Amber)ADMIN$($c.Reset)" } else { '     ' }
        Write-Host ("  {0}{1,-22}{2}  {3}  {4}{5,-38}{2}  {6}{7}{2}" -f $c.Accent, $item.Id, $c.Reset, $adminCol, $c.Text, $cleanLabel, $c.Dim, $h.ModuleName)
    }
    Write-Host ''
}

$script:LastActionExitCode = 0

function Invoke-WumAction {
    param(
        [Parameter(Mandatory)]
        [hashtable]$Item,

        [switch]$NoPause,

        [switch]$DryRun,

        [switch]$Interactive
    )

    Write-WumLog -Level 'INFO' -Message ("Dispatching action Id=$($Item.Id) Type=$($Item.Type) NoPause=$NoPause DryRun=$DryRun")
    $script:LastActionExitCode = 0

    $prevNoPause = $env:WUM_NO_PAUSE
    $prevDryRun  = $env:WUM_DRY_RUN
    if ($NoPause) { $env:WUM_NO_PAUSE = '1' }
    if ($DryRun)  { $env:WUM_DRY_RUN  = '1' }

    try {
        switch ($Item.Type) {
            'Batch' {
                $scriptPath = Join-Path $ScriptsDir $Item.Script
                if (-not (Test-Path -LiteralPath $scriptPath)) {
                    Write-WumLog -Level 'ERROR' -Message "Script missing: $scriptPath"
                    throw "Utility script not found: $scriptPath"
                }
                $global:LASTEXITCODE = 0
                & $scriptPath
                $script:LastActionExitCode = if ($null -ne $LASTEXITCODE) { [int]$LASTEXITCODE } else { 0 }
                Write-WumLog -Level 'INFO' -Message "Completed Batch action $($Item.Id) with exit code $($script:LastActionExitCode)"
            }
            'PowerShell' {
                $scriptPath = Join-Path $ScriptsDir $Item.Script
                if (-not (Test-Path -LiteralPath $scriptPath)) {
                    Write-WumLog -Level 'ERROR' -Message "PowerShell script missing: $scriptPath"
                    throw "Utility script not found: $scriptPath"
                }
                $actionArg = if ($Item.ContainsKey('Action')) { $Item.Action } else { $Item.Id }

                if ($Item.RequiresAdmin -and -not $DryRun -and -not (Test-IsAdmin)) {
                    Write-Host '  Requesting Administrator privileges via UAC...' -ForegroundColor DarkGray
                    $argList = @(
                        '-NoProfile', '-ExecutionPolicy', 'Bypass',
                        '-File', ('"' + $scriptPath + '"'),
                        '-Action', $actionArg
                    )
                    if ($NoPause) { $argList += '-NoPause' }
                    try {
                        $proc = Start-Process -FilePath (Get-Process -Id $PID).Path -ArgumentList $argList -Verb RunAs -Wait -PassThru -ErrorAction Stop
                        $script:LastActionExitCode = [int]$proc.ExitCode
                    }
                    catch {
                        Write-Host '  [CANCELLED] Administrator elevation was declined or failed.' -ForegroundColor Yellow
                        $script:LastActionExitCode = 1
                    }
                }
                else {
                    $global:LASTEXITCODE = 0
                    & $scriptPath -Action $actionArg -DryRun:$DryRun -NoPause:$NoPause
                    $script:LastActionExitCode = if ($null -ne $LASTEXITCODE) { [int]$LASTEXITCODE } else { 0 }
                }
                Write-WumLog -Level 'INFO' -Message "Completed PowerShell action $($Item.Id) with exit code $($script:LastActionExitCode)"
            }
            'NativeExe' {
                if ($DryRun) {
                    $argStr = if ($Item.Args.Count -gt 0) { ' ' + ($Item.Args -join ' ') } else { '' }
                    Write-Host "[DRY-RUN] Would launch native tool: $($Item.Exe)$argStr" -ForegroundColor Yellow
                    $script:LastActionExitCode = 0
                }
                else {
                    if ($Item.Args.Count -gt 0) {
                        Start-Process -FilePath $Item.Exe -ArgumentList $Item.Args
                    }
                    else {
                        Start-Process -FilePath $Item.Exe
                    }
                    $script:LastActionExitCode = 0
                }
                Write-WumLog -Level 'INFO' -Message "Launched NativeExe $($Item.Exe) (DryRun=$DryRun)"
            }
            default {
                throw "Unsupported action type: $($Item.Type)"
            }
        }
    }
    finally {
        if ($null -eq $prevNoPause) {
            Remove-Item Env:\WUM_NO_PAUSE -ErrorAction SilentlyContinue
        }
        else {
            $env:WUM_NO_PAUSE = $prevNoPause
        }
        if ($null -eq $prevDryRun) {
            Remove-Item Env:\WUM_DRY_RUN -ErrorAction SilentlyContinue
        }
        else {
            $env:WUM_DRY_RUN = $prevDryRun
        }
    }
}

# ============================================================================
# CLI Flag Parsing (Headless / Direct Dispatch - skips interactive menu)
# ============================================================================
$script:EnableLog     = $false
$script:CustomLogPath = ''
$script:DryRun        = $false
$mode                 = $null
$targetId             = $null
$searchQuery          = ''
$noPause              = $false

if ($CliArgs.Count -gt 0) {
    for ($i = 0; $i -lt $CliArgs.Count; $i++) {
        $arg = $CliArgs[$i]
        switch -Regex ($arg) {
            '^(--help|-h|/\?|-help)$' {
                Show-CliHelp
                exit 0
            }
            '^(--list|-l|-list)$' {
                $mode = 'list'
            }
            '^(--search|-s|--find|-search)$' {
                if (($i + 1) -ge $CliArgs.Count) {
                    [Console]::Error.WriteLine("[ERROR] Missing <query> after $arg. Example: --search disk")
                    exit 2
                }
                $mode = 'search'
                $searchQuery = $CliArgs[++$i]
            }
            '^(--run|-r|-run|-action)$' {
                if (($i + 1) -ge $CliArgs.Count) {
                    [Console]::Error.WriteLine("[ERROR] Missing <action-id> after $arg. Run with --list to see valid action IDs.")
                    exit 2
                }
                $mode = 'run'
                $targetId = $CliArgs[++$i]
            }
            '^(--no-pause|-nopause)$' {
                $noPause = $true
            }
            '^(--dry-run|-dryrun|--what-if|-whatif)$' {
                $script:DryRun = $true
            }
            '^(--log|-log)$' {
                $script:EnableLog = $true
                if ((($i + 1) -lt $CliArgs.Count) -and (-not $CliArgs[$i + 1].StartsWith('-'))) {
                    $script:CustomLogPath = $CliArgs[++$i]
                }
            }
            default {
                [Console]::Error.WriteLine("[ERROR] Unknown argument: '$arg'. Run with --help for usage.")
                exit 2
            }
        }
    }
}

if ($script:EnableLog) {
    [void](Initialize-WumLogger -BaseDir $BaseDir -CustomLogPath $script:CustomLogPath)
    Write-WumLog -Level 'DEBUG' -Message ("Args: " + ($CliArgs -join ' '))
}

if ($null -ne $mode) {
    $exitCode = 0
    try {
        switch ($mode) {
            'list' {
                Show-ActionList
                $exitCode = 0
            }
            'search' {
                Show-SearchResultsCli -Query $searchQuery
                $exitCode = 0
            }
            'run' {
                $item = Find-WumAction -ActionId $targetId
                if (-not $item) {
                    Write-WumLog -Level 'ERROR' -Message "Unknown action ID: $targetId"
                    [Console]::Error.WriteLine("[ERROR] Unknown action ID: '$targetId'. Run 'WindowsUtilitiesMenu.bat --list' to view valid IDs.")
                    $exitCode = 2
                }
                else {
                    Invoke-WumAction -Item $item -NoPause:$noPause -DryRun:$script:DryRun
                    $exitCode = $script:LastActionExitCode
                }
            }
        }
    }
    finally {
        Close-WumLogger -ExitCode $exitCode
    }
    exit $exitCode
}

# ============================================================================
# Interactive TUI Menu (Compact, Flicker-Free Keyboard + Hotkey + '/' Search)
# ============================================================================
$Modules            = Get-WumCatalog
$script:TotalTools  = ($Modules | ForEach-Object { $_.Items.Count } | Measure-Object -Sum).Sum
$script:IsAdminNow  = Test-IsAdmin
$script:PsShortVer  = "PS $($PSVersionTable.PSVersion.Major).$($PSVersionTable.PSVersion.Minor)"
$script:StatusToast = ''
$script:StatusKind  = 'info' # info | ok | warn | err
$script:CanReadKey  = $true
try {
    if ([Console]::IsInputRedirected -or [Console]::IsOutputRedirected) {
        $script:CanReadKey = $false
    }
}
catch {
    $script:CanReadKey = $false
}

function Set-UiStatus {
    param(
        [string]$Message,
        [ValidateSet('info', 'ok', 'warn', 'err')]
        [string]$Kind = 'info'
    )
    $script:StatusToast = $Message
    $script:StatusKind  = $Kind
}

function Toggle-LiveLog {
    if (-not $script:EnableLog) {
        $logPath = Initialize-WumLogger -BaseDir $BaseDir -CustomLogPath $script:CustomLogPath
        $script:EnableLog = $true
        $leaf = Split-Path -Path $logPath -Leaf
        Set-UiStatus -Message "Diagnostic log ON ($leaf)" -Kind 'ok'
    }
    else {
        Close-WumLogger -ExitCode 0
        $script:EnableLog = $false
        Set-UiStatus -Message 'Diagnostic log OFF' -Kind 'info'
    }
}

function Toggle-LiveDryRun {
    $script:DryRun = -not $script:DryRun
    if ($script:DryRun) {
        Set-UiStatus -Message 'Dry-Run ON (preview mode, zero system changes)' -Kind 'warn'
    }
    else {
        Set-UiStatus -Message 'Dry-Run OFF (live execution mode)' -Kind 'info'
    }
}

function Build-HeaderBlock {
    param(
        [System.Text.StringBuilder]$Sb,
        [string]$Subtitle,
        [int]$Width
    )

    $c = $script:C
    $inner = $Width - 2
    $hbar  = ([string][char]0x2500) * $inner

    $pillsPlain  = [System.Collections.Generic.List[string]]::new()
    $pillsStyled = [System.Collections.Generic.List[string]]::new()

    $pillsPlain.Add($script:PsShortVer)
    $pillsStyled.Add("$($c.Muted)$($script:PsShortVer)$($c.Reset)")

    if ($script:IsAdminNow) {
        $pillsPlain.Add('ADMIN')
        $pillsStyled.Add("$($c.AmberB)ADMIN$($c.Reset)")
    }
    else {
        $pillsPlain.Add('STANDARD')
        $pillsStyled.Add("$($c.Dim)STANDARD$($c.Reset)")
    }

    if ($script:DryRun) {
        $pillsPlain.Add('DRY-RUN')
        $pillsStyled.Add("$($c.AmberB)DRY-RUN$($c.Reset)")
    }
    if ($script:EnableLog) {
        $pillsPlain.Add('LOG')
        $pillsStyled.Add("$($c.Accent)LOG$($c.Reset)")
    }

    $dotPlain    = ' ' + [char]0x00B7 + ' '
    $dotStyled   = "$($c.Border)$dotPlain$($c.Reset)"
    $rightPlain  = $pillsPlain -join $dotPlain
    $rightStyled = $pillsStyled -join $dotStyled

    $brandPlain = ([char]0x25C6) + ' Windows Utilities'
    $sepPlain   = ' ' + ([char]0x203A) + ' '
    $maxSub     = [Math]::Max(8, $inner - 2 - $brandPlain.Length - $sepPlain.Length - $rightPlain.Length - 2)
    $subClip    = Format-Truncate -Text $Subtitle -MaxLen $maxSub
    $leftPlain  = $brandPlain + $sepPlain + $subClip
    $gap        = [Math]::Max(1, $inner - 2 - $leftPlain.Length - $rightPlain.Length)

    $leftStyled = "$($c.AccentB)$([char]0x25C6) Windows Utilities$($c.Reset)$($c.Border)$sepPlain$($c.Reset)$($c.Bright)$subClip$($c.Reset)"

    [void]$Sb.AppendLine((" {0}{1}{2}{3}{4}{5}" -f $c.Border, [char]0x256D, $hbar, [char]0x256E, $c.Reset, $c.ClearLn))
    [void]$Sb.AppendLine((" {0}{1}{2} {3}{4}{5} {0}{1}{2}{6}" -f $c.Border, [char]0x2502, $c.Reset, $leftStyled, (' ' * $gap), $rightStyled, $c.ClearLn))
    [void]$Sb.AppendLine((" {0}{1}{2}{3}{4}{5}" -f $c.Border, [char]0x2570, $hbar, [char]0x256F, $c.Reset, $c.ClearLn))
    [void]$Sb.AppendLine($c.ClearLn)
}

function Build-FooterBlock {
    param(
        [System.Text.StringBuilder]$Sb,
        [string]$HintPlain,
        [int]$Width
    )

    $c = $script:C
    $rule = ([string][char]0x2500) * $Width

    [void]$Sb.AppendLine($c.ClearLn)
    if (-not [string]::IsNullOrWhiteSpace($script:StatusToast)) {
        $badge = switch ($script:StatusKind) {
            'ok'    { "$($c.Green)$([char]0x2713)$($c.Reset)" }
            'warn'  { "$($c.Amber)$([char]0x25CF)$($c.Reset)" }
            'err'   { "$($c.Red)$([char]0x2717)$($c.Reset)" }
            default { "$($c.Accent)$([char]0x2022)$($c.Reset)" }
        }
        $msg = Format-Truncate -Text $script:StatusToast -MaxLen ($Width - 4)
        [void]$Sb.AppendLine(("  {0} {1}{2}{3}{4}" -f $badge, $c.Text, $msg, $c.Reset, $c.ClearLn))
    }
    [void]$Sb.AppendLine((" {0}{1}{2}{3}" -f $c.Border, $rule, $c.Reset, $c.ClearLn))

    $hintClip = Format-Truncate -Text $HintPlain -MaxLen ($Width - 2)
    [void]$Sb.AppendLine(("  {0}{1}{2}{3}" -f $c.Muted, $hintClip, $c.Reset, $c.ClearLn))
}

function Clear-UiScreen {
    if (-not $script:CanReadKey) { return }
    try {
        if ($script:UseAnsi) {
            [Console]::Write($script:C.ClrAll)
        }
        else {
            Clear-Host
        }
    }
    catch {
        # Ignore console clear errors in redirected/non-TTY hosts
    }
}

function Write-Frame {
    param(
        [System.Text.StringBuilder]$Sb,
        [switch]$FullClear
    )
    if ($script:CanReadKey -and $script:UseAnsi) {
        try {
            if ($FullClear) {
                [Console]::Write($script:C.ClrAll)
            }
            else {
                [Console]::SetCursorPosition(0, 0)
            }
        }
        catch {
            # Ignore cursor positioning failures
        }
        [Console]::Write($Sb.ToString())
        [Console]::Write($script:C.ClearDn)
    }
    else {
        Clear-UiScreen
        [Console]::Write($Sb.ToString())
    }
}

function Render-MainMenu {
    param(
        [int]$SelectedIndex,
        [switch]$FullClear
    )

    $c    = $script:C
    $w    = Get-UiWidth
    $sb   = [System.Text.StringBuilder]::new(2048)
    $vbar = [char]0x2502
    $ptr  = [char]0x25B8

    Build-HeaderBlock -Sb $sb -Subtitle "Main Menu ($($script:TotalTools) tools)" -Width $w

    $nameWidth = 19
    $cntWidth  = 7
    # Highlight bar width = 1(ptr)+1+3(key)+1+19(name)+1+7(cnt)+1+1(vbar)+1+descWidth+1 = 37 + descWidth == $w
    $descWidth = [Math]::Max(18, $w - 37)

    for ($i = 0; $i -lt $Modules.Count; $i++) {
        $mod     = $Modules[$i]
        $isSel   = ($i -eq $SelectedIndex)
        $namePad = (Format-Truncate -Text $mod.Name -MaxLen $nameWidth).PadRight($nameWidth)
        $cntStr  = ("{0} tools" -f $mod.Items.Count).PadLeft($cntWidth)
        $descStr = (Format-Truncate -Text $mod.Description -MaxLen $descWidth).PadRight($descWidth)

        if ($isSel) {
            $line = " {0}{1}{2} [{3}] {4}{5} {6}{7}{8} {9}{10} {7}{11} {12}{13}" -f `
                $c.SelBg, $c.AccentB, $ptr, $mod.MenuKey, $c.Bright, $namePad, `
                $c.Norm, $c.Text, $cntStr, $c.Border, $vbar, $descStr, $c.Reset, $c.ClearLn
        }
        else {
            $line = "   {0}[{1}]{2} {3}{4}{2} {5}{6}{2} {7}{8}{2} {5}{9}{2} {10}" -f `
                $c.Accent, $mod.MenuKey, $c.Reset, $c.Text, $namePad, `
                $c.Muted, $cntStr, $c.Border, $vbar, $descStr, $c.ClearLn
        }
        [void]$sb.AppendLine($line)
    }

    $maxKey = $Modules[$Modules.Count - 1].MenuKey
    $dot    = [char]0x00B7
    $hint   = "$([char]0x2191)/$([char]0x2193) Move $dot Enter Open $dot 1-$maxKey Jump $dot / Search $dot D Dry-Run $dot L Log $dot Q Quit"
    Build-FooterBlock -Sb $sb -HintPlain $hint -Width $w

    Write-Frame -Sb $sb -FullClear:$FullClear
}

function Render-CategoryMenu {
    param(
        [hashtable]$Module,
        [int]$SelectedIndex,
        [switch]$FullClear
    )

    $c   = $script:C
    $w   = Get-UiWidth
    $sb  = [System.Text.StringBuilder]::new(2048)
    $ptr = [char]0x25B8

    Build-HeaderBlock -Sb $sb -Subtitle $Module.Name -Width $w

    $idWidth    = 20
    # Highlight bar width = 1(ptr)+1+3(key)+1+labelWidth+1+5(badge)+1+20(id)+1 = 34 + labelWidth == $w
    $labelWidth = [Math]::Max(20, $w - 34)

    for ($i = 0; $i -lt $Module.Items.Count; $i++) {
        $item       = $Module.Items[$i]
        $isSel      = ($i -eq $SelectedIndex)
        $cleanLabel = ($item.Label -replace '\s*\(Admin\)\s*$', '').Trim()
        $labelPad   = (Format-Truncate -Text $cleanLabel -MaxLen $labelWidth).PadRight($labelWidth)
        $idPad      = (Format-Truncate -Text $item.Id -MaxLen $idWidth).PadLeft($idWidth)

        if ($isSel) {
            $badgeStyled = if ($item.RequiresAdmin) { "$($c.AmberB)ADMIN$($c.Norm)" } else { '     ' }
            $line = " {0}{1}{2} [{3}] {4}{5} {6} {7}{8}{9} {10}{11}" -f `
                $c.SelBg, $c.AccentB, $ptr, $item.MenuKey, $c.Bright, $labelPad, `
                $badgeStyled, $c.Norm, $c.Muted, $idPad, $c.Reset, $c.ClearLn
        }
        else {
            $badgeStyled = if ($item.RequiresAdmin) { "$($c.Amber)ADMIN$($c.Reset)" } else { '     ' }
            $line = "   {0}[{1}]{2} {3}{4}{2} {5} {6}{7}{2} {8}" -f `
                $c.Accent, $item.MenuKey, $c.Reset, $c.Text, $labelPad, `
                $badgeStyled, $c.Dim, $idPad, $c.ClearLn
        }
        [void]$sb.AppendLine($line)
    }

    $maxKey = $Module.Items[$Module.Items.Count - 1].MenuKey
    $dot    = [char]0x00B7
    $hint   = "$([char]0x2191)/$([char]0x2193) Move $dot Enter Run $dot 1-$maxKey Jump $dot / Search $dot B/Esc Back $dot D Dry-Run $dot Q Quit"
    Build-FooterBlock -Sb $sb -HintPlain $hint -Width $w

    Write-Frame -Sb $sb -FullClear:$FullClear
}

function Render-SearchOverlay {
    param(
        [string]$Query,
        [array]$Matches,
        [int]$SelectedIndex,
        [switch]$FullClear
    )

    $c   = $script:C
    $w   = Get-UiWidth
    $sb  = [System.Text.StringBuilder]::new(2048)
    $ptr = [char]0x25B8

    Build-HeaderBlock -Sb $sb -Subtitle "Search ($($Matches.Count)/$($script:TotalTools))" -Width $w

    $queryDisp = Format-Truncate -Text $Query -MaxLen ($w - 22)
    [void]$sb.AppendLine(("  {0}/{1} {2}{3}{4}_{5}{6}" -f $c.AccentB, $c.Reset, $c.Bright, $queryDisp, $c.Accent, $c.Reset, $c.ClearLn))
    [void]$sb.AppendLine($c.ClearLn)

    $maxShow = 10
    if ($Matches.Count -eq 0) {
        [void]$sb.AppendLine(("   {0}No tools match '{1}'. Press Backspace to edit or Esc to return.{2}{3}" -f $c.Muted, $Query, $c.Reset, $c.ClearLn))
    }
    else {
        $start = 0
        if ($SelectedIndex -ge $maxShow) {
            $start = $SelectedIndex - $maxShow + 1
        }
        $end = [Math]::Min($Matches.Count - 1, $start + $maxShow - 1)

        $idWidth    = 20
        $labelWidth = [Math]::Max(20, $w - 30)

        for ($i = $start; $i -le $end; $i++) {
            $item       = $Matches[$i].Item
            $isSel      = ($i -eq $SelectedIndex)
            $cleanLabel = ($item.Label -replace '\s*\(Admin\)\s*$', '').Trim()
            $labelPad   = (Format-Truncate -Text $cleanLabel -MaxLen $labelWidth).PadRight($labelWidth)
            $idPad      = (Format-Truncate -Text $item.Id -MaxLen $idWidth).PadLeft($idWidth)

            if ($isSel) {
                $badgeStyled = if ($item.RequiresAdmin) { "$($c.AmberB)ADMIN$($c.Norm)" } else { '     ' }
                $line = " {0}{1}{2} {3}{4} {5} {6}{7}{8} {9}{10}" -f `
                    $c.SelBg, $c.AccentB, $ptr, $c.Bright, $labelPad, `
                    $badgeStyled, $c.Norm, $c.Muted, $idPad, $c.Reset, $c.ClearLn
            }
            else {
                $badgeStyled = if ($item.RequiresAdmin) { "$($c.Amber)ADMIN$($c.Reset)" } else { '     ' }
                $line = "   {0}{1}{2} {3} {4}{5}{2} {6}" -f `
                    $c.Text, $labelPad, $c.Reset, $badgeStyled, $c.Dim, $idPad, $c.ClearLn
            }
            [void]$sb.AppendLine($line)
        }

        if ($Matches.Count -gt $maxShow) {
            $showing = "{0}-{1} of {2}" -f ($start + 1), ($end + 1), $Matches.Count
            [void]$sb.AppendLine(("   {0}... showing {1} matches (keep typing or use arrows){2}{3}" -f $c.Dim, $showing, $c.Reset, $c.ClearLn))
        }
    }

    $dot  = [char]0x00B7
    $hint = "Type to filter  $dot  $([char]0x2191)/$([char]0x2193) Move  $dot  Enter Run  $dot  Backspace Delete  $dot  Esc Back"
    Build-FooterBlock -Sb $sb -HintPlain $hint -Width $w

    Write-Frame -Sb $sb -FullClear:$FullClear
}

function Show-SearchOverlay {
    $query = ''
    $idx   = 0
    $needsFullClear = $true

    if (-not $script:CanReadKey) {
        $q = (Read-Host '  Search keyword').Trim()
        Show-SearchResultsCli -Query $q
        return
    }

    while ($true) {
        $hits = @(Search-WumCatalog -Query $query)
        if ($idx -ge $hits.Count) { $idx = [Math]::Max(0, $hits.Count - 1) }

        Render-SearchOverlay -Query $query -Matches $hits -SelectedIndex $idx -FullClear:$needsFullClear
        $needsFullClear = $false

        $keyInfo = [Console]::ReadKey($true)
        switch ($keyInfo.Key) {
            'Escape'    { return }
            'UpArrow'   { if ($hits.Count -gt 0) { $idx = ($idx - 1 + $hits.Count) % $hits.Count }; continue }
            'DownArrow' { if ($hits.Count -gt 0) { $idx = ($idx + 1) % $hits.Count }; continue }
            'Backspace' {
                if ($query.Length -gt 0) {
                    $query = $query.Substring(0, $query.Length - 1)
                    $idx = 0
                }
                continue
            }
            'Enter' {
                if ($hits.Count -gt 0) {
                    Invoke-InteractiveAction -Item $hits[$idx].Item
                    $needsFullClear = $true
                }
                continue
            }
            default {
                $ch = $keyInfo.KeyChar
                if (-not [char]::IsControl($ch)) {
                    $query += $ch
                    $idx = 0
                }
            }
        }
    }
}

function Invoke-InteractiveAction {
    param([hashtable]$Item)

    $c = $script:C
    $cleanLabel = ($Item.Label -replace '\s*\(Admin\)\s*$', '').Trim()

    if ($script:CanReadKey) {
        try { [Console]::CursorVisible = $true } catch {}
    }

    # NativeExe & URI launchers in live mode launch immediately without clearing the terminal
    $instantLaunch = ($Item.Type -eq 'NativeExe') -or ($Item.Id -in @('storage-sense', 'security-center', 'hosts-open'))
    if ($instantLaunch -and -not $script:DryRun) {
        try {
            Invoke-WumAction -Item $Item -NoPause:$noPause -DryRun:$false -Interactive
            Set-UiStatus -Message "Launched $cleanLabel" -Kind 'ok'
        }
        catch {
            Write-WumLog -Level 'ERROR' -Message "Action '$($Item.Id)' threw: $($_.Exception.Message)"
            Set-UiStatus -Message "Failed to launch $($Item.Id): $($_.Exception.Message)" -Kind 'err'
        }
        if ($script:CanReadKey) {
            try { [Console]::CursorVisible = $false } catch {}
        }
        return
    }

    # Silent instant batch actions in live mode (e.g. clear-clipboard) don't need a screen flash
    if ($Item.Id -eq 'clear-clipboard' -and -not $script:DryRun) {
        try {
            Invoke-WumAction -Item $Item -NoPause:$true -DryRun:$false -Interactive
            Set-UiStatus -Message 'Clipboard cleared.' -Kind 'ok'
        }
        catch {
            Write-WumLog -Level 'ERROR' -Message "Action '$($Item.Id)' threw: $($_.Exception.Message)"
            Set-UiStatus -Message "Failed: $($_.Exception.Message)" -Kind 'err'
        }
        if ($script:CanReadKey) {
            try { [Console]::CursorVisible = $false } catch {}
        }
        return
    }

    Clear-UiScreen
    try {
        Invoke-WumAction -Item $Item -NoPause:$noPause -DryRun:$script:DryRun -Interactive
        if ($script:DryRun) {
            Write-Host ''
            Write-Host ("  {0}Dry-run completed (exit {1}). Press any key to return...{2}" -f $c.Muted, $script:LastActionExitCode, $c.Reset) -NoNewline
            if ($script:CanReadKey) { $null = [Console]::ReadKey($true) } else { Read-Host | Out-Null }
            Set-UiStatus -Message "Dry-run passed: $($Item.Id) (exit $($script:LastActionExitCode))" -Kind 'warn'
        }
        elseif ($noPause) {
            Write-Host ''
            Write-Host ("  {0}Completed (exit {1}). Press any key to return...{2}" -f $c.Muted, $script:LastActionExitCode, $c.Reset) -NoNewline
            if ($script:CanReadKey) { $null = [Console]::ReadKey($true) } else { Read-Host | Out-Null }
            Set-UiStatus -Message "Completed $($Item.Id) (exit $($script:LastActionExitCode))" -Kind $(if ($script:LastActionExitCode -eq 0) { 'ok' } else { 'warn' })
        }
        else {
            Set-UiStatus -Message "Completed $cleanLabel (exit $($script:LastActionExitCode))" -Kind $(if ($script:LastActionExitCode -eq 0) { 'ok' } else { 'warn' })
        }
    }
    catch {
        Write-Host ''
        Write-Host ("  {0}[ERROR] Action '{1}' failed: {2}{3}" -f $c.Red, $Item.Id, $_.Exception.Message, $c.Reset)
        Write-WumLog -Level 'ERROR' -Message "Action '$($Item.Id)' threw: $($_.Exception.Message)"
        Write-Host ("  {0}Press any key to return...{1}" -f $c.Muted, $c.Reset) -NoNewline
        if ($script:CanReadKey) { $null = [Console]::ReadKey($true) } else { Read-Host | Out-Null }
        Set-UiStatus -Message "Error in $($Item.Id): $($_.Exception.Message)" -Kind 'err'
    }
    finally {
        if ($script:CanReadKey) {
            try { [Console]::CursorVisible = $false } catch {}
        }
    }
}

function Show-CategoryMenu {
    param([hashtable]$Module)

    $idx = 0
    $needsFullClear = $true

    while ($true) {
        Render-CategoryMenu -Module $Module -SelectedIndex $idx -FullClear:$needsFullClear
        $needsFullClear = $false

        if (-not $script:CanReadKey) {
            $choice = (Read-Host '  Select option (or /=Search, B=Back, Q=Quit)').Trim()
            if ($choice -match '^[qQ]$') { return 'quit' }
            if ($choice -match '^[bB]$' -or $choice -eq '') { return 'back' }
            if ($choice -eq '/') { Show-SearchOverlay; $needsFullClear = $true; continue }
            if ($choice -match '^[dD]$') { Toggle-LiveDryRun; continue }
            if ($choice -match '^[lL]$') { Toggle-LiveLog; continue }
            $sel = $Module.Items | Where-Object { $_.MenuKey -ieq $choice } | Select-Object -First 1
            if ($sel) {
                Invoke-InteractiveAction -Item $sel
                $needsFullClear = $true
            }
            else {
                Set-UiStatus -Message "Unknown option: '$choice'" -Kind 'warn'
            }
            continue
        }

        $keyInfo = [Console]::ReadKey($true)
        $script:StatusToast = ''

        switch ($keyInfo.Key) {
            'UpArrow'    { $idx = ($idx - 1 + $Module.Items.Count) % $Module.Items.Count; continue }
            'DownArrow'  { $idx = ($idx + 1) % $Module.Items.Count; continue }
            'Home'       { $idx = 0; continue }
            'End'        { $idx = $Module.Items.Count - 1; continue }
            'Escape'     { return 'back' }
            'Backspace'  { return 'back' }
            'LeftArrow'  { return 'back' }
            'Enter' {
                Invoke-InteractiveAction -Item $Module.Items[$idx]
                $needsFullClear = $true
                continue
            }
            default {
                $ch = [string]$keyInfo.KeyChar
                if ($ch -eq 'k' -or $ch -eq 'K') { $idx = ($idx - 1 + $Module.Items.Count) % $Module.Items.Count; continue }
                if ($ch -eq 'j' -or $ch -eq 'J') { $idx = ($idx + 1) % $Module.Items.Count; continue }
                if ($ch -eq '/') { Show-SearchOverlay; $needsFullClear = $true; continue }
                if ($ch -eq 'b' -or $ch -eq 'B') { return 'back' }
                if ($ch -eq 'q' -or $ch -eq 'Q') { return 'quit' }
                if ($ch -eq 'd' -or $ch -eq 'D') { Toggle-LiveDryRun; continue }
                if ($ch -eq 'l' -or $ch -eq 'L') { Toggle-LiveLog; continue }

                for ($m = 0; $m -lt $Module.Items.Count; $m++) {
                    if ($Module.Items[$m].MenuKey -ieq $ch) {
                        $idx = $m
                        Invoke-InteractiveAction -Item $Module.Items[$m]
                        $needsFullClear = $true
                        break
                    }
                }
            }
        }
    }
}

try {
    if ($script:CanReadKey) {
        try {
            [Console]::Title = 'Windows Utilities Menu'
            [Console]::CursorVisible = $false
        }
        catch {}
    }

    $mainIdx = 0
    $needsFullClear = $true

    :mainLoop while ($true) {
        Render-MainMenu -SelectedIndex $mainIdx -FullClear:$needsFullClear
        $needsFullClear = $false

        if (-not $script:CanReadKey) {
            $inputChoice = (Read-Host '  Select module (or /=Search, D=Dry-Run, L=Log, Q=Quit)').Trim()
            if ($inputChoice -match '^[qQ]$' -or $inputChoice -eq '') { break mainLoop }
            if ($inputChoice -eq '/') { Show-SearchOverlay; $needsFullClear = $true; continue }
            if ($inputChoice -match '^[dD]$') { Toggle-LiveDryRun; continue }
            if ($inputChoice -match '^[lL]$') { Toggle-LiveLog; continue }
            $chosenMod = $Modules | Where-Object { $_.MenuKey -ieq $inputChoice } | Select-Object -First 1
            if ($chosenMod) {
                $res = Show-CategoryMenu -Module $chosenMod
                if ($res -eq 'quit') { break mainLoop }
                $needsFullClear = $true
            }
            else {
                Set-UiStatus -Message "Unknown module: '$inputChoice'" -Kind 'warn'
            }
            continue
        }

        $keyInfo = [Console]::ReadKey($true)
        $script:StatusToast = ''

        switch ($keyInfo.Key) {
            'UpArrow'   { $mainIdx = ($mainIdx - 1 + $Modules.Count) % $Modules.Count; continue }
            'DownArrow' { $mainIdx = ($mainIdx + 1) % $Modules.Count; continue }
            'Home'      { $mainIdx = 0; continue }
            'End'       { $mainIdx = $Modules.Count - 1; continue }
            'Escape'    { break mainLoop }
            'Enter' {
                $res = Show-CategoryMenu -Module $Modules[$mainIdx]
                if ($res -eq 'quit') { break mainLoop }
                $needsFullClear = $true
                continue
            }
            'RightArrow' {
                $res = Show-CategoryMenu -Module $Modules[$mainIdx]
                if ($res -eq 'quit') { break mainLoop }
                $needsFullClear = $true
                continue
            }
            default {
                $ch = [string]$keyInfo.KeyChar
                if ($ch -eq 'k' -or $ch -eq 'K') { $mainIdx = ($mainIdx - 1 + $Modules.Count) % $Modules.Count; continue }
                if ($ch -eq 'j' -or $ch -eq 'J') { $mainIdx = ($mainIdx + 1) % $Modules.Count; continue }
                if ($ch -eq '/') { Show-SearchOverlay; $needsFullClear = $true; continue }
                if ($ch -eq 'q' -or $ch -eq 'Q') { break mainLoop }
                if ($ch -eq 'd' -or $ch -eq 'D') { Toggle-LiveDryRun; continue }
                if ($ch -eq 'l' -or $ch -eq 'L') { Toggle-LiveLog; continue }

                for ($m = 0; $m -lt $Modules.Count; $m++) {
                    if ($Modules[$m].MenuKey -ieq $ch) {
                        $mainIdx = $m
                        $res = Show-CategoryMenu -Module $Modules[$m]
                        if ($res -eq 'quit') { break mainLoop }
                        $needsFullClear = $true
                        break
                    }
                }
            }
        }
    }
}
finally {
    if ($script:CanReadKey) {
        try {
            [Console]::CursorVisible = $true
            [Console]::WriteLine('')
        }
        catch {}
    }
    Close-WumLogger -ExitCode 0
}
