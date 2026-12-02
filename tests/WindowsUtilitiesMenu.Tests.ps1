#Requires -Version 7.0
<#
.SYNOPSIS
    Pester 5 unit and integration test suite for Windows Utilities Menu.
.DESCRIPTION
    Run locally with Pester 5:
      Invoke-Pester -Path .\tests\WindowsUtilitiesMenu.Tests.ps1 -Output Detailed
#>

BeforeAll {
    $script:RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
    $script:BatPath  = Join-Path $script:RepoRoot 'WindowsUtilitiesMenu.bat'

    . (Join-Path $script:RepoRoot 'scripts\catalog.ps1')
    . (Join-Path $script:RepoRoot 'scripts\logger.ps1')

    # Load configure-menu.ps1 helper functions without executing main flow
    $cfgText = Get-Content -LiteralPath (Join-Path $script:RepoRoot 'scripts\configure-menu.ps1') -Raw
    $helperCode = ($cfgText -split '# Main Configuration Flow')[0]
    $helperCode = $helperCode.Substring($helperCode.IndexOf('function ConvertTo-RegEscaped'))
    Invoke-Expression $helperCode
}

Describe 'PowerShell 7 Script Syntax' {
    It 'parses all .ps1 files in scripts\, extras\, and tests\ with 0 syntax errors' {
        $allPs1 = Get-ChildItem -Path $script:RepoRoot -Recurse -Filter '*.ps1' -File
        $allPs1.Count | Should -BeGreaterOrEqual 7
        foreach ($file in $allPs1) {
            $tokens = $null; $parseErrors = $null
            $null = [System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$tokens, [ref]$parseErrors)
            $parseErrors.Count | Should -Be 0 -Because "Syntax errors in $($file.FullName)"
        }
    }
}

