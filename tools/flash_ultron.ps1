# ULTRON - compile + flash the Digispark
# Usage: powershell -ExecutionPolicy Bypass -File .\tools\flash_ultron.ps1
#        powershell -ExecutionPolicy Bypass -File .\tools\flash_ultron.ps1 -CompileOnly
# When micronucleus says "Please plug in the device", replug the Digispark.

param(
    [switch]$CompileOnly,
    [int]$TimeoutSeconds = 120
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$sketch = Join-Path $root 'firmware\Digispark_Ultron'
$build  = Join-Path $env:TEMP 'ultron_build'
$log    = Join-Path $env:TEMP 'ultron_flash.log'

function Find-Tool([string]$Name, [string[]]$Candidates) {
    foreach ($c in $Candidates) { if ($c -and (Test-Path $c)) { return $c } }
    $cmd = Get-Command $Name -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    throw "$Name not found. Install Arduino IDE + Digistump core, or add $Name to PATH."
}

$cli = Find-Tool 'arduino-cli' @(
    'C:\Program Files\Arduino IDE\resources\app\lib\backend\resources\arduino-cli.exe'
)
$mn = Find-Tool 'micronucleus' @(
    (Join-Path $env:LOCALAPPDATA 'Arduino15\packages\digistump\tools\micronucleus\2.6\micronucleus.exe')
)

if (Test-Path $build) { Remove-Item $build -Recurse -Force }

"=== ULTRON build $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ===" | Out-File $log -Encoding utf8
"arduino-cli: $cli" | Out-File $log -Append -Encoding utf8
"micronucleus: $mn" | Out-File $log -Append -Encoding utf8

$ErrorActionPreference = 'Continue'
& $cli compile --fqbn 'digistump:avr:digispark-tiny:clock=clock165' --build-path $build $sketch 2>&1 |
    Tee-Object -FilePath $log -Append
$compileCode = $LASTEXITCODE
$ErrorActionPreference = 'Stop'
if ($compileCode -ne 0) { throw "Compile failed. See $log" }

$hex = Join-Path $build 'Digispark_Ultron.ino.hex'
if (-not (Test-Path $hex)) { throw "HEX not found: $hex" }
"HEX: $hex ($((Get-Item $hex).Length) bytes)" | Out-File $log -Append -Encoding utf8

if ($CompileOnly) {
    Write-Host "Compile OK: $hex"
    exit 0
}

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { Write-Warning 'Not running as Administrator. If flashing fails, reopen PowerShell as Administrator.' }

Write-Host ''
Write-Host '>>> Replug the Digispark now. Waiting for bootloader...' -ForegroundColor Yellow
$ErrorActionPreference = 'Continue'
# Do NOT pass --run: on some clones the run command returns an I/O error.
# A physical replug after a successful 100% write starts the sketch reliably.
& $mn --no-ansi --timeout $TimeoutSeconds $hex 2>&1 |
    Tee-Object -FilePath $log -Append
$code = $LASTEXITCODE
$ErrorActionPreference = 'Stop'
"Micronucleus exit code: $code" | Out-File -FilePath $log -Append -Encoding utf8

if ($code -eq 0) {
    Write-Host ''
    Write-Host 'Flash written successfully (100%).' -ForegroundColor Green
    Write-Host 'Now UNPLUG the Digispark, wait 5 seconds, and PLUG IT BACK IN.' -ForegroundColor Yellow
    Write-Host 'That power-cycle starts the ULTRON sketch.' -ForegroundColor Yellow
} else {
    Write-Warning "Micronucleus exit code $code. See $log"
}
$code
