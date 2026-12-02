#Requires -Version 7.0
<#
.SYNOPSIS
    Pester 5 unit and integration test suite for Windows Utilities Menu.
.DESCRIPTION
    100% dry-run safe - makes zero modifications to the host system, registry, or PATH.
    Run locally with Pester 5:
      Invoke-Pester -Path .\tests\WindowsUtilitiesMenu.Tests.ps1 -Output Detailed
#>

BeforeAll {
    $script:RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
    $script:BatPath  = Join-Path $script:RepoRoot 'WindowsUtilitiesMenu.bat'

    . (Join-Path $script:RepoRoot 'scripts\catalog.ps1')
    . (Join-Path $script:RepoRoot 'scripts\logger.ps1')
}

Describe 'PowerShell 7 Script Syntax & Line Endings' {
    It 'parses all .ps1 files in scripts\ and tests\ with 0 syntax errors' {
        $allPs1 = Get-ChildItem -Path $script:RepoRoot -Recurse -Filter '*.ps1' -File
        $allPs1.Count | Should -BeGreaterOrEqual 16
        foreach ($file in $allPs1) {
            $tokens = $null; $parseErrors = $null
            $null = [System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$tokens, [ref]$parseErrors)
            $parseErrors.Count | Should -Be 0 -Because "Syntax errors in $($file.FullName)"
        }
    }

    It 'ensures all .bat files use Windows CRLF line endings' {
        $lfBad = @(Get-ChildItem -Path $script:RepoRoot -Recurse -Filter '*.bat' -File | Where-Object {
            [System.IO.File]::ReadAllText($_.FullName) -match '(?<!\r)\n'
        })
        $lfBad.Count | Should -Be 0
    }
}

