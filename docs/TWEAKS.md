# Technical Reference — Applied Tweaks

This document lists every system modification performed by `LaptopOptimizer.ps1`, the condition under which it runs, and how `-Revert` restores the original state.

---

## 1. Mandatory First-Run System Restore

Before any tweak is applied on the first run:

1. Checks `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore\RPSessionInterval` and `Win32_ShadowStorage` (OS-language independent).
2. If System Restore appears disabled (`RPSessionInterval`), enables it on `%SystemDrive%\` via `Enable-ComputerRestore`. A **10%** shadow storage quota is reserved via `vssadmin add shadowstorage` **only when no association exists** — an existing quota is never resized (shrinking could discard older restore points).
3. Temporarily sets `SystemRestorePointCreationFrequency = 0` (restored in a `finally` block) so Windows' 24-hour throttle does not silently skip creation.
4. Calls `Checkpoint-Computer -Description 'Opydigital - Laptop Optimizer' -RestorePointType 'MODIFY_SETTINGS'`.
5. Confirms via `Get-ComputerRestorePoint` that a higher `SequenceNumber` was created. If not, the script **aborts with exit code `1`**.
6. Writes `backup_tweaks/restore_point.ok` so future runs do not create duplicate restore points, and the scheduled `-PriorityLoop` task never interacts with System Restore at boot.

---

## 2. Base Tweaks (Always Applied)

| Target | Value | Purpose |
| :--- | :--- | :--- |
| `HKLM\SYSTEM\CurrentControlSet\Control\PriorityControl\Win32PrioritySeparation` | `38` (`0x26` DWORD) | Short, variable quantum with balanced foreground responsiveness. |
| `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\LargeSystemCache` | `0` (DWORD) | Prioritizes application memory over file-server system cache. |
| `HKCU\Control Panel\Desktop\MenuShowDelay` | `100` (SZ) | Reduces classic Win32 menu open delay from 400 ms to 100 ms. |
| `HKCU\Control Panel\Desktop\AutoEndTasks` | `1` (SZ) | Automatically closes unresponsive apps at shutdown/logoff. |
| `HKCU\Control Panel\Desktop\HungAppTimeout` | `4000` (SZ) | Marks unresponsive applications after 4 seconds. |
| `HKCU\Control Panel\Desktop\WaitToKillAppTimeout` | `5000` (SZ) | Waits up to 5 seconds before terminating apps during shutdown. |
| `HKLM\SYSTEM\CurrentControlSet\Control\WaitToKillServiceTimeout` | `3000` (SZ) | Reduces service shutdown wait timeout to 3 seconds. |
| `fsutil behavior set disablelastaccess` | `1` | Disables NTFS last-access timestamp writes to reduce disk metadata I/O. |
| `fsutil behavior set disable8dot3` | `1` | Disables 8.3 short-name creation on all volumes to reduce NTFS metadata overhead. Note: very old 16-bit installers that rely on short names may be affected (reversible). |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy\LetAppsRunInBackground` | `2` (DWORD) | Policy to restrict legacy background UWP apps. |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization\DODownloadMode` | `0` (DWORD) | Disables Windows Update P2P sharing (HTTP only, saves bandwidth and battery). |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SilentInstalledAppsEnabled` | `0` (DWORD) | Prevents silent installation of promoted apps. |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SystemPaneSuggestionsEnabled` | `0` (DWORD) | Disables Start/system pane suggestions. |
| Service `DiagTrack` | `disabled` + stopped | Disables Connected User Experiences and Telemetry service. |
| `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\DisableWpbtExecution` | `1` (DWORD) | Blocks OEM BIOS/UEFI bloatware injection via Windows Platform Binary Table (WPBT). |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\Device Metadata\PreventDeviceMetadataFromNetwork` | `1` (DWORD) | Prevents auto-installing vendor companion apps when connecting peripherals. |
| `HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags\AllFolders\Shell\FolderType` | `NotSpecified` (SZ) | Disables File Explorer automatic folder-type discovery for faster browsing. |
| `HKLM\SYSTEM\CurrentControlSet\Control\SvcHostSplitThresholdInKB` | `0x04000000` (64 GB) | Consolidates ~60–85 split `svchost.exe` processes into ~15–20 processes to reduce RAM, handles, and context switches. |
| `HKLM\SOFTWARE\Policies\Microsoft\Edge\BackgroundModeEnabled` & `StartupBoostEnabled` | `0` (DWORD) | Prevents Edge from staying resident in memory with background threads when closed (keeps Edge usable). |
| `HKCU\...\AppModel\SystemAppData\Microsoft.Copilot_*\CopilotAutoStart\State` | `1` (DWORD) | Disables Copilot auto-startup at logon while keeping the Copilot app installed for on-demand use. |
| Services `MapsBroker`, `RetailDemo`, `Fax`, `WalletService`, `DPS`, `PcaSvc`, `TrkWks`, `StiSvc`, `BITS`, `DusmSvc` | `demand` (manual) | Reduces idle background threads without breaking Bluetooth, printing, Windows Update, or Xbox. |
| Telemetry Scheduled Tasks (`CompatTelRunner`, `Consolidator`, `UsbCeip`, `DmClient`, etc.) | Disabled | Prevents background telemetry CPU/disk spikes during gaming or work. |
| `HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32` | `(Default)` = empty (SZ) | Restores the full classic (Windows 10-style) right-click context menu on Windows 11 — no "Show more options" step. Requires an Explorer or Windows restart to take effect. |
| `HKCU\Software\Classes\Directory\Background\shell` + `Directory\shell` + `Drive\shell` → verbs `PowerShellHere` / `CMDHere` / `runas` / `runasPowerShell` | Labels "Open PowerShell here" / "Open CMD here" / "Open CMD as administrator" / "Open PowerShell as administrator" | Adds PowerShell/CMD launch entries to folder/drive context menus (`runas` and `runasPowerShell` carry `HasLUAShield` for the UAC shield, with `runasPowerShell` appearing right below `runas`). Per-user (HKCU), impersonal verb names, `%V` for folder background and `%1` for folder/drive. A pre-existing `runas` verb is exported to `backup_tweaks/ShellRunas_<location>.reg` before the first apply (or a deletion sentinel is recorded when absent), so rollback restores third-party entries faithfully. |
| `HKLM\SYSTEM\CurrentControlSet\Control\FileSystem\LongPathsEnabled` | `1` (DWORD) | Enables Windows long paths (> 260 characters) for dev/work projects. |
| Temporary Files (`%TEMP%`, `%SystemRoot%\Temp`) | Cleaned on apply | Safely removes unlocked temporary files to reclaim SSD space. |

