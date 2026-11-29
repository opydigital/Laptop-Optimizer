# Changelog

All notable changes to **Opydigital - Laptop Optimizer** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [1.0.8] - 2026-11-28

### Added
- **Work / Productivity & SSD Tweaks** (all reversible):
  - CPU Energy Performance Preference (`PERFEPP`) tuned to **`20` on AC** (snappier app/build responsiveness) and **`65` on DC** (cooler battery operation).
  - Fast Startup disabled on SSDs (`HiberbootEnabled = 0`) for clean kernel shutdowns while keeping normal Hibernation enabled, plus SSD TRIM (`DisableDeleteNotify = 0`) enforced.
  - Windows Long Paths enabled (`LongPathsEnabled = 1`).
- **Gaming Laptop Suite Enhancements** (all reversible, anti-cheat safe):
  - AC-only CPU Core Parking disabled (`CPMINCORES = 100`) and maximum AC clock ramp (`PERFEPP = 0`) while preserving DC battery limits.
  - DirectX windowed-game flip-model optimizations (`DirectXUserGlobalSettings` merges `SwapEffectUpgradeEnable=1`) for lower borderless input lag.
  - Receive Side Scaling (`netsh int tcp set global rss=enabled`) enabled for multi-core network packet handling.
  - Communications audio auto-ducking disabled (`UserDuckingPreference = 3`).
- **"Open PowerShell as administrator"** context-menu entry (`runasPowerShell`) added right below "Open CMD as administrator".
- Pester tests for `Get-PowerSettingValue`, `Initialize-Win32FocusType`, and `Set-DirectXGlobalFlag`.

### Fixed
- `Win32_ShadowStorage` CIM volume comparison in `Ensure-RestorePoint` (`$_.Volume.DeviceID -eq $sysVolume`).
- `Invoke-Revert` power fallback when `powercfg /import` cannot overwrite an existing built-in scheme GUID (restores AC/DC indices from `original_values.json`).
- UWP foreground child PID resolution in `Start-PriorityLoop` using Win32 `EnumChildWindows` keyed by HWND.
- Debloat wizard context-menu tracking and Productivity profile description.

## [1.0.7] - 2026-11-28

### Added
- **One-liner web installer**: `irm https://github.com/opydigital/Laptop-Optimizer/releases/latest/download/install.ps1 | iex` — session-safe (iex-safe) bootstrap that downloads the latest release assets, verifies SHA256 checksums (`SHA256SUMS.txt`), and launches the optimizer. Releases now ship `install.ps1` and `SHA256SUMS.txt` alongside the script and launcher; CI validates the download + checksum path end-to-end.
- **Classic Right-Click Context Menu & Open PowerShell/CMD Here entries**: restores the full Windows 10-style right-click menu on Windows 11 via the `{86ca1aa0-…}\InprocServer32` CLSID and adds "Open PowerShell here", "Open CMD here", "Open CMD as administrator", and "Open PowerShell as administrator" shell verbs (impersonal key names) under per-user `HKCU\Software\Classes` (folder background, folder and drive). Applied as **base tweaks by every optimization option** — Standard, Gaming, `-Silent`, the logon re-apply task, and the Debloat wizard — and fully reversible: `-Revert` removes the created keys, and a pre-existing third-party `runas` verb is backed up and restored faithfully. Minor update, no version change.

### Fixed
- Web installer bootstrap saved as UTF-8 **without BOM** (pure ASCII): eliminates the spurious `iex-safe` / `param` "not recognized" errors when running the one-liner in Windows PowerShell 5.1 (`irm` decodes charset-less GitHub assets as Latin-1, turning a BOM into literal characters that break the first comment line and the `param` block). CI now also validates the exact `irm`-to-`iex` string path.

## [1.0.6] - 2026-11-28

### Added
- **Productivity Debloat profile** (`[1]` in the Debloat submenu): lightweight everyday set applying only Telemetry, Location, Consumer Features, Bing Search & Start Recommendations, Widgets, and AppX bloatware removal — keeps Copilot/AI, Edge policies, Activity History, QoL UI tweaks, and mouse settings untouched. Automatic Debloat moved to `[2]`, Custom Debloat to `[3]`. The profile shows only its 6 items, numbered `[1/6]`–`[6/6]`.

### Changed
- All menu prompts trim whitespace from input, so pasted answers with trailing spaces no longer fail silently.

## [1.0.5] - 2026-11-28

