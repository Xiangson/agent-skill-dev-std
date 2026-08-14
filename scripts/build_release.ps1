# =========================================
# scripts/build_release.ps1
# =========================================
# Author: YSir
# Version: 0.0.1
# Date: 2026-08-14
# Copyright: Copyright (c) 2026 YSir. All rights reserved.
# License: GNU AGPLv3
# =========================================
# Purpose:
#   Build release assets: ZIP + SHA256.
#   Strictly follows release-file-policy.psd1 for whitelist/blacklist.
#   Excludes .env / node_modules / dist itself / runtime-only files.
#
# Usage:
#   .\scripts\build_release.ps1 -RepoSlug agent-skill-dev-std -Version 0.0.1
#   .\scripts\build_release.ps1 -RepoSlug x -Version y -KeepStage
#   .\scripts\build_release.ps1 -RepoSlug x -Version y -DistDir "D:\release"
#
# Outputs:
#   $DistDir\{RepoSlug}-{Version}.zip
#   $DistDir\{RepoSlug}-{Version}.zip.sha256
#
# Exit codes: 0 = success, 1 = failure
#
# Frozen notice:
#   Header metadata, whitelist/blacklist loader, archive mode,
#   SHA256 algorithm and exit code conventions are FROZEN.
#   No unauthorized modification.
# =========================================

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$RepoSlug,

    [Parameter(Mandatory = $true)]
    [string]$Version,

    [string]$DistDir = '',

    [switch]$KeepStage = $false
)

# ---------- 0. Init ----------
$SCRIPT_FILE = $MyInvocation.MyCommand.Path
$SCRIPT_DIR  = Split-Path -Parent $SCRIPT_FILE
$REPO_ROOT   = Split-Path -Parent $SCRIPT_DIR
Set-Location $REPO_ROOT -ErrorAction Stop

if ([string]::IsNullOrWhiteSpace($DistDir)) {
    $DistDir = Join-Path $REPO_ROOT 'dist'
}

$POLICY_PATH = Join-Path $SCRIPT_DIR 'release-file-policy.psd1'
if (-not (Test-Path -LiteralPath $POLICY_PATH)) {
    throw ('[FATAL] release policy not found: {0}' -f $POLICY_PATH)
}
$POLICY = Import-PowerShellDataFile -LiteralPath $POLICY_PATH

# ---------- 1. Prepare directories ----------
Write-Host ''
Write-Host '=============================================================' -ForegroundColor Yellow
Write-Host ' Agent Skill Dev Standard - Build Release (ZIP + SHA256)' -ForegroundColor Yellow
Write-Host ' Author: YSir | Ver: 0.0.1 | Date: 2026-08-14' -ForegroundColor DarkYellow
Write-Host '=============================================================' -ForegroundColor Yellow
Write-Host ('  RepoSlug : {0}' -f $RepoSlug)
Write-Host ('  Version  : {0}' -f $Version)
Write-Host ('  DistDir  : {0}' -f $DistDir)
Write-Host ('  KeepStage: {0}' -f $KeepStage)
Write-Host ''

$stageName = '_stage_{0:yyyyMMdd_HHmmss}' -f (Get-Date)
$stageDir  = Join-Path $DistDir $stageName
$zipName   = '{0}-{1}.zip' -f $RepoSlug, $Version
$zipPath   = Join-Path $DistDir $zipName
$shaPath   = Join-Path $DistDir ("{0}.sha256" -f $zipName)

Write-Host '[Stage 1] Prepare directories' -ForegroundColor Cyan
New-Item -ItemType Directory -Path $DistDir -Force | Out-Null
New-Item -ItemType Directory -Path $stageDir -Force | Out-Null
Write-Host ('  Stage dir : {0}' -f $stageDir) -ForegroundColor DarkCyan
Write-Host ('  ZIP target: {0}' -f $zipPath) -ForegroundColor DarkCyan
Write-Host ('  SHA target: {0}' -f $shaPath) -ForegroundColor DarkCyan
Write-Host ''

# ---------- 2. Copy whitelist root files ----------
Write-Host '[Stage 2] Copy IncludeRootFiles (policy)' -ForegroundColor Cyan
$copied = 0
foreach ($rel in $POLICY.IncludeRootFiles) {
    $src = Join-Path $REPO_ROOT $rel
    $dst = Join-Path $stageDir $rel
    if (-not (Test-Path -LiteralPath $src -PathType Leaf)) {
        if ($rel -eq 'SKILL_PUBLIC.md') {
            Write-Warning 'SKILL_PUBLIC.md missing. Will try to invoke generate_skill_public.py...'
            try {
                & python (Join-Path $SCRIPT_DIR 'generate_skill_public.py')
                if ($LASTEXITCODE -ne 0) {
                    Write-Warning 'generate_skill_public.py returned non-zero. Continue anyway; ZIP will skip SKILL_PUBLIC.md.'
                }
            } catch {
                Write-Warning ('Auto-gen failed: {0}' -f $_.Exception.Message)
            }
            if (-not (Test-Path -LiteralPath $src -PathType Leaf)) {
                Write-Warning ('Skip missing IncludeRootFile: {0}' -f $rel)
                continue
            }
        } else {
            Write-Warning ('Skip missing IncludeRootFile: {0}' -f $rel)
            continue
        }
    }
    $dstParent = Split-Path -Parent $dst
    if (-not (Test-Path -LiteralPath $dstParent)) {
        New-Item -ItemType Directory -Path $dstParent -Force | Out-Null
    }
    Copy-Item -LiteralPath $src -Destination $dst -Force
    $copied++
}
Write-Host ('  Root files copied: {0}' -f $copied) -ForegroundColor DarkCyan
Write-Host ''

