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

Describe 'Context menu tweaks (classic menu + PowerShell/CMD here)' {
    BeforeEach {
        $script:ClassesRoot = Join-Path 'HKCU:\Software\Classes' ("OpyOptTest_" + [guid]::NewGuid().ToString('N'))
        $script:ShellBackup = Join-Path $script:TestRoot ("shell_" + [guid]::NewGuid().ToString('N'))
    }
    AfterEach {
        if ($script:ClassesRoot -and (Test-Path $script:ClassesRoot)) {
            Remove-Item -Path $script:ClassesRoot -Recurse -Force -ErrorAction SilentlyContinue
        }
        if ($script:ShellBackup -and (Test-Path $script:ShellBackup)) {
            Remove-Item -Path $script:ShellBackup -Recurse -Force -ErrorAction SilentlyContinue
        }
    }

    It 'Apply-ClassicContextMenu creates an empty InprocServer32 default value' {
        Apply-ClassicContextMenu -ClassesRoot $script:ClassesRoot
        $key = Join-Path $script:ClassesRoot 'CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32'
        Test-Path $key | Should -BeTrue
        (Get-ItemProperty -Path $key -Name '(default)').'(default)' | Should -Be ''
    }

    It 'Apply-ShellContextMenuEntries creates all four verbs in each location' {
        Apply-ShellContextMenuEntries -ClassesRoot $script:ClassesRoot -BackupPath $script:ShellBackup
        foreach ($sub in @('Directory\Background\shell', 'Directory\shell', 'Drive\shell')) {
            $shellKey = Join-Path $script:ClassesRoot $sub
            (Get-ItemProperty -Path (Join-Path $shellKey 'PowerShellHere') -Name '(default)').'(default)' | Should -Be 'Open PowerShell here'
            (Get-ItemProperty -Path (Join-Path $shellKey 'CMDHere') -Name '(default)').'(default)' | Should -Be 'Open CMD here'
            (Get-ItemProperty -Path (Join-Path $shellKey 'runas') -Name '(default)').'(default)' | Should -Be 'Open CMD as administrator'
            (Get-ItemProperty -Path (Join-Path $shellKey 'runas') -Name 'HasLUAShield' -ErrorAction SilentlyContinue).HasLUAShield | Should -Be ''
            (Get-ItemProperty -Path (Join-Path $shellKey 'runasPowerShell') -Name '(default)').'(default)' | Should -Be 'Open PowerShell as administrator'
            (Get-ItemProperty -Path (Join-Path $shellKey 'runasPowerShell') -Name 'HasLUAShield' -ErrorAction SilentlyContinue).HasLUAShield | Should -Be ''
            (Get-ItemProperty -Path (Join-Path $shellKey 'PowerShellHere\command') -Name '(default)').'(default)' | Should -Match 'powershell\.exe'
            (Get-ItemProperty -Path (Join-Path $shellKey 'CMDHere\command') -Name '(default)').'(default)' | Should -Match 'pushd'
            (Get-ItemProperty -Path (Join-Path $shellKey 'runasPowerShell\command') -Name '(default)').'(default)' | Should -Match 'Start-Process powershell\.exe -Verb RunAs'
        }
    }

    It 'Uses %V for the folder background and %1 for folder/drive verbs' {
        Apply-ShellContextMenuEntries -ClassesRoot $script:ClassesRoot -BackupPath $script:ShellBackup
        $bg = (Get-ItemProperty -Path (Join-Path $script:ClassesRoot 'Directory\Background\shell\CMDHere\command') -Name '(default)').'(default)'
        $bg | Should -Match '%V'
        $bgPsAdm = (Get-ItemProperty -Path (Join-Path $script:ClassesRoot 'Directory\Background\shell\runasPowerShell\command') -Name '(default)').'(default)'
        $bgPsAdm | Should -Match '%V'
        $dir = (Get-ItemProperty -Path (Join-Path $script:ClassesRoot 'Directory\shell\CMDHere\command') -Name '(default)').'(default)'
        $dir | Should -Match '%1'
        $dirPsAdm = (Get-ItemProperty -Path (Join-Path $script:ClassesRoot 'Directory\shell\runasPowerShell\command') -Name '(default)').'(default)'
        $dirPsAdm | Should -Match '%1'
    }

    It 'Writes a deletion sentinel when no runas verb pre-exists' {
        Apply-ShellContextMenuEntries -ClassesRoot $script:ClassesRoot -BackupPath $script:ShellBackup
        $sentinel = Join-Path $script:ShellBackup 'ShellRunas_Background.reg'
        Test-Path $sentinel | Should -BeTrue
        Get-Content -Path $sentinel -Raw | Should -Match '\[-HKCU\\.*\\Directory\\Background\\shell\\runas\]'
    }

    It 'Backs up a pre-existing runas verb instead of silently losing it' {
        $preKey = Join-Path $script:ClassesRoot 'Directory\Background\shell\runas'
        New-Item -Path $preKey -Force | Out-Null
        Set-ItemProperty -Path $preKey -Name '(default)' -Value 'My Existing Verb' -Type String
        Apply-ShellContextMenuEntries -ClassesRoot $script:ClassesRoot -BackupPath $script:ShellBackup
        $backup = Join-Path $script:ShellBackup 'ShellRunas_Background.reg'
        Test-Path $backup | Should -BeTrue
        Get-Content -Path $backup -Raw | Should -Match 'My Existing Verb'
        (Get-ItemProperty -Path $preKey -Name '(default)').'(default)' | Should -Be 'Open CMD as administrator'
    }

    It 'Does not overwrite the runas backup on a second apply' {
        Apply-ShellContextMenuEntries -ClassesRoot $script:ClassesRoot -BackupPath $script:ShellBackup
        Apply-ShellContextMenuEntries -ClassesRoot $script:ClassesRoot -BackupPath $script:ShellBackup
        $sentinel = Join-Path $script:ShellBackup 'ShellRunas_Background.reg'
        Get-Content -Path $sentinel -Raw | Should -Match '\[-HKCU\\.*\\runas\]'
    }
}

