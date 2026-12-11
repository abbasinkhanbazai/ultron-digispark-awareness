# ULTRON - one-time host deployment
# Copies the host-side files to C:\Users\Public\Ultron (the path the Digispark types).
# Run this once on every test PC before the demo.

param(
    [string]$Target = 'C:\Users\Public\Ultron'
)

$ErrorActionPreference = 'Stop'
$src = $PSScriptRoot

New-Item -ItemType Directory -Force -Path $Target | Out-Null
Copy-Item -Path (Join-Path $src 'Ultron_Check.ps1'),
                 (Join-Path $src 'Ultron.png'),
                 (Join-Path $src 'Run_Demo.ps1') `
          -Destination $Target -Force

Write-Host "ULTRON deployed to $Target"
Write-Host "Manual test: powershell -NoP -EP Bypass -File `"$Target\Ultron_Check.ps1`""