# ---------- 3. Copy IncludeDirs with ExcludePatterns ----------
Write-Host '[Stage 3] Copy IncludeDirs with ExcludePatterns applied' -ForegroundColor Cyan
$dirCopied = 0

# Build exclude regex ONCE (outside per-dir loop)
$excludeRegex = $null
if ($POLICY.ExcludePatterns.Count -gt 0) {
    $excludeRegexParts = [System.Collections.Generic.List[string]]::new()
    foreach ($pat in $POLICY.ExcludePatterns) {
        $escaped = [regex]::Escape($pat).Replace('\*', '.*')
        [void]$excludeRegexParts.Add(('(^|\\){0}' -f $escaped))
    }
    $excludeRegex = [string]::Join('|', $excludeRegexParts.ToArray())
}

foreach ($dirRel in $POLICY.IncludeDirs) {
    $srcDir = Join-Path $REPO_ROOT $dirRel
    if (-not (Test-Path -LiteralPath $srcDir -PathType Container)) {
        Write-Warning ('Skip missing IncludeDir: {0}' -f $dirRel)
        continue
    }
    $dstDir = Join-Path $stageDir $dirRel
    if (-not (Test-Path -LiteralPath $dstDir)) {
        [void](New-Item -ItemType Directory -Path $dstDir -Force)
    }

    $count = 0
    $allFiles = Get-ChildItem -LiteralPath $srcDir -Recurse -File -ErrorAction SilentlyContinue
    foreach ($f in $allFiles) {
        # Build repository-relative path (e.g. "scripts\build_release.ps1")
        $entry = $f.FullName
        if (-not $entry.StartsWith($REPO_ROOT, [System.StringComparison]::Ordinal)) { continue }
        $repoRel = $entry.Substring($REPO_ROOT.Length).TrimStart('\', '/') -replace '/', '\'
        # Exclude check
        if (($null -ne $excludeRegex) -and ($repoRel -match $excludeRegex)) { continue }
        # Target absolute path
        $targetFile = Join-Path $stageDir $repoRel
        $targetParent = [System.IO.Path]::GetDirectoryName($targetFile)
        if (-not (Test-Path -LiteralPath $targetParent)) {
            [void](New-Item -ItemType Directory -Path $targetParent -Force)
        }
        Copy-Item -LiteralPath $f.FullName -Destination $targetFile -Force
        $count++
    }
    Write-Host ('    Dir {0}: copied {1} files' -f $dirRel, $count) -ForegroundColor DarkCyan
    $dirCopied += $count
}
Write-Host ('  Dir files copied: {0}' -f $dirCopied) -ForegroundColor DarkCyan
Write-Host ''

# ---------- 4. Compress ZIP ----------
Write-Host '[Stage 4] Compress-Archive' -ForegroundColor Cyan
if (Test-Path -LiteralPath $zipPath) {
    Remove-Item -LiteralPath $zipPath -Force
}

$stagedItems = Get-ChildItem -LiteralPath $stageDir -Force
$stagedPaths = [System.Collections.Generic.List[string]]::new()
foreach ($si in $stagedItems) { $stagedPaths.Add($si.FullName) }

Compress-Archive -Path $stagedPaths.ToArray() `
    -DestinationPath $zipPath `
    -Force `
    -CompressionLevel Optimal `
    -ErrorAction Stop

$zipSizeKB = [math]::Round((Get-Item -LiteralPath $zipPath).Length / 1024.0, 2)
Write-Host ('  ZIP created: {0} ({1} KB)' -f $zipPath, $zipSizeKB) -ForegroundColor DarkCyan
Write-Host ''

# ---------- 5. Generate SHA256 ----------
Write-Host '[Stage 5] Compute SHA256' -ForegroundColor Cyan
$hash = (Get-FileHash -LiteralPath $zipPath -Algorithm SHA256).Hash.ToLowerInvariant()
Set-Content -LiteralPath $shaPath -Value $hash -Encoding UTF8 -NoNewline
Write-Host ('  SHA256 : {0}' -f $hash) -ForegroundColor DarkCyan
Write-Host ('  SHA file: {0}' -f $shaPath) -ForegroundColor DarkCyan
Write-Host ''

# ---------- 6. Cleanup Stage ----------
Write-Host '[Stage 6] Stage directory cleanup' -ForegroundColor Cyan
if ($KeepStage) {
    Write-Host ('  KeepStage=1. Retained: {0}' -f $stageDir) -ForegroundColor DarkCyan
} else {
    Remove-Item -LiteralPath $stageDir -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host '  Stage dir removed.' -ForegroundColor DarkCyan
}
Write-Host ''

# ---------- 7. Summary ----------
Write-Host '=============================================================' -ForegroundColor Yellow
Write-Host ' Build completed' -ForegroundColor Yellow
Write-Host '=============================================================' -ForegroundColor Yellow
Write-Host ('  ZIP: {0}' -f $zipPath)
Write-Host ('  SHA: {0}' -f $shaPath)
Write-Host ('  Verify: Get-Content {0} == (Get-FileHash {1} SHA256).Hash' -f $shaPath, $zipPath)
Write-Host ''
Write-Host '[OK] BUILD_RELEASE succeeded. Next: run verify_release.ps1.' -ForegroundColor Green
exit 0
