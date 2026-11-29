# Opydigital - Laptop Optimizer

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)
[![PowerShell 5.1+](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE.svg)](https://learn.microsoft.com/en-us/powershell/)
[![Platform: Windows 11](https://img.shields.io/badge/Platform-Windows%2011-0078D6.svg)](https://www.microsoft.com/windows)

A lightweight, hardware-aware PowerShell utility to optimize **Windows 11 laptop responsiveness and battery life**. It inspects your RAM, system storage (SSD/NVMe vs. HDD), and chassis type before applying safe, reversible tweaks — protected by a **mandatory first-run System Restore point**, full registry backups, and one-click install/uninstall management via **`RUNME.bat`**.

---

## Installation

### Option A — One-liner Web Install (Recommended, always the latest release)

```powershell
irm https://github.com/opydigital/Laptop-Optimizer/releases/latest/download/install.ps1 | iex
```

Downloads the latest `LaptopOptimizer.ps1` + `RUNME.bat` from the GitHub release, **verifies their SHA256 checksums** (`SHA256SUMS.txt`), and launches the optimizer — which requests UAC and installs itself to Program Files. Run the same one-liner again anytime to get the newest version. The bootstrap is session-safe (no `exit`, no window closing).

### Option B — One-Click Launcher (manual download)

1. Download `RUNME.bat` and `LaptopOptimizer.ps1` from the [latest release](https://github.com/opydigital/Laptop-Optimizer/releases/latest) into the same folder (or clone the repository).
2. **Double-click `RUNME.bat`** — it opens maximized, automatically requests UAC elevation, shows your hardware & install status, and lets you choose **`[1]` Standard Laptop**, **`[2]` Gaming Laptop**, **`[3]` Windows 11 Debloat Wizard**, **`[4]` Clean RAM Standby Cache & Temp Files**, or **`[5]` Uninstall & Revert** (when already installed).

### Option C — PowerShell CLI

```powershell
# Preview without changes (no admin required)
.\RUNME.bat -DryRun
.\RUNME.bat -DryRun -Gaming

# Interactive menu (Standard / Gaming / Debloat / Uninstall)
.\RUNME.bat

# Launch the interactive Windows 11 Debloat wizard directly
.\RUNME.bat -Debloat

# Full uninstall and rollback from CLI
.\RUNME.bat -Uninstall
```

---

## Key Features

- **One-Click Launcher (`RUNME.bat`)**: Double-click to launch with automatic `ExecutionPolicy Bypass`, UAC elevation, installation status detection, profile switching, and full uninstall.
- **Hardware-Adaptive Optimization**: Automatically tailors tweaks to your system's usable RAM, storage media (including NVMe/RAID fallback detection), and portable chassis type.
- **Mandatory First-Run System Restore**:
  - Automatically enables Windows System Restore and reserves a **10% shadow storage quota** if disabled.
  - Confirms that a new restore point was actually created before modifying any system setting — **aborts safely if restore point creation fails**.
  - Records a completion marker so subsequent runs and boot tasks never trigger redundant restore points.
- **Persistent Program Files Installation**: Installs `LaptopOptimizer.ps1`, backups (`backup_tweaks/`), logs, state (`install_state.json`), and exclusions under `%ProgramFiles%\Opydigital\LaptopOptimizer\`.
- **Two Optimization Suites + Submenus (Anti-Cheat Safe)**:
  - **Step 1 — Choose Suite / Action**:
    - **`[1]` Standard Laptop**: Everyday responsiveness, SSD/RAM tuning, and battery-life tweaks.
    - **`[2]` Gaming Laptop**: Includes Standard + **HAGS (`HwSchMode = 2`)**, **Game Mode**, **Game DVR & AppCapture disabled**, **Windows Defender scan CPU cap (`15%`, protection stays active)**, **MMCSS gaming scheduler & `NetworkThrottlingIndex`**, **conditional NVIDIA telemetry disable**, **wired Ethernet Green Ethernet/EEE off**, and **AC-only PCIe ASPM / USB Selective Suspend off** (preserves VBS/HVCI for anti-cheats and keeps battery savings on DC).
    - **`[3]` Windows 11 Debloat (WinUtil-based)**: Submenu with **`[1]` Productivity Debloat** (lightweight everyday profile — only Telemetry, Location, Consumer Features, Bing Search, Widgets & AppX removal; keeps Copilot/AI, Edge policies, Activity History and UI/mouse settings untouched), **`[2]` Automatic Debloat** (applies all 10 safe tweaks in one step) or **`[3]` Custom Debloat** (step-by-step `[Y/N]` prompt across 11 items, including optional Mouse Acceleration off — inspired by [ChrisTitusTech/winutil](https://github.com/ChrisTitusTech/winutil)). Every debloat run also (re-)applies the classic context menu and Open PowerShell/CMD Here entries.
    - **`[4]` Clean RAM Standby Cache & Temp Files**: Purges the Windows Standby Memory List via `ntdll.dll` (`NtSetSystemInformation`) and cleans `%TEMP%` (also runs automatically after optimization or via `-CleanRam`).
    - **`[5]` Uninstall & Revert All Changes** *(shown automatically when already installed)*.
  - **Step 2 — Choose Logon Mode (Submenu for both `[1]` and `[2]`)**:
    - **`[1]` On-Boot Re-Apply + Background Priority Loop**: Re-applies optimizations at logon via Task Scheduler (headless, no UAC), then runs a foreground priority booster (`AboveNormal`) that **automatically pauses during Direct3D fullscreen games or active anti-cheats**.
    - **`[2]` Native On-Boot Only (Recommended for Competitive Gamers)**: Re-applies optimizations **once at logon** via Task Scheduler (`conhost.exe --headless`, `RunLevel Highest`, no UAC prompt) and **exits immediately (~1–2s)** — leaving **zero background processes** while playing competitive games with kernel anti-cheats (Riot Vanguard, EasyAntiCheat, BattlEye, FACEIT, Ricochet).
- **Built-in Uninstall & Full Rollback**: When an existing installation is detected, `RUNME.bat` offers **`[5] Uninstall & Revert All Changes`** (also available via `-Uninstall`), which removes the scheduled task, restores all backed-up registry/service/NTFS/power/Ethernet settings, and deletes `%ProgramFiles%\Opydigital\LaptopOptimizer\`.
- **Dry-Run Mode**: Inspect detected hardware, install status, and optimization plan without Administrator privileges (`RUNME.bat -DryRun`).
- **Self-Update & Diagnostics**: `-Update` refreshes the installed copy while preserving your profile, backups, and scheduled task; the menu flags when the installed copy is out of date. `-Report` exports a full diagnostic snapshot (no admin required).

---

## Hardware Decision Matrix

| Optimization | Condition | What It Does |
| :--- | :--- | :--- |
| **Base Tweaks** | Always | Tunes `Win32PrioritySeparation`, consolidates `svchost.exe` (`SvcHostSplitThresholdInKB = 64 GB`), enables `LongPathsEnabled`, tunes shutdown/hang timeouts & NTFS (`disablelastaccess`, `disable8dot3`, `memoryusage = 2`), disables P2P Delivery Optimization, WPBT BIOS bloatware, device companion auto-installs, Explorer auto-folder discovery, Edge background/StartupBoost, Copilot auto-startup (keeps Copilot installed), telemetry scheduled tasks, **restores the classic right-click context menu and adds Open PowerShell / Open CMD (incl. as administrator) entries**, sets safe idle services to manual, cleans `%TEMP%`, and disables `DiagTrack`. |
| **Minimal Visual Effects (+ClearType)** | `RAM <= 4 GB` | Disables heavy window/taskbar animations while preserving ClearType font smoothing (`FontSmoothing = 2`). |
| **On-Demand Search Indexing** | `RAM <= 4 GB` | Sets `WSearch` to `demand` (manual) so search still works when needed without constant background indexing. |
| **Resident Kernel in RAM** | `RAM >= 16 GB` | Sets `DisablePagingExecutive = 1` to keep kernel-mode drivers in physical memory. |
| **SSD / NVMe Optimizations** | `Disk == SSD/NVMe` | Disables `SysMain` (Superfetch), sets `StartupDelayInMSec = 0`, disables Fast Startup (`HiberbootEnabled = 0`, keeping normal Hibernation active), and ensures SSD TRIM (`DisableDeleteNotify = 0`) is enabled. |
| **Laptop Battery & Standby** | `Laptop / Portable` | Activates Balanced plan, limits CPU Turbo Boost on battery (`PROCTHROTTLEMAX = 99`), tunes CPU Energy Performance Preference (**AC `20` / DC `65`**), and disables S0 Modern Standby network drain on battery (`DCSettingIndex = 0`). |
| **Gaming Laptop Suite** | Menu `[2]` / `-Gaming` | Enables HAGS (`HwSchMode = 2`), Game Mode & DX10/11 windowed flip-model (`SwapEffectUpgradeEnable = 1`), disables Game DVR/AppCapture & audio communications ducking (`UserDuckingPreference = 3`), enables TCP RSS, caps Defender scan CPU at 15%, tunes MMCSS, disables NVIDIA telemetry (if NVIDIA GPU detected), disables wired Ethernet Green Ethernet/EEE, sets `WSearch` to manual, and sets **AC-only** `PERFEPP = 0`, `CPMINCORES = 100` (unparked cores), PCIe ASPM off & USB Selective Suspend off while keeping VBS/HVCI untouched. |

For a complete technical breakdown of every registry key, service, and command, see [docs/TWEAKS.md](docs/TWEAKS.md).

---

## Requirements

- **OS**: Windows 11 (Windows PowerShell 5.1+ built-in)
- **Privileges**: Administrator required (requested automatically via UAC). `-DryRun` works without elevation.

---

## CLI Parameters

| Parameter | Admin Required | Description |
| :--- | :---: | :--- |
| `-DryRun` | No | Displays detected hardware (including dGPU), install status, and optimization plan without making any changes. |
| `-Gaming` | Yes | Enables the Gaming Laptop optimization suite (can be combined with `-DryRun`, `-Silent`, or `-InstallTask`). |
| `-Debloat` | Yes | Launches the interactive Productivity / Automatic / Custom Windows 11 Debloat submenu directly. |
| `-CleanRam` | Yes | Purges the Windows Standby RAM list (`ntdll.dll`) and cleans temporary files. |
| `-Silent` | Yes | Applies Native On-Boot without prompts (combine with `-Gaming` and/or `-InstallTask`). |
| `-Uninstall` | Yes | Removes the scheduled task, reverts all system settings, and deletes `%ProgramFiles%\Opydigital\LaptopOptimizer\`. |
| `-Revert` | Yes | Removes the scheduled task and restores all backed-up `.reg` files, service states, NTFS behavior, and power settings. |
| `-InstallTask` | Yes | Registers `Opydigital_LaptopOptimizer` in Profile `[1]` mode (`-BootApply -PriorityLoop`). Requires an existing installation (restore point + backups). |
| `-UninstallTask` | Yes | Removes the `Opydigital_LaptopOptimizer` scheduled task without reverting registry tweaks. |
| `-Update` | Yes | Updates the installed Program Files copy with the script being run (preserves profile, backups, and scheduled task). |
| `-Report` | No | Prints and saves a read-only diagnostic report (hardware, install state, task, recent log) to `%TEMP%`. |
| `-BootApply` | Internal | Invoked automatically by Task Scheduler at logon to silently re-apply native tweaks and exit. |
| `-PriorityLoop` | Internal | Invoked automatically by Task Scheduler in Profile `[1]` after `-BootApply`. |

---

## Process Exclusions (Priority Loop Mode)

When Logon Mode `[1]` (**On-Boot Re-Apply + Background Priority Loop**) is selected in either the Standard or Gaming suite, critical Windows processes (`dwm`, `explorer`, `audiodg`, `MsMpEng`, etc.) and common anti-cheat services (`vgc`, `EasyAntiCheat`, `BEService`, `FACEIT`, etc.) are excluded by default, and the loop automatically pauses during fullscreen Direct3D games or active anti-cheats.

To exclude additional apps, edit `%ProgramFiles%\Opydigital\LaptopOptimizer\priority_exclusions.txt` (one process name per line, without `.exe`) — see [priority_exclusions.example.txt](priority_exclusions.example.txt).

---

## License

This project is licensed under the **GNU General Public License v3.0** — see the [LICENSE](LICENSE) file for details.
