# ULTRON - manual demo runner (same flow as the Digispark trigger)
# Use when the hardware is not available, or for a quick rehearsal.

param(
    [switch]$TestMode,
    [switch]$NoOpen,
    [string]$OutputDir
)

$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'Ultron_Check.ps1') @PSBoundParameters