---

## 3. Conditional Tweaks

### RAM >= 8 GB
- `fsutil behavior set memoryusage 2` — increases the NTFS paged-pool memory cache for faster file operations. Restricted to `>= 8 GB` so low-RAM systems keep headroom for applications.

### RAM >= 16 GB (`KERN`)
- `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\DisablePagingExecutive = 1` (DWORD)
- Keeps kernel-mode drivers and executive code resident in physical RAM. Restricted to `>= 16 GB` so 8 GB Windows 11 systems retain headroom for user applications.

### RAM <= 4 GB (`FX` & `IDX`)
- `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects\VisualFXSetting = 3` (Custom)
- `HKCU\Control Panel\Desktop\DragFullWindows = 0`
- `HKCU\Control Panel\Desktop\WindowMetrics\MinAnimate = 0`
- `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarAnimations = 0`
- `HKCU\Control Panel\Desktop\FontSmoothing = 2` and `FontSmoothingType = 2` (preserves ClearType so fonts remain crisp)
- Service `WSearch` set to `demand` (manual) + stopped to avoid continuous background indexing on low-RAM systems.

### System Disk is SSD / NVMe (`SSDOpt`)
- Detected via `Get-PhysicalDisk` (`MediaType -eq 'SSD'`, `BusType -eq 'NVMe'`, or `SpindleSpeed -eq 0`).
- Service `SysMain` (Superfetch) set to `disabled` + stopped (kept enabled on HDDs where prefetching improves load times).
- `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize\StartupDelayInMSec = 0` (removes post-login startup app delay on SSDs).
- `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Power\HiberbootEnabled = 0` (disables Fast Startup on SSDs for clean kernel shutdowns while preserving normal Hibernation).
- `fsutil behavior set DisableDeleteNotify 0` (ensures SSD TRIM is active).

### Portable / Laptop Chassis (`TurboDC`)
- Detected via `Win32_SystemEnclosure.ChassisTypes` (`8, 9, 10, 11, 12, 14, 30, 31, 32`).
- Activates `SCHEME_BALANCED` and sets `PROCTHROTTLEMAX = 99` on **DC (battery)** only, disabling CPU Turbo Boost on battery to reduce heat, fan noise, and power draw while keeping 100% performance on AC power.
- Sets CPU Energy Performance Preference (`PERFEPP`) to **`20` on AC** (snappy work responsiveness) and **`65` on DC** (battery efficiency).
- `HKLM\SOFTWARE\Policies\Microsoft\Power\PowerSettings\f15576e8-98b7-4186-b944-eafa664402d9\DCSettingIndex = 0` (disables network connectivity during S0 Modern Standby on battery to prevent bag battery drain/overheating).