Describe 'Modular Catalog & Pluggable Modules (scripts\catalog.ps1)' {
    It 'loads 8 built-in native modules plus pluggable 09_winget.ps1 and ignores _example.disabled.ps1' {
        $catalog = Get-WumCatalog
        $catalog.Count | Should -BeGreaterOrEqual 9
        ($catalog.ModuleId) | Should -Contain 'repair'
        ($catalog.ModuleId) | Should -Contain 'shell-ui'
        ($catalog.ModuleId) | Should -Contain 'network'
        ($catalog.ModuleId) | Should -Contain 'storage'
        ($catalog.ModuleId) | Should -Contain 'diagnostics'
        ($catalog.ModuleId) | Should -Contain 'security'
        ($catalog.ModuleId) | Should -Contain 'admin-tools'
        ($catalog.ModuleId) | Should -Contain 'power-boot'
        ($catalog.ModuleId) | Should -Contain 'winget'
        ($catalog.ModuleId) | Should -Not -Contain 'custom-tools'
    }

    It 'auto-discovers a drop-in custom module file placed in a custom ModulesDir' {
        $tmpMods = Join-Path ([System.IO.Path]::GetTempPath()) ("wum-pester-mods-" + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $tmpMods -Force | Out-Null
        try {
            @'
@{
    MenuKey = '0'; ModuleId = 'test-plugin'; Name = 'Test Plugin'; Description = 'Test'; Optional = $false;
    Items = @(
        @{ Id = 'test-plugin-action'; MenuKey = '1'; Label = 'Test Action';
           Type = 'NativeExe'; Exe = 'notepad.exe'; Args = @(); RequiresAdmin = $false }
    )
}
'@ | Set-Content -LiteralPath (Join-Path $tmpMods '10_test.ps1') -Encoding UTF8

            $catalog = Get-WumCatalog -ModulesDir $tmpMods
            ($catalog.ModuleId) | Should -Contain 'test-plugin'
        }
        finally {
            Remove-Item -LiteralPath $tmpMods -Recurse -Force -ErrorAction SilentlyContinue
        }
    }

    It 'has unique action IDs and existing scripts for all Batch and PowerShell actions' {
        $catalog = Get-WumCatalog
        $seen = [System.Collections.Generic.HashSet[string]]::new()
        foreach ($mod in $catalog) {
            foreach ($item in $mod.Items) {
                $seen.Add($item.Id.ToLowerInvariant()) | Should -BeTrue -Because "Duplicate action ID: $($item.Id)"
                if ($item.Type -in @('Batch', 'PowerShell')) {
                    Test-Path -LiteralPath (Join-Path $script:RepoRoot ('scripts\' + $item.Script)) -PathType Leaf |
                        Should -BeTrue -Because "Missing script: $($item.Script)"
                }
            }
        }
    }

    It 'resolves actions by canonical ID and supports catalog search' {
        (Find-WumAction -ActionId 'dism-repair').Script | Should -Be 'dism-repair.bat'
        (Find-WumAction -ActionId 'sys-overview').Script | Should -Be 'ps\diagnostics.ps1'
        (Find-WumAction -ActionId 'defender-status').Script | Should -Be 'ps\security.ps1'
        (Find-WumAction -ActionId 'winget-info').Script | Should -Be 'ps\winget.ps1'
        (Find-WumAction -ActionId 'nonexistent-action') | Should -BeNullOrEmpty

        $dnsHits = @(Search-WumCatalog -Query 'dns')
        $dnsHits.Count | Should -BeGreaterOrEqual 3
    }
}

Describe 'Diagnostic Logger (scripts\logger.ps1)' {
    It 'writes SESSION START, log lines, and SESSION END and prunes stale daily logs' {
        $tmpBase = Join-Path ([System.IO.Path]::GetTempPath()) ("wum-log-prune-" + [guid]::NewGuid().ToString('N'))
        $logsDir = Join-Path $tmpBase 'logs'
        New-Item -ItemType Directory -Path $logsDir -Force | Out-Null
        try {
            $oldFile = Join-Path $logsDir 'windows-utilities-menu-2020-01-01.log'
            Set-Content -LiteralPath $oldFile -Value 'old'
            (Get-Item -LiteralPath $oldFile).LastWriteTime = (Get-Date).AddDays(-45)

            $newPath = Initialize-WumLogger -BaseDir $tmpBase -RetentionDays 30
            Write-WumLog -Level 'INFO' -Message 'Test log entry'
            Close-WumLogger -ExitCode 0

            Test-Path -LiteralPath $oldFile | Should -BeFalse
            $text = Get-Content -LiteralPath $newPath -Raw
            $text | Should -Match 'SESSION START'
            $text | Should -Match '\[INFO\] Test log entry'
            $text | Should -Match 'SESSION END \| ExitCode=0'
        }
        finally {
            Remove-Item -LiteralPath $tmpBase -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

Describe 'Unified CLI Dispatcher & Full Dry-Run Coverage (WindowsUtilitiesMenu.bat)' {
    It 'returns exit 0 for --help, --list, and --search' {
        $helpOut = & cmd.exe /c "`"$($script:BatPath)`" --help"
        $LASTEXITCODE | Should -Be 0
        ($helpOut -join "`n") | Should -Match '--run'
        ($helpOut -join "`n") | Should -Match '--search'
        ($helpOut -join "`n") | Should -Match '--dry-run'

        $listOut = & cmd.exe /c "`"$($script:BatPath)`" --list"
        $LASTEXITCODE | Should -Be 0
        ($listOut -join "`n") | Should -Match 'dism-repair'
        ($listOut -join "`n") | Should -Match 'sys-overview'
        ($listOut -join "`n") | Should -Match 'defender-status'
        ($listOut -join "`n") | Should -Match 'winget-list-upgrades'

        $searchOut = & cmd.exe /c "`"$($script:BatPath)`" --search disk"
        $LASTEXITCODE | Should -Be 0
        ($searchOut -join "`n") | Should -Match 'disk-health'
    }

    It 'exits cleanly with code 2 on unknown --run action IDs' {
        $null = & cmd.exe /c "`"$($script:BatPath)`" --run unknown-id 2>&1"
        $LASTEXITCODE | Should -Be 2
    }

    It 'executes _common.bat banner titles containing & and () with 0 stderr' {
        $commonBat = Join-Path $script:RepoRoot 'scripts\_common.bat'
        foreach ($title in @(
            'Refresh Windows 11 Icon & Thumbnail Cache',
            'Restart Start Menu & Search',
            'Restart File Explorer, Start Menu & Search (All Shell)',
            'Full System Repair (DISM RestoreHealth + SFC /scannow)'
        )) {
            $psi = [System.Diagnostics.ProcessStartInfo]::new('cmd.exe')
            $psi.Arguments = "/c `"`"$commonBat`" banner `"$title`"`""
            $psi.UseShellExecute = $false
            $psi.RedirectStandardOutput = $true
            $psi.RedirectStandardError  = $true
            $p = [System.Diagnostics.Process]::Start($psi)
            $so = $p.StandardOutput.ReadToEnd()
            $se = $p.StandardError.ReadToEnd()
            $p.WaitForExit()
            $p.ExitCode | Should -Be 0
            $se.Trim() | Should -Be ''
            $so | Should -Match ([regex]::Escape($title))
        }
    }

    It 'runs EVERY catalog action end-to-end in --dry-run --no-pause mode with exit 0 and 0 stderr (zero system changes)' {
        $catalog = Get-WumCatalog
        $checked = 0
        foreach ($mod in $catalog) {
            foreach ($item in $mod.Items) {
                $checked++
                $psi = [System.Diagnostics.ProcessStartInfo]::new('cmd.exe')
                $psi.Arguments = "/c `"`"$($script:BatPath)`" --run $($item.Id) --dry-run --no-pause`""
                $psi.UseShellExecute = $false
                $psi.RedirectStandardOutput = $true
                $psi.RedirectStandardError  = $true
                $p = [System.Diagnostics.Process]::Start($psi)
                $so = $p.StandardOutput.ReadToEnd()
                $se = $p.StandardError.ReadToEnd()
                $p.WaitForExit()

                $p.ExitCode | Should -Be 0 -Because "Dry-run for $($item.Id) must exit 0"
                $se.Trim()  | Should -Be '' -Because "Dry-run for $($item.Id) must emit 0 stderr"
                $so         | Should -Match '\[DRY-RUN\]' -Because "Dry-run for $($item.Id) must report [DRY-RUN]"
            }
        }
        $checked | Should -BeGreaterOrEqual 67
    }
}