Describe 'Modular Catalog & Pluggable Modules (scripts\catalog.ps1)' {
    It 'loads built-in modules plus pluggable 07_winget.ps1 and ignores _example.disabled.ps1' {
        $catalog = Get-WumCatalog
        $catalog.Count | Should -BeGreaterOrEqual 7
        ($catalog.RegSubKey) | Should -Contain '01_Repair'
        ($catalog.RegSubKey) | Should -Contain '06_Sysinternals'
        ($catalog.RegSubKey) | Should -Contain '07_WinGet'
        ($catalog.RegSubKey) | Should -Not -Contain '08_CustomTools'
    }

    It 'auto-discovers a drop-in custom module file placed in a custom ModulesDir' {
        $tmpMods = Join-Path ([System.IO.Path]::GetTempPath()) ("wum-pester-mods-" + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $tmpMods -Force | Out-Null
        try {
            @'
@{
    MenuKey = '9'; RegSubKey = '09_TestPlugin'; Name = 'Test Plugin'; Description = 'Test';
    Icon = '%SystemRoot%\System32\imageres.dll,-114'; SeparatorBefore = $false; Optional = $false;
    Items = @(
        @{ Id = 'test-plugin-action'; MenuKey = '1'; RegSubKey = '01_Test'; Label = 'Test Action';
           Type = 'NativeExe'; Exe = 'notepad.exe'; Args = @(); Icon = '%SystemRoot%\System32\notepad.exe,0';
           SeparatorBefore = $false; RequiresAdmin = $false }
    )
}
'@ | Set-Content -LiteralPath (Join-Path $tmpMods '09_test.ps1') -Encoding UTF8

            $catalog = Get-WumCatalog -ModulesDir $tmpMods
            ($catalog.RegSubKey) | Should -Contain '09_TestPlugin'
        }
        finally {
            Remove-Item -LiteralPath $tmpMods -Recurse -Force -ErrorAction SilentlyContinue
        }
    }

    It 'has unique action IDs and existing batch scripts for all Batch actions' {
        $catalog = Get-WumCatalog
        $seen = [System.Collections.Generic.HashSet[string]]::new()
        foreach ($mod in $catalog) {
            foreach ($item in $mod.Items) {
                $seen.Add($item.Id.ToLowerInvariant()) | Should -BeTrue -Because "Duplicate action ID: $($item.Id)"
                if ($item.Type -eq 'Batch') {
                    Test-Path -LiteralPath (Join-Path $script:RepoRoot ('scripts\' + $item.Script)) -PathType Leaf |
                        Should -BeTrue -Because "Missing script: $($item.Script)"
                }
            }
        }
    }

    It 'resolves actions by canonical ID and Sysinternals short alias' {
        (Find-WumAction -ActionId 'dism-repair').Script | Should -Be 'dism-repair.bat'
        (Find-WumAction -ActionId 'restart-start-menu').Script | Should -Be 'restart-start-menu.bat'
        (Find-WumAction -ActionId 'winget-list-upgrades').Script | Should -Be 'winget-list-upgrades.bat'
        (Find-WumAction -ActionId 'procexp').Id | Should -Be 'sys-procexp'
        (Find-WumAction -ActionId 'nonexistent-action') | Should -BeNullOrEmpty
    }
}

Describe 'Diagnostic Logger (scripts\logger.ps1)' {
    It 'writes SESSION START, log lines, and SESSION END to a custom log path' {
        $tmpLog = Join-Path ([System.IO.Path]::GetTempPath()) ("wum-log-" + [guid]::NewGuid().ToString('N') + '.log')
        try {
            $path = Initialize-WumLogger -BaseDir $script:RepoRoot -CustomLogPath $tmpLog
            $path | Should -Be $tmpLog
            Write-WumLog -Level 'INFO' -Message 'Test log entry'
            Close-WumLogger -ExitCode 0

            $text = Get-Content -LiteralPath $tmpLog -Raw
            $text | Should -Match 'SESSION START'
            $text | Should -Match '\[INFO\] Test log entry'
            $text | Should -Match 'SESSION END \| ExitCode=0'
        }
        finally {
            Remove-Item -LiteralPath $tmpLog -Force -ErrorAction SilentlyContinue
        }
    }

    It 'prunes daily logs older than RetentionDays' {
        $tmpBase = Join-Path ([System.IO.Path]::GetTempPath()) ("wum-log-prune-" + [guid]::NewGuid().ToString('N'))
        $logsDir = Join-Path $tmpBase 'logs'
        New-Item -ItemType Directory -Path $logsDir -Force | Out-Null
        try {
            $oldFile = Join-Path $logsDir 'windows-utilities-menu-2020-01-01.log'
            Set-Content -LiteralPath $oldFile -Value 'old'
            (Get-Item -LiteralPath $oldFile).LastWriteTime = (Get-Date).AddDays(-45)

            $newPath = Initialize-WumLogger -BaseDir $tmpBase -RetentionDays 30
            Close-WumLogger -ExitCode 0

            Test-Path -LiteralPath $oldFile | Should -BeFalse
            Test-Path -LiteralPath $newPath | Should -BeTrue
        }
        finally {
            Remove-Item -LiteralPath $tmpBase -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

Describe 'Unified CLI Dispatcher (WindowsUtilitiesMenu.bat)' {
    It 'returns exit 0 and usage text for --help' {
        $out = & cmd.exe /c "`"$($script:BatPath)`" --help"
        $LASTEXITCODE | Should -Be 0
        ($out -join "`n") | Should -Match '--scope <machine\|user>'
        ($out -join "`n") | Should -Match '--extended-only'
        ($out -join "`n") | Should -Match '--log'
    }

    It 'returns exit 0 and lists native, WinGet, and Sysinternals modules for --list' {
        $out = & cmd.exe /c "`"$($script:BatPath)`" --list"
        $LASTEXITCODE | Should -Be 0
        $text = $out -join "`n"
        $text | Should -Match 'dism-repair'
        $text | Should -Match 'restart-start-menu'
        $text | Should -Match 'winget-list-upgrades'
        $text | Should -Match 'sys-procexp'
    }

    It 'writes a diagnostic log file when --log <path> is combined with --list' {
        $tmpLog = Join-Path ([System.IO.Path]::GetTempPath()) ("wum-cli-log-" + [guid]::NewGuid().ToString('N') + '.log')
        try {
            $null = & cmd.exe /c "`"$($script:BatPath)`" --log `"$tmpLog`" --list"
            $LASTEXITCODE | Should -Be 0
            Test-Path -LiteralPath $tmpLog | Should -BeTrue
            (Get-Content -LiteralPath $tmpLog -Raw) | Should -Match 'SESSION END \| ExitCode=0'
        }
        finally {
            Remove-Item -LiteralPath $tmpLog -Force -ErrorAction SilentlyContinue
        }
    }

    It 'exits cleanly with code 2 on unknown --run, --sysinternals, or --scope values' {
        $null = & cmd.exe /c "`"$($script:BatPath)`" --run unknown-id 2>&1"
        $LASTEXITCODE | Should -Be 2

        $null = & cmd.exe /c "`"$($script:BatPath)`" --sysinternals unknown-tool 2>&1"
        $LASTEXITCODE | Should -Be 2

        $null = & cmd.exe /c "`"$($script:BatPath)`" --install-menu --scope invalid 2>&1"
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
            $se.Trim() | Should -Be '' -Because "Banner title '$title' must not leak stderr"
            $so | Should -Match ([regex]::Escape($title))
        }
    }

    It 'runs EVERY catalog action end-to-end in --dry-run --no-pause mode with exit 0, [DRY-RUN] output, and 0 stderr (zero system changes)' {
        $catalog = Get-WumCatalog
        $checked = 0
        foreach ($mod in $catalog) {
            foreach ($item in $mod.Items) {
                $checked++
                $flag = if ($item.Type -eq 'Sysinternals') { '--sysinternals' } else { '--run' }
                $argVal = if ($item.ContainsKey('ShortAlias')) { $item.ShortAlias } else { $item.Id }

                $psi = [System.Diagnostics.ProcessStartInfo]::new('cmd.exe')
                $psi.Arguments = "/c `"`"$($script:BatPath)`" $flag $argVal --dry-run --no-pause`""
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
        $checked | Should -BeGreaterOrEqual 37
    }

    It 'runs --install-menu --dry-run and --uninstall-menu --dry-run without modifying registry or files' {
        foreach ($cmdArgs in @(
            '--install-menu --scope machine --with-sysinternals --classic-menu --dry-run',
            '--install-menu --scope user --extended-only --dry-run',
            '--uninstall-menu --scope all --restore-win11-menu --dry-run'
        )) {
            $psi = [System.Diagnostics.ProcessStartInfo]::new('cmd.exe')
            $psi.Arguments = "/c `"`"$($script:BatPath)`" $cmdArgs`""
            $psi.UseShellExecute = $false
            $psi.RedirectStandardOutput = $true
            $psi.RedirectStandardError  = $true
            $p = [System.Diagnostics.Process]::Start($psi)
            $so = $p.StandardOutput.ReadToEnd()
            $se = $p.StandardError.ReadToEnd()
            $p.WaitForExit()

            $p.ExitCode | Should -Be 0 -Because "$cmdArgs must exit 0"
            $se.Trim()  | Should -Be '' -Because "$cmdArgs must emit 0 stderr"
            $so         | Should -Match '\[DRY-RUN\]'
        }
    }
}

Describe 'Registry Generators (Machine/HKLM, User/HKCU, ExtendedOnly, Sysinternals)' {
    It 'generates Machine (HKLM + %ProgramData%) core .reg with Extended removed by default' {
        $tmpReg = Join-Path ([System.IO.Path]::GetTempPath()) ("wum-core-hklm-" + [guid]::NewGuid().ToString('N') + '.reg')
        try {
            Build-CoreMenuReg -OutputPath $tmpReg -WindowsTerminalIcon '%SystemRoot%\System32\cmd.exe,0' -Scope Machine
            $text = Get-Content -LiteralPath $tmpReg -Raw
            $text | Should -Match '\[HKEY_LOCAL_MACHINE\\SOFTWARE\\Classes\\DesktopBackground\\Shell\\WindowsUtilities\]'
            $text | Should -Match '"Extended"=-'
            $text | Should -Match '%ProgramData%\\\\WindowsUtilitiesMenu\\\\WindowsUtilitiesMenu\.bat'
            $text | Should -Match '--run winget-list-upgrades'
        }
        finally {
            Remove-Item -LiteralPath $tmpReg -Force -ErrorAction SilentlyContinue
        }
    }

    It 'generates Per-User (HKCU + %LocalAppData%) core .reg with Extended="" when -ExtendedOnly is set' {
        $tmpReg = Join-Path ([System.IO.Path]::GetTempPath()) ("wum-core-hkcu-" + [guid]::NewGuid().ToString('N') + '.reg')
        try {
            Build-CoreMenuReg -OutputPath $tmpReg -WindowsTerminalIcon '%SystemRoot%\System32\cmd.exe,0' -Scope User -ExtendedOnly
            $text = Get-Content -LiteralPath $tmpReg -Raw
            $text | Should -Match '\[HKEY_CURRENT_USER\\Software\\Classes\\DesktopBackground\\Shell\\WindowsUtilities\]'
            $text | Should -Match '"Extended"=""'
            $text | Should -Match '%LocalAppData%\\\\WindowsUtilitiesMenu\\\\WindowsUtilitiesMenu\.bat'
        }
        finally {
            Remove-Item -LiteralPath $tmpReg -Force -ErrorAction SilentlyContinue
        }
    }

    It 'generates Sysinternals .reg for resolved executables and HKCU fallback mode' {
        $tmpReg  = Join-Path ([System.IO.Path]::GetTempPath()) ("wum-sys-" + [guid]::NewGuid().ToString('N') + '.reg')
        $fakeDir = Join-Path ([System.IO.Path]::GetTempPath()) ("wum-sys-bin-" + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $fakeDir -Force | Out-Null
        try {
            foreach ($exe in @('procexp64.exe','Autoruns64.exe','Procmon64.exe','tcpview64.exe','RAMMap64.exe','vmmap64.exe','DiskView.exe','Winobj64.exe','Dbgview.exe','ZoomIt64.exe')) {
                New-Item -ItemType File -Path (Join-Path $fakeDir $exe) -Force | Out-Null
            }
            $resolved = Build-SysinternalsReg -SysinternalsDir $fakeDir -OutputPath $tmpReg -Scope Machine
            $resolved | Should -Be 10

            $fallback = Build-SysinternalsReg -SysinternalsDir $null -OutputPath $tmpReg -Scope User
            $fallback | Should -Be 0
            $fbText = Get-Content -LiteralPath $tmpReg -Raw
            $fbText | Should -Match '\[HKEY_CURRENT_USER\\Software\\Classes\\DesktopBackground\\Shell\\WindowsUtilities\\shell\\06_Sysinternals\]'
            $fbText | Should -Match '%LocalAppData%\\\\WindowsUtilitiesMenu\\\\WindowsUtilitiesMenu\.bat.*--sysinternals procexp'
        }
        finally {
            Remove-Item -LiteralPath $tmpReg -Force -ErrorAction SilentlyContinue
            Remove-Item -LiteralPath $fakeDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

Describe 'Static Registry Templates & Line Endings' {
    It 'validates all static .reg files under registry\ and ensures CRLF endings for .bat/.reg' {
        $regFiles = Get-ChildItem -Path (Join-Path $script:RepoRoot 'registry') -Recurse -Filter '*.reg' -File
        $regFiles.Count | Should -BeGreaterOrEqual 9
        foreach ($reg in $regFiles) {
            $lines = Get-Content -LiteralPath $reg.FullName
            $lines[0] | Should -Be 'Windows Registry Editor Version 5.00'
            for ($i = 1; $i -lt $lines.Count; $i++) {
                $t = $lines[$i].Trim()
                if ($t -eq '' -or $t.StartsWith(';')) { continue }
                if ($t.StartsWith('[')) {
                    $t | Should -Match '^\[-?HKEY_(LOCAL_MACHINE|CURRENT_USER|CLASSES_ROOT)\\.+\]$'
                    continue
                }
                $t | Should -Match '^(@|"[^"]+")=(dword:[0-9a-fA-F]{8}|".*"|-)$'
            }
        }

        $lfBad = @(Get-ChildItem -Path $script:RepoRoot -Recurse -Include '*.bat','*.reg' -File | Where-Object {
            [System.IO.File]::ReadAllText($_.FullName) -match '(?<!\r)\n'
        })
        $lfBad.Count | Should -Be 0
    }
}