### Added
- **Self-Update (`-Update`)**: refreshes the installed Program Files copy from a newer running script (SHA256 comparison), preserving profile, backups, and the scheduled task; the hardware summary now flags `Update Available` when the installed copy differs.
- **Diagnostic Report (`-Report`)**: read-only snapshot (hardware, install state, task status, restore/backup presence, last 30 log lines) printed and saved to `%TEMP%` — no admin required.
- **UWP-aware Priority Loop**: foreground apps hosted by `ApplicationFrameHost` now boost the real child process (cached resolution); `ApplicationFrameHost` itself is excluded.
- **Faithful rollback backups**: `original_values.json` (location consent, Maps auto-update, Copilot auto-startup, `SvcHostSplitThresholdInKB`, per-adapter EEE/Green Ethernet) and full power-plan export (`power_plan.pow` + `.guid`) captured at install and restored by `-Revert` / `-Uninstall`.
- **CI (GitHub Actions)**: syntax parse, PSScriptAnalyzer (Error severity), Pester test suite, and `-DryRun` smoke test on `windows-latest`.
- **Pester tests** (`tests/LaptopOptimizer.Tests.ps1`): exclusions parsing, install-state roundtrip, checked-native failure logging, and hardware detection; the script supports dot-sourcing without triggering entry points.

### Changed
- System Restore quota is only **added** when no shadow storage association exists — never resized, so existing quotas and restore points are preserved.
- RAM classification uses ceiling instead of rounding (16 GB laptops reporting ~15.4 GB usable now qualify for `KERN`).
- Uninstall from the install directory retries removal for up to 15 s instead of a fixed 2 s delay.
- Critical native commands and `Set-RegValue` log failures to `tweaks_log.txt` (`FAIL | ...`) instead of failing silently.

### Fixed
- `-Revert` now removes the `Opydigital_LaptopOptimizer` scheduled task, so reverted tweaks are no longer silently re-applied at the next logon.
- `-InstallTask` refuses to register the logon task without an existing installation (installed script + restore point marker + backups); the `-BootApply` / `-PriorityLoop` entry point also aborts if the restore point marker or backups are missing.
- Rollback no longer deletes the entire `HKLM\SOFTWARE\Policies\Microsoft\Edge` key — only the policy values created by the script are removed, preserving pre-existing Edge policies.
- Completed rollback of Debloat item 1 (Telemetry HKCU overrides: Advertising ID, Tailored Experiences, Online Speech Privacy, TIPC, Input Personalization, privacy policy acceptance, SIUF) and item 3 (sensor override `SensorPermissionState`).

## [1.0.4] - 2026-11-27

### Added
- **Standby RAM Cache & Temp Cleaner** (`[4]` in Main Menu / `-CleanRam`, also runs once after optimization): enables `SeProfileSingleProcessPrivilege` and purges the Windows Standby Memory List via `ntdll.dll` (`NtSetSystemInformation 0x50`) + cleans `%TEMP%`, displaying freed RAM in MB.
- **Complementary NTFS Optimizations** (all profiles, reversible): `fsutil behavior set disable8dot3 1` and `fsutil behavior set memoryusage 2` (for `>= 8 GB` RAM).
- **Enhanced Gaming Laptop Suite** (all reversible):
  - Windows Defender background scan CPU cap (`AvgCPULoadFactor = 15`, keeping real-time protection active).
  - Additional GameBar/GameDVR tweaks (`AppCaptureEnabled = 0`, `AllowAutoGameMode = 1`, `ShowStartupPanel = 0`).
  - Conditional NVIDIA telemetry disable when an NVIDIA GPU is detected (preserves GPU power management for laptop battery life).
  - Wired Ethernet Energy-Efficient Ethernet (`*EEE` / `EnableGreenEthernet = 0`) disabled to reduce ping jitter (leaves Wi-Fi untouched for battery life).
- **Optional Mouse Acceleration Off** (`[11/11]` in Custom Debloat only — skipped in Automatic Debloat to preserve laptop touchpad feel).
- **Post-Action Restart Prompt**: offers `[R] Restart Windows now` alongside `[Enter] Return to Main Menu` after applying changes.
- Shifted **Uninstall & Revert All Changes** to menu option **`[5]`**.

## [1.0.3] - 2026-11-27

### Added
- **Process & Thread Reduction Across All Profiles** (with full backup & rollback):
  - `svchost.exe` consolidation (`SvcHostSplitThresholdInKB = 0x04000000` / 64 GB), significantly reducing process count, threads, and handle overhead on 16 GB+ systems.
  - Expanded safe idle services set to Manual (`DPS`, `PcaSvc`, `TrkWks`, `StiSvc`, `BITS`, `DusmSvc`) plus `WSearch` set to on-demand in Gaming mode.
  - Disabled noisy Windows telemetry/maintenance scheduled tasks (`Microsoft Compatibility Appraiser`, `ProgramDataUpdater`, `Autochk\Proxy`, `Consolidator`, `UsbCeip`, `DiskDiagnosticDataCollector`, `DmClient`).
  - Disabled Microsoft Edge `BackgroundModeEnabled` & `StartupBoostEnabled` and disabled **Copilot auto-startup** (keeping Copilot installed for users who want to open it manually).
- **Debloat Submenu (`[3]`)**: Added choice between **`[1]` Automatic Debloat** (applies all 10 safe tweaks in one click) and **`[2]` Custom Debloat** (step-by-step `[Y/N]` selection), with `[0] Back to Main Menu`.
- Main menu loop: automatically returns to the Main Menu after completing tasks, with `Exit` exclusively in the Main Menu.

