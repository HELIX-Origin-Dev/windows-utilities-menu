<#
.SYNOPSIS
    Optional daily diagnostic logger for Windows Utilities Menu (PowerShell 7.x).
.DESCRIPTION
    Activated only when --log (or --log <path>) is supplied. Writes timestamped
    SESSION START / SESSION END entries to a local log file and prunes daily logs
    older than RetentionDays (default: 30).
#>

$script:WumLogEnabled = $false
$script:WumLogPath    = $null

function Initialize-WumLogger {
    [CmdletBinding()]
    param(
        [string]$BaseDir,
        [string]$CustomLogPath = '',
        [int]$RetentionDays = 30
    )

    if (-not [string]::IsNullOrWhiteSpace($CustomLogPath)) {
        $script:WumLogPath = $CustomLogPath
        $logDir = Split-Path -Path $CustomLogPath -Parent
    }
    else {
        $logDir = Join-Path $BaseDir 'logs'
        $stamp  = (Get-Date).ToString('yyyy-MM-dd')
        $script:WumLogPath = Join-Path $logDir "windows-utilities-menu-$stamp.log"
    }

    if ($logDir -and -not (Test-Path -LiteralPath $logDir)) {
        New-Item -ItemType Directory -Path $logDir -Force | Out-Null
    }

    # Prune rotated daily logs older than RetentionDays when using default logs\ directory
    if ([string]::IsNullOrWhiteSpace($CustomLogPath) -and (Test-Path -LiteralPath $logDir)) {
        $cutoff = (Get-Date).AddDays(-[Math]::Abs($RetentionDays))
        Get-ChildItem -LiteralPath $logDir -Filter 'windows-utilities-menu-*.log' -File -ErrorAction SilentlyContinue |
            Where-Object { $_.LastWriteTime -lt $cutoff } |
            Remove-Item -Force -ErrorAction SilentlyContinue
    }

    $script:WumLogEnabled = $true
    Write-WumLog -Level 'INFO' -Message ("SESSION START | PS=$($PSVersionTable.PSVersion) | BaseDir=$BaseDir")
    return $script:WumLogPath
}

function Write-WumLog {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Message,

        [ValidateSet('INFO', 'WARN', 'ERROR', 'DEBUG')]
        [string]$Level = 'INFO'
    )

    if (-not $script:WumLogEnabled -or [string]::IsNullOrWhiteSpace($script:WumLogPath)) {
        return
    }

    $ts = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss.fff')
    $line = "[$ts] [$Level] $Message"
    try {
        Add-Content -LiteralPath $script:WumLogPath -Value $line -Encoding UTF8
    }
    catch {
        # Never fail a utility action due to a log write issue
    }
}

function Close-WumLogger {
    [CmdletBinding()]
    param([int]$ExitCode = 0)

    if (-not $script:WumLogEnabled) {
        return
    }

    Write-WumLog -Level 'INFO' -Message "SESSION END | ExitCode=$ExitCode"
    $script:WumLogEnabled = $false
}
