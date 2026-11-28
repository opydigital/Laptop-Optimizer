#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.0' }

BeforeAll {
    $script:RepoRoot = Split-Path -Parent $PSScriptRoot
    . (Join-Path $script:RepoRoot 'LaptopOptimizer.ps1')

    $script:TestRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("LaptopOptimizerTests_" + [guid]::NewGuid().ToString('N'))
    New-Item -Path $script:TestRoot -ItemType Directory -Force | Out-Null
}

AfterAll {
    if ($script:TestRoot -and (Test-Path $script:TestRoot)) {
        Remove-Item -Path $script:TestRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Describe 'Get-ExcludedProcesses' {
    It 'Returns built-in defaults when no exclusions file exists' {
        $ExclusionsFile = Join-Path $script:TestRoot 'missing.txt'
        $result = Get-ExcludedProcesses
        $result | Should -Contain 'dwm'
        $result | Should -Contain 'explorer'
        $result | Should -Contain 'vgc'
        $result | Should -Contain 'EasyAntiCheat'
        $result | Should -Contain 'ApplicationFrameHost'
    }

    It 'Has no duplicate entries' {
        $ExclusionsFile = Join-Path $script:TestRoot 'missing.txt'
        $result = @(Get-ExcludedProcesses)
        $result.Count | Should -Be (@($result | Select-Object -Unique)).Count
    }

    It 'Parses custom file: trims whitespace, skips comments and blank lines' {
        $file = Join-Path $script:TestRoot 'custom.txt'
        @(
            '# comment line',
            '  MyGame  ',
            '',
            '   ',
            'AnotherApp'
        ) | Set-Content -Path $file -Encoding UTF8
        $ExclusionsFile = $file
        $result = Get-ExcludedProcesses
        $result | Should -Contain 'MyGame'
        $result | Should -Contain 'AnotherApp'
        $result | Should -Not -Contain '# comment line'
        $result | Should -Not -Contain ''
    }

    It 'Deduplicates custom entries that overlap defaults' {
        $file = Join-Path $script:TestRoot 'dup.txt'
        @('dwm', 'dwm', 'MyGame') | Set-Content -Path $file -Encoding UTF8
        $ExclusionsFile = $file
        $result = @(Get-ExcludedProcesses)
        @($result | Where-Object { $_ -eq 'dwm' }).Count | Should -Be 1
    }
}

Describe 'Install state roundtrip' {
    BeforeEach {
        $InstallDir      = Join-Path $script:TestRoot 'install'
        $InstalledScript = Join-Path $InstallDir 'LaptopOptimizer.ps1'
        $StateFile       = Join-Path $InstallDir 'install_state.json'
        $BackupDir       = Join-Path $InstallDir 'backup_tweaks'
        $TaskName        = 'Opydigital_TestTask_NotRegistered'
        $LegacyTaskName  = 'Opydigital_TestLegacyTask_NotRegistered'
        New-Item -Path $InstallDir -ItemType Directory -Force | Out-Null
    }

    It 'Reports not installed when nothing exists' {
        $state = Get-InstallState
        $state.IsInstalled | Should -BeFalse
        $state.Profile | Should -Be 'Unknown'
    }

    It 'Save-InstallState persists profile and version readable by Get-InstallState' {
        Save-InstallState -ProfileName 'Gaming | Native On-Boot'
        $state = Get-InstallState
        $state.Profile | Should -Be 'Gaming | Native On-Boot'
        $state.Version | Should -Be $AppVersion
        $state.InstalledAt | Should -Not -BeNullOrEmpty
    }

    It 'Detects installation when the installed script exists' {
        Set-Content -Path $InstalledScript -Value '# dummy' -Encoding UTF8
        $state = Get-InstallState
        $state.IsInstalled | Should -BeTrue
    }
}

Describe 'Invoke-CheckedNative' {
    BeforeEach {
        $InstallDir = Join-Path $script:TestRoot 'logs'
        $LogFile    = Join-Path $InstallDir 'tweaks_log.txt'
    }

    It 'Returns true and logs nothing on success' {
        $ok = Invoke-CheckedNative 'cmd.exe' @('/c', 'exit 0') 'Test success'
        $ok | Should -BeTrue
        Test-Path $LogFile | Should -BeFalse
    }

    It 'Returns false and writes a FAIL log entry on nonzero exit code' {
        $ok = Invoke-CheckedNative 'cmd.exe' @('/c', 'exit 5') 'Test failure'
        $ok | Should -BeFalse
        Test-Path $LogFile | Should -BeTrue
        $log = Get-Content -Path $LogFile -Raw
        $log | Should -Match 'FAIL \| Test failure'
        $log | Should -Match 'ExitCode=5'
    }
}

Describe 'Get-HardwareProfile' {
    It 'Returns a usable hardware summary' {
        $hw = Get-HardwareProfile
        $hw.RAM | Should -BeGreaterOrEqual 1
        $hw.Disk | Should -BeIn @('SSD', 'HDD', 'Unspecified')
        $hw.Build | Should -BeGreaterOrEqual 1
        $hw.PSObject.Properties.Name | Should -Contain 'KERN'
        $hw.PSObject.Properties.Name | Should -Contain 'SSDOpt'
    }
}