### Removed
- Removed forced numeric tray battery percentage (`IsBatteryPercentageEnabled`) to respect personal UI preferences.

## [1.0.2] - 2026-11-27

### Added
- **Interactive Windows 11 Debloat Wizard** as main menu option **`[3]`** (and `-Debloat` CLI flag), based on [ChrisTitusTech/winutil](https://github.com/ChrisTitusTech/winutil). Prompts `[Y/N]` step-by-step across 10 curated categories: Telemetry & Diagnostics, Activity History, Location Tracking, Consumer Features, Copilot & Windows AI, Bing Search & Start Recommendations, Widgets, Microsoft Edge Debloat, Pre-Installed AppX Bloatware, and Quality-of-Life UI tweaks.
- **Laptop-specific WinUtil optimizations** added to Standard & Gaming profiles (with full backup and rollback):
  - S0 Modern Standby network drain fix on battery (`DCSettingIndex = 0`).
  - System tray numeric battery percentage (`IsBatteryPercentageEnabled = 1`).
  - BIOS bloatware injection block (`DisableWpbtExecution = 1`) and peripheral companion app block (`PreventDeviceMetadataFromNetwork = 1`).
  - File Explorer automatic folder-type discovery disabled (`FolderType = NotSpecified`).
  - Safe idle services (`MapsBroker`, `RetailDemo`, `Fax`, `WalletService`) set to manual and safe `%TEMP%` cleanup on apply.
- Shifted **Uninstall & Revert All Changes** to menu option **`[4]`** and expanded `-Revert` / `-Uninstall` to restore debloat policy keys and services (`WerSvc`, `lfsvc`).

## [1.0.1] - 2026-11-27

### Added
- **Gaming Laptop Optimization Suite** (`-Gaming` / Step 1 Menu `[2]`): HAGS (`HwSchMode = 2`), Game Mode, Game DVR background recording disabled, MMCSS gaming priorities & `NetworkThrottlingIndex = 0xffffffff`, and AC-only PCIe ASPM + USB Selective Suspend disabled (preserving VBS/HVCI for anti-cheats and DC battery savings).
- **Dedicated GPU (`dGPU`) detection** via `Win32_VideoController` displayed in the hardware summary.
- **Two-step interactive menu**: Step 1 selects **Standard Laptop**, **Gaming Laptop**, or **Uninstall & Revert**; Step 2 submenu lets both suites choose between **On-Boot Re-Apply + Background Priority Loop** or **Native On-Boot Only (Recommended for Competitive Gamers)**.
- Full backup and rollback support for all Gaming suite registry keys and AC power settings.

## [1.0.0] - 2026-11-27

### Added
- Full PowerShell 5.1+ implementation (`LaptopOptimizer.ps1`) with color-coded terminal UI and hardware-adaptive decision plan.
- Single-pass hardware detection for usable RAM, SSD/NVMe/HDD storage (including NVMe/SpindleSpeed fallback), portable chassis types, and Windows build.
- Mandatory first-run System Restore point creation with automatic System Restore activation and 10% shadow storage quota reservation if disabled.
- Language-independent System Restore status detection (`RPSessionInterval` + `Win32_ShadowStorage`) and safe temporary bypass of Windows' 24-hour restore point throttle.
- Idempotent registry and service backup in `backup_tweaks/` with full rollback via `-Revert`.
- CLI flags: `-DryRun`, `-Silent`, `-Revert`, `-InstallTask`, `-UninstallTask`, and `-PriorityLoop`.
- One-click `RUNME.bat` launcher with automatic `ExecutionPolicy Bypass` and argument forwarding.
- Automatic UAC self-elevation (`Start-Process -Verb RunAs`) so `LaptopOptimizer.ps1` can be launched directly from a standard user PowerShell window.
- Persistent installation to `%ProgramFiles%\Opydigital\LaptopOptimizer\LaptopOptimizer.ps1` with installation status detection (`install_state.json`) and built-in full uninstall (`[3]` / `-Uninstall`).
- Unified headless logon Scheduled Task (`Opydigital_LaptopOptimizer` via `conhost.exe --headless`, no UAC at boot):
  - **Profile `[1]` (Standard + Background Priority Loop)**: re-applies native tweaks at logon (`-BootApply`) and runs the foreground priority loop with Direct3D fullscreen and anti-cheat auto-pause.
  - **Profile `[2]` (Native On-Boot Only — Competitive Gamers)**: re-applies native tweaks once at logon (`-BootApply`) and exits immediately with zero background loop.
- ClearType font-smoothing preservation when applying minimal visual effects on `<= 4 GB` RAM systems.
- English documentation (`README.md`, `docs/TWEAKS.md`, `CONTRIBUTING.md`, `priority_exclusions.example.txt`).
