# Opydigital - Laptop Optimizer web installer (iex-safe bootstrap)
# Usage:
#   irm https://github.com/opydigital/Laptop-Optimizer/releases/latest/download/install.ps1 | iex
# Downloads the latest release assets, verifies SHA256 checksums, and launches the optimizer
# (which requests UAC and installs itself to Program Files). Never uses exit or $PSCommandPath,
# so it is safe to run inside an existing PowerShell session via Invoke-Expression.
param([switch]$DownloadOnly)

function Invoke-OpyWebInstall {
    param([switch]$DownloadOnly)

    $ErrorActionPreference = 'Stop'
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

    $base = 'https://github.com/opydigital/Laptop-Optimizer/releases/latest/download'
    $work = Join-Path $env:TEMP ('Opydigital\LaptopOptimizer-install-' + [guid]::NewGuid().ToString('N'))
    New-Item -Path $work -ItemType Directory -Force | Out-Null

    Write-Host '  [*] Downloading latest release assets...' -ForegroundColor Cyan
    $ps1  = Join-Path $work 'LaptopOptimizer.ps1'
    $bat  = Join-Path $work 'RUNME.bat'
    $sums = Join-Path $work 'SHA256SUMS.txt'
    Invoke-RestMethod -Uri "$base/LaptopOptimizer.ps1" -OutFile $ps1
    Invoke-RestMethod -Uri "$base/RUNME.bat" -OutFile $bat
    Invoke-RestMethod -Uri "$base/SHA256SUMS.txt" -OutFile $sums

    Write-Host '  [*] Verifying SHA256 checksums...' -ForegroundColor Cyan
    $expected = @{}
    foreach ($line in (Get-Content -Path $sums)) {
        if ($line -match '^([0-9a-fA-F]{64})\s+(.+)$') {
            $expected[$Matches[2].Trim()] = $Matches[1].ToUpper()
        }
    }
    foreach ($name in @('LaptopOptimizer.ps1', 'RUNME.bat')) {
        if (-not $expected.ContainsKey($name)) { throw "SHA256SUMS.txt has no entry for $name." }
        $actual = (Get-FileHash -Path (Join-Path $work $name) -Algorithm SHA256).Hash
        if ($actual -ne $expected[$name]) { throw "Checksum mismatch for $name - download may be corrupted. Aborting." }
    }
    Write-Host '  [OK] Checksums verified.' -ForegroundColor Green

    if ($DownloadOnly) {
        Write-Host "  [OK] DownloadOnly mode: files available at $work" -ForegroundColor Green
        return $work
    }

    Write-Host '  [*] Launching Laptop Optimizer (approve the UAC prompt to continue)...' -ForegroundColor Cyan
    Start-Process -FilePath 'powershell.exe' -ArgumentList @(
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$ps1`""
    )
    Write-Host '  [OK] Optimizer launched. Complete the menu to finish installing.' -ForegroundColor Green
    Write-Host '  [*] Run this one-liner again anytime to get the latest version.' -ForegroundColor Gray
}

# Allow dot-sourcing from tests without running the installer
if ($MyInvocation.InvocationName -eq '.') { return }

try {
    Invoke-OpyWebInstall -DownloadOnly:$DownloadOnly
} catch {
    Write-Host "  [ERROR] Installation failed: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host '          Manual download: https://github.com/opydigital/Laptop-Optimizer/releases/latest' -ForegroundColor Yellow
    if ($DownloadOnly) { throw }
}