### Gaming Laptop Suite (`-Gaming` / Menu Option `[2]`)
- `HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\HwSchMode = 2` (enables Hardware-Accelerated GPU Scheduling / HAGS).
- `HKCU\Software\Microsoft\GameBar\AutoGameModeEnabled = 1` and `AllowAutoGameMode = 1` (ensures Windows Game Mode is enabled), `ShowStartupPanel = 0` (hides the Game Bar startup panel).
- `HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR\AppCaptureEnabled = 0`, `HKCU\System\GameConfigStore\GameDVR_Enabled = 0` and `HKLM\SOFTWARE\Policies\Microsoft\Windows\GameDVR\AllowGameDVR = 0` (disables background Game DVR recording / AppCapture without removing Game Bar).
- `HKCU\Software\Microsoft\DirectX\UserGpuPreferences\DirectXUserGlobalSettings` merges `SwapEffectUpgradeEnable=1` (enables DX10/11 windowed-game flip-model optimizations to reduce borderless input lag).
- `HKCU\Software\Microsoft\Multimedia\Audio\UserDuckingPreference = 3` (disables automatic communications volume ducking during calls/Discord).
- `netsh int tcp set global rss=enabled` (ensures Receive Side Scaling distributes network packet processing across CPU cores).
- `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender\Scan\AvgCPULoadFactor = 15` (caps Windows Defender background **scan** CPU usage at 15%; real-time protection stays fully active).
- `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile`:
  - `NetworkThrottlingIndex = 0xffffffff` (disables multimedia network packet throttling).
  - `SystemResponsiveness = 10` (reduces background reservation while keeping audio stable).
- `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games`:
  - `GPU Priority = 8`, `Priority = 6`, `Scheduling Category = High`, `SFIO Priority = High`.
- **AC-only Gaming Power Tuning**: `PROCTHROTTLEMAX = 100`, `PERFEPP = 0` (fastest clock ramp on AC), `CPMINCORES = 100` (disables CPU Core Parking on AC only to reduce micro-stutters), `SUB_PCIEXPRESS ASPM = 0`, and `SUB_USB USBSELECTIVESUSPEND = 0` (DC battery limits remain active).
- **Conditional NVIDIA telemetry disable** (only when an NVIDIA/GeForce/RTX/GTX dGPU is detected): `HKLM\SOFTWARE\NVIDIA Corporation\NvControlPanel2\Client\OptInOrOutPreference = 0` and `HKLM\SOFTWARE\NVIDIA Corporation\Global\FTS\EnableRID44231 / EnableRID64640 / EnableRID66610 = 0` (GPU power management is left untouched to preserve laptop battery life).
- **Wired Ethernet only**: `Set-NetAdapterAdvancedProperty` sets `*EEE = 0` and `EnableGreenEthernet = 0` on physical `802.3` adapters (excluding Wi-Fi/Wireless/Bluetooth) to reduce ping jitter; Wi-Fi power savings are preserved for battery life.
- Service `WSearch` set to `demand` (manual) + stopped to prevent indexing spikes during gameplay.
- AC (plugged-in) power tuning via `powercfg`:
  - `PROCTHROTTLEMAX = 100` (full Turbo Boost on AC; DC battery limit `99` preserved).
  - `SUB_PCIEXPRESS ASPM = 0` (disables PCIe Link State Power Management on AC to prevent dGPU micro-stutters).
  - `SUB_USB USBSELECTIVESUSPEND = 0` (disables USB Selective Suspend on AC for high-polling gaming mice/headsets).
- **Anti-Cheat Safe by Design**: VBS/HVCI (Memory Integrity), TPM, and `pagefile.sys` are intentionally left untouched so competitive titles (Riot Vanguard, FACEIT, EAC, BattlEye) continue working without issues.

---

## 4. Program Files Installation & Headless Logon Task (`Opydigital_LaptopOptimizer`)

- On first install, `LaptopOptimizer.ps1` copies itself to `%ProgramFiles%\Opydigital\LaptopOptimizer\LaptopOptimizer.ps1`.
- Backups (`backup_tweaks/`), installation metadata (`install_state.json`), logs (`tweaks_log.txt`), and exclusions (`priority_exclusions.txt`) are stored in `%ProgramFiles%\Opydigital\LaptopOptimizer\`.
- A single Scheduled Task named `Opydigital_LaptopOptimizer` is registered (`AtLogOn` for the current user, `LogonType Interactive`, `RunLevel Highest`, `conhost.exe --headless`, `MultipleInstances IgnoreNew`), avoiding any UAC prompt or taskbar window at logon:
  - **Profile `[2]` — Native On-Boot Only (Competitive Gamers)**: runs `-BootApply` once at logon to re-verify/re-apply native tweaks (registry, services, NTFS, context-menu entries, and battery power settings — in case Windows Updates or OEM utilities reset them), then exits immediately (`exit 0`). No background PowerShell process remains running.
  - **Profile `[1]` — Standard + Background Priority Loop**: runs `-BootApply -PriorityLoop`. After re-applying native tweaks, it polls `GetForegroundWindow()` every 2 seconds and boosts the active non-excluded process to `AboveNormal`, while **automatically pausing** whenever `SHQueryUserNotificationState` reports a fullscreen Direct3D app (`QUNS_BUSY` / `QUNS_RUNNING_D3D_FULL_SCREEN`) or an active kernel anti-cheat (`vgc`, `EasyAntiCheat`, `EasyAntiCheat_EOS`, `BEService`, `BEDaisy`, `FACEIT`, `EAAntiCheat`, `xhunter1`, `HoYoKProtect`) is detected.
- Switching between Profile `[1]` and `[2]` cleanly replaces the existing task.
- `-InstallTask` requires an existing installation (installed script + restore point marker + backups) and refuses to register the task otherwise. As a safety net, the `-BootApply` / `-PriorityLoop` entry point aborts without applying anything if the restore point marker or backup directory is missing.
- `-Update` refreshes the installed copy from a newer running script (SHA256 comparison), preserving the profile in `install_state.json`, backups, and the scheduled task. The hardware summary flags `Update Available` whenever the installed copy differs from the running script.

---

## 5. Interactive Windows 11 Debloat Wizard (`[3]` / `-Debloat`)

Based on [ChrisTitusTech/winutil](https://github.com/ChrisTitusTech/winutil). A submenu offers three profiles:

- **`[1]` Productivity Debloat (lightweight)** — the everyday profile: applies only items **1 (Telemetry), 3 (Location), 4 (Consumer Features), 6 (Bing Search & Start), 7 (Widgets) and 9 (AppX bloatware)**. Activity History, Copilot/AI, Edge policies, QoL UI tweaks and Mouse Acceleration are kept untouched to minimize productivity impact.
- **`[2]` Automatic Debloat** — applies all 10 safe tweaks below in one step.
- **`[3]` Custom Debloat** — step-by-step `[Y/N]` prompt across 11 items, including the optional Mouse Acceleration tweak.

> The **classic context menu** and **Open PowerShell/CMD Here entries** are *not* debloat toggles — they are base tweaks applied automatically by every optimization option (see [§2](#2-base-tweaks-always-applied)) and also refreshed whenever the Debloat wizard runs.

All modes run only after ensuring the mandatory first-run System Restore point and registry backups:

1. **Telemetry & Diagnostics**: `AllowTelemetry = 0`, `AdvertisingInfo\Enabled = 0`, `TailoredExperiencesWithDiagnosticDataEnabled = 0`, `OnlineSpeechPrivacy\HasAccepted = 0`, `Input\TIPC\Enabled = 0`, `RestrictImplicitInkCollection/TextCollection = 1`, `Start_TrackProgs = 0`, `NumberOfSIUFInPeriod = 0`, disables `DiagTrack` and `WerSvc`.
2. **Activity History**: `EnableActivityFeed = 0`, `PublishUserActivities = 0`, `UploadUserActivities = 0`.
3. **Location Tracking**: `ConsentStore\location = Deny`, `SensorPermissionState = 0`, `Maps\AutoUpdateEnabled = 0`, disables `lfsvc`.
4. **Windows Consumer Features**: `CloudContent\DisableWindowsConsumerFeatures = 1`.
5. **Windows Copilot & AI Features**: `WindowsCopilot\TurnOffWindowsCopilot = 1`, `WindowsAI\DisableAIDataAnalysis = 1`, `WindowsNotepad\DisableAIFeatures = 1`, `SettingsPageVisibility = hide:aicomponents`.
6. **Start Menu Bing Search & Recommendations**: `BingSearchEnabled = 0`, `DisableSearchBoxSuggestions = 1`, `HideRecommendedSection = 1`.
7. **Windows Widgets**: `Dsh\AllowNewsAndInterests = 0`, `TaskbarDa = 0`.
8. **Microsoft Edge Debloat** *(keeps Edge installed)*: disables Edge telemetry, Shopping Assistant, Rewards, Collections, First-Run Experience, and desktop shortcut creation via official `HKLM\SOFTWARE\Policies\Microsoft\Edge` policies.
9. **Remove Pre-Installed Bloatware (AppX)**: removes Clipchamp, Bing News/Weather/Search, Solitaire, People, GetHelp, Tips, FeedbackHub, PowerAutomateDesktop, and QuickAssist (preserves Store, Copilot / Microsoft 365 Copilot, Calculator, Photos, Terminal, Xbox & Gaming Services).
10. **Quality-of-Life UI Tweaks**: enables `End Task` on taskbar right-click (`TaskbarEndTask = 1`) and sets File Explorer to open to **This PC** (`LaunchTo = 1`) while unpinning Home & Gallery.
11. **Disable Mouse Acceleration** *(Custom Debloat only — skipped in Automatic to preserve laptop touchpad feel)*: `HKCU\Control Panel\Mouse\MouseSpeed = 0`, `MouseThreshold1 = 0`, `MouseThreshold2 = 0` (disables "Enhance pointer precision" for 1:1 raw pointer input, recommended for external gaming mice).

---

## 6. Rollback (`-Revert`) & Full Uninstall (`-Uninstall`)

Running `.\RUNME.bat -Uninstall` (or choosing `[5]` in the menu when already installed). `-Revert` performs the same restore **and** task removal, but keeps the installation folder and backups:
1. Stops and unregisters `Opydigital_LaptopOptimizer` (both `-Uninstall` and `-Revert`), so reverted tweaks are not re-applied at the next logon.
2. Re-imports every `.reg` backup saved in `backup_tweaks/` (including service configurations for `DiagTrack`, `SysMain`, `WSearch`, `WerSvc`, and `lfsvc`).
3. Removes added override values and debloat policies (`WaitToKillServiceTimeout`, `StartupDelayInMSec`, `LetAppsRunInBackground`, `DODownloadMode`, GameDVR/Defender/NVIDIA/Copilot/AI/Edge policies, Bing Search, Widgets, and QoL UI overrides). Also deletes the context-menu verb keys (`PowerShellHere`, `CMDHere`, `runas`) and the classic-menu CLSID created by the base context-menu tweaks; a pre-existing `runas` verb is restored from its `ShellRunas_<location>.reg` backup.
4. Restores NTFS behavior (`disablelastaccess = 2` System Managed, `disable8dot3 = 2` per-volume default, `memoryusage = 1`) and the **original values captured at install time** in `backup_tweaks/original_values.json` (location consent, Maps auto-update, Copilot auto-startup state, `SvcHostSplitThresholdInKB`, per-adapter EEE / Green Ethernet). The original power plan is imported from `power_plan.pow` + `power_plan.guid` (exact scheme and settings); installs without these backups fall back to safe defaults (`PROCTHROTTLEMAX = 100`, AC ASPM / USB Selective Suspend enabled, EEE on).
5. Re-enables the disabled telemetry/maintenance scheduled tasks.
6. Deletes `%ProgramFiles%\Opydigital\LaptopOptimizer\` cleanly.

> **Notes:**
> - AppX bloatware removal (Debloat item 9) is **not reversible** by `-Revert`/`-Uninstall`; removed apps can be reinstalled manually from the Microsoft Store.
> - `-Revert` also removes the scheduled task; only `-Uninstall` additionally deletes the installation folder and backups.

---

## 7. Diagnostics, Self-Update & Failure Logging

- **`-Report`** (no admin required): prints and saves a diagnostic snapshot — hardware profile, install state, scheduled-task status, restore/backup presence, and the last 30 log lines — to `%TEMP%\LaptopOptimizer_report_<timestamp>.txt`.
- **`-Update`** (admin): compares the running script with the installed copy by SHA256 and refreshes it when they differ, preserving the profile, backups, and scheduled task. The new code takes effect at the next logon.
- **Failure logging**: critical native commands (`sc.exe config`, `powercfg`, `fsutil`, `reg.exe add`) and `Set-RegValue` write `FAIL | ...` entries to `tweaks_log.txt` on error instead of failing silently. Expected failures (e.g. `sc stop` on an already-stopped service, `reg delete` of an absent value) remain silent.
- **UWP-aware priority loop**: when the foreground window belongs to `ApplicationFrameHost`, the loop resolves and boosts the real child process (cached per PID); `ApplicationFrameHost` itself is excluded from boosting.