Describe 'Power setting query & Win32 UWP resolver' {
    It 'Get-PowerSettingValue reads AC and DC PROCTHROTTLEMAX values' {
        $ac = Get-PowerSettingValue 'SUB_PROCESSOR' 'PROCTHROTTLEMAX' 'AC'
        $dc = Get-PowerSettingValue 'SUB_PROCESSOR' 'PROCTHROTTLEMAX' 'DC'
        $ac | Should -BeGreaterOrEqual 5
        $ac | Should -BeLessOrEqual 100
        $dc | Should -BeGreaterOrEqual 5
        $dc | Should -BeLessOrEqual 100
    }

    It 'Initialize-Win32FocusType compiles and handles IntPtr::Zero safely' {
        Initialize-Win32FocusType
        [Win32Focus]::ResolveUwpChildPid([IntPtr]::Zero, 1234) | Should -Be 1234
    }
}

Describe 'Set-DirectXGlobalFlag' {
    It 'Sets flag cleanly when current value is empty or null' {
        Set-DirectXGlobalFlag -CurrentValue '' -FlagName 'SwapEffectUpgradeEnable' -FlagValue '1' | Should -Be 'SwapEffectUpgradeEnable=1;'
        Set-DirectXGlobalFlag -CurrentValue $null -FlagName 'SwapEffectUpgradeEnable' -FlagValue '1' | Should -Be 'SwapEffectUpgradeEnable=1;'
    }

    It 'Preserves unrelated DirectX global flags' {
        $res = Set-DirectXGlobalFlag -CurrentValue 'VRROptimizeEnable=1;' -FlagName 'SwapEffectUpgradeEnable' -FlagValue '1'
        $res | Should -Match 'VRROptimizeEnable=1'
        $res | Should -Match 'SwapEffectUpgradeEnable=1'
    }

    It 'Replaces an existing flag value without duplicating it' {
        $res = Set-DirectXGlobalFlag -CurrentValue 'SwapEffectUpgradeEnable=0;VRROptimizeEnable=1;' -FlagName 'SwapEffectUpgradeEnable' -FlagValue '1'
        $res | Should -Be 'VRROptimizeEnable=1;SwapEffectUpgradeEnable=1;'
    }
}