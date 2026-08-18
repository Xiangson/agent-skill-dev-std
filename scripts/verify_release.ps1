# =========================================
# scripts/verify_release.ps1
# =========================================
# Author: YSir
# Version: 0.0.1
# Date: 2026-08-18
# Copyright: Copyright (c) 2026 YSir. All rights reserved.
# License: GNU AGPLv3
# =========================================
# Purpose:
#   Verify SHA256 of a release ZIP.
#   Two modes:
#     A. If -ExpectedSHA256 is empty, try to read the sibling
#        .sha256 file next to the ZIP.
#     B. If -ExpectedSHA256 is provided, compare directly.
#
# Usage:
#   .\scripts\verify_release.ps1 -ZipPath ".\dist\agent-skill-dev-std-0.0.1.zip"
#   .\scripts\verify_release.ps1 -ZipPath "C:\dl\x.zip" -ExpectedSHA256 "abc123..."
#
# Exit codes:
#   0 = OK: SHA256 verified
#   1 = FAIL: mismatch / file not found
#
# Frozen notice:
#   Header metadata, SHA256 algorithm selection, and exit code
#   conventions are FROZEN. No unauthorized modification.
# =========================================

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ZipPath,

    [string]$ExpectedSHA256 = ''
)

Write-Host ''
Write-Host '=============================================================' -ForegroundColor Blue
Write-Host ' Agent Skill Dev Standard - SHA256 Verification' -ForegroundColor Blue
Write-Host ' Author: YSir | Ver: 0.0.1 | Date: 2026-08-18' -ForegroundColor DarkCyan
Write-Host '=============================================================' -ForegroundColor Blue
Write-Host ''

# ---------- 1. Resolve absolute path ----------
if (-not [System.IO.Path]::IsPathRooted($ZipPath)) {
    $ZipPath = [System.IO.Path]::GetFullPath((Join-Path (Get-Location).Path $ZipPath))
}

if (-not (Test-Path -LiteralPath $ZipPath -PathType Leaf)) {
    Write-Host ('[ERROR] ZIP file not found: {0}' -f $ZipPath) -ForegroundColor Red
    exit 1
}
Write-Host ('  ZIP path : {0}' -f $ZipPath) -ForegroundColor DarkBlue

# ---------- 2. Obtain expected hash ----------
if ([string]::IsNullOrWhiteSpace($ExpectedSHA256)) {
    $candidate = $ZipPath + '.sha256'
    if (-not (Test-Path -LiteralPath $candidate -PathType Leaf)) {
        Write-Host ('[ERROR] -ExpectedSHA256 not provided AND sibling .sha256 not found: {0}' -f $candidate) -ForegroundColor Red
        exit 1
    }
    $ExpectedSHA256 = (Get-Content -LiteralPath $candidate -Raw -Encoding UTF8).Trim()
    Write-Host ('  Sibling  : {0}' -f $candidate) -ForegroundColor DarkBlue
} else {
    Write-Host ('  Explicit hash (len={0})' -f $ExpectedSHA256.Length) -ForegroundColor DarkBlue
}

if ($ExpectedSHA256.Length -ne 64) {
    Write-Host ('[ERROR] ExpectedSHA256 length != 64 chars. Got = {0}. Please verify it is SHA256.' -f $ExpectedSHA256.Length) -ForegroundColor Red
    exit 1
}

$ExpectedSHA256 = $ExpectedSHA256.ToLowerInvariant()

# ---------- 3. Compute actual ----------
Write-Host ''
Write-Host 'Computing SHA256...' -ForegroundColor Blue
try {
    $actual = (Get-FileHash -LiteralPath $ZipPath -Algorithm SHA256 -ErrorAction Stop).Hash.ToLowerInvariant()
} catch {
    Write-Host ('[ERROR] Hash computation failed: {0}' -f $_.Exception.Message) -ForegroundColor Red
    exit 1
}

# ---------- 4. Compare ----------
Write-Host ''
Write-Host ('  Expected : {0}' -f $ExpectedSHA256)
Write-Host ('  Actual   : {0}' -f $actual)
Write-Host ''

if ($ExpectedSHA256 -eq $actual) {
    $zipSizeKB = [math]::Round((Get-Item -LiteralPath $ZipPath).Length / 1024.0, 2)
    Write-Host '=============================================================' -ForegroundColor Green
    Write-Host ' OK: SHA256 verified' -ForegroundColor Green
    Write-Host ('  ZIP size : {0} KB' -f $zipSizeKB) -ForegroundColor DarkGreen
    Write-Host '  Safe to proceed: WorkBuddy ZIP import or expand' -ForegroundColor DarkGreen
    Write-Host '=============================================================' -ForegroundColor Green
    exit 0
}

Write-Host '=============================================================' -ForegroundColor Red
Write-Host ' FAIL: SHA256 mismatch' -ForegroundColor Red
Write-Host '  Immediate actions (choose one):' -ForegroundColor DarkRed
Write-Host '   1. Re-download BOTH files from GitHub Release' -ForegroundColor DarkRed
Write-Host '   2. If persists: follow operations-runbook.md Ch.4.3 -> rollback this release' -ForegroundColor DarkRed
Write-Host '=============================================================' -ForegroundColor Red
exit 1
