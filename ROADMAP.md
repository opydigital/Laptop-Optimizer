# Roadmap

Planned improvements for **Opydigital - Laptop Optimizer**. Items below are scoped as **small updates — no version bump** (they ship within the current release line; `$AppVersion` and release tags stay unchanged until a larger milestone warrants one).

Every item must follow the project rules in [CONTRIBUTING.md](CONTRIBUTING.md): safe, reversible, Windows PowerShell 5.1+ compatible, with backup and rollback support in `Invoke-Revert`, and documented in [docs/TWEAKS.md](docs/TWEAKS.md).

---

## Planned — Minor Updates (no version change)

### 1. Classic Right-Click Context Menu

Restore the full classic (Windows 10-style) right-click context menu on Windows 11, removing the need for "Show more options".

- **How**: create `HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32` with an empty `(Default)` value, then restart Explorer to apply.
- **Rollback**: delete the CLSID key and restart Explorer — the modern Windows 11 menu returns.
- **Scope**: per-user (HKCU), no admin required for the registry change itself; fits the Debloat / QoL UI category.

### 2. "Open PowerShell / CMD Here" Context Menu Entries

Add three shortcuts to the folder background right-click menu:

| Entry | Action |
| :--- | :--- |
| **Open PowerShell here** | Opens Windows PowerShell in the current folder |
| **Open CMD here** | Opens Command Prompt in the current folder |
| **Open CMD as administrator** | Opens an elevated Command Prompt in the current folder (UAC prompt) |

- **How**: register shell verbs under `HKCR\Directory\Background\shell` (and `HKCR\Directory\shell` / `HKCR\Drive\shell` for folder/drive right-click), with `command` subkeys pointing to `powershell.exe` / `cmd.exe`; the admin entry uses the `runas` verb (`HasLUAShield` icon marker).
- **Rollback**: delete only the verb keys created by the script, preserving any pre-existing entries.
- **Scope**: pairs naturally with item 1 (classic menu), but each entry works independently of it.

---

## Notes

- Both items are additive QoL tweaks — no changes to the existing optimization suites, hardware decision matrix, or anti-cheat-safe behavior.
- When implemented: update `docs/TWEAKS.md` and add a `CHANGELOG.md` entry under the current version (no new version section).