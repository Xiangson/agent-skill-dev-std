# =========================================================
# deploy_to_workbuddy.ps1
# =========================================================
# Author: YSir
# Version: 0.0.1
# Date: 2026-08-18
# Copyright: Copyright (c) 2026 YSir. All rights reserved.
# License: GNU AGPLv3
# Purpose:
#   Auto-detect the REAL WorkBuddy runtime root on this machine
#   (NOT a hardcoded guess like D:\WorkBuddy\skills).
#   Deploy a skill ZIP/EXPANDED directory to:
#       {WORKBUDDY_RUNTIME_ROOT}\skills\{REPO_SLUG}\
#   Exit immediately with clear error if WorkBuddy is NOT installed.
#
# Detection order (highest priority first):
#   1. [ENV OVERRIDE] $env:WORKBUDDY_SKILL_ROOT (user explicitly set)
#   2. [ENV OVERRIDE] $env:WORKBUDDY_ROOT\skills
#   3. [USERPROFILE COMMON]  $env:USERPROFILE\.workbuddy\skills
#          e.g.  C:\Users\YS\.workbuddy\skills
#                D:\Users\YS\.workbuddy\skills
#   4. [APPDATA COMMON]     $env:APPDATA\WorkBuddy\skills
#   5. [LOCALAPPDATA]       $env:LOCALAPPDATA\Programs\WorkBuddy\resources\skills
#   6. [REGISTRY / UNINSTALL]  HKLM / HKCU Uninstall -> InstallLocation
#   7. [DRIVE SCAN]  All fixed drives + ramdisks:
#          {Drive}:\Users\{USERNAME}\.workbuddy\skills
#          {Drive}:\WorkBuddy\skills
#          {Drive}:\Program Files\WorkBuddy\skills
#          {Drive}:\ProgramData\WorkBuddy\skills
#   8. [LAUNCHER / CLI]   (Get-Command workbuddy / wb -ErrorAction SilentlyContinue)
#          -> Source dir of the executable -> \skills
#
# After detection, we VERIFY by looking for WorkBuddy marker files:
#   - settings.json / config.yaml / workbuddy.db / skills\ (dir exists)
#   - {root}\workbuddy.exe OR {root}\WorkBuddy.exe
#   - {root}\resources\extensions\ OR {root}\extensions\
# =========================================================

param(
    [Parameter(Mandatory = $true)][string]$RepoSlug,
    [Parameter(Mandatory = $false)][string]$SourceZip,
    [Parameter(Mandatory = $false)][string]$SourceDir,
    [Parameter(Mandatory = $false)][string]$Version,
    [switch]$DryRun,
    [switch]$Force,
    [switch]$NoBackup
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Write-Host '=============================================================' -ForegroundColor Cyan
Write-Host ' Agent Skill Dev Standard - Deploy to REAL WorkBuddy Runtime' -ForegroundColor Cyan
Write-Host ' Author: YSir | Ver: 0.0.1 | Date: 2026-08-18' -ForegroundColor DarkCyan
Write-Host '=============================================================' -ForegroundColor Cyan
Write-Host ('  RepoSlug   : {0}' -f $RepoSlug) -ForegroundColor DarkCyan
Write-Host ('  DryRun     : {0}' -f $DryRun.IsPresent) -ForegroundColor DarkCyan
Write-Host ('  Force      : {0}' -f $Force.IsPresent) -ForegroundColor DarkCyan
Write-Host ''

# ---------------------------------------------------------
# Helper: Test if a candidate path is a real WorkBuddy root
# ---------------------------------------------------------
function Test-WorkBuddyRoot {
    param([Parameter(Mandatory)][string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    if (-not (Test-Path -LiteralPath $Path -PathType Container)) { return $false }
    $skillsDir = Join-Path $Path 'skills'
    $hasSkills = (Test-Path -LiteralPath $skillsDir -PathType Container)
    $markers = @(
        (Join-Path $Path 'workbuddy.exe'),
        (Join-Path $Path 'WorkBuddy.exe'),
        (Join-Path $Path 'settings.json'),
        (Join-Path $Path 'config.yaml'),
        (Join-Path $Path 'workbuddy.db'),
        (Join-Path $Path 'resources\extensions'),
        (Join-Path $Path 'extensions'),
        (Join-Path $Path 'packages')
    )
    $hasMarker = $false
    foreach ($m in $markers) { if (Test-Path -LiteralPath $m) { $hasMarker = $true; break } }
    return ($hasSkills -or $hasMarker)
}
function Test-WorkBuddySkillsDir {
    param([Parameter(Mandatory)][string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    if (-not (Test-Path -LiteralPath $Path -PathType Container)) { return $false }
    $parent = Split-Path -Path $Path -Parent
    if (Test-WorkBuddyRoot $parent) { return $true }
    $grandParent = if (-not [string]::IsNullOrEmpty($parent)) { Split-Path -Path $parent -Parent } else { '' }
    if ((-not [string]::IsNullOrEmpty($grandParent)) -and (Test-WorkBuddyRoot $grandParent)) { return $true }
    # Heuristic: any dir named "skills" under a dot-name or company-named dir = valid
    $leaf = Split-Path -Path $Path -Leaf
    if ($leaf -ne 'skills') { return $false }
    return $true
}

# ---------------------------------------------------------
# Phase 1. Build candidate list
# ---------------------------------------------------------
Write-Host '[Phase 1] Building WorkBuddy runtime candidate list' -ForegroundColor Yellow
$candidates = [System.Collections.Generic.List[string]]::new()

if (-not [string]::IsNullOrWhiteSpace($env:WORKBUDDY_SKILL_ROOT)) {
    $candidates.Add($env:WORKBUDDY_SKILL_ROOT)
    Write-Host ('  [1] ENV WORKBUDDY_SKILL_ROOT: {0}' -f $env:WORKBUDDY_SKILL_ROOT) -ForegroundColor DarkCyan
}
if (-not [string]::IsNullOrWhiteSpace($env:WORKBUDDY_ROOT)) {
    $candidates.Add((Join-Path $env:WORKBUDDY_ROOT 'skills'))
    Write-Host ('  [2] ENV WORKBUDDY_ROOT\skills: {0}' -f (Join-Path $env:WORKBUDDY_ROOT 'skills')) -ForegroundColor DarkCyan
}
if (-not [string]::IsNullOrWhiteSpace($env:USERPROFILE)) {
    $dotWb = Join-Path $env:USERPROFILE '.workbuddy'
    $candidates.Add((Join-Path $dotWb 'skills'))
    Write-Host ('  [3] USERPROFILE\.workbuddy\skills: {0}' -f (Join-Path $dotWb 'skills')) -ForegroundColor DarkCyan
    $dotWbAlt = Join-Path $env:USERPROFILE '.work-buddy'
    $candidates.Add((Join-Path $dotWbAlt 'skills'))
}
if (-not [string]::IsNullOrWhiteSpace($env:APPDATA)) {
    $candidates.Add((Join-Path $env:APPDATA 'WorkBuddy\skills'))
    Write-Host ('  [4] APPDATA\WorkBuddy\skills: {0}' -f (Join-Path $env:APPDATA 'WorkBuddy\skills')) -ForegroundColor DarkCyan
    $candidates.Add((Join-Path $env:APPDATA 'Work Buddy\skills'))
}
if (-not [string]::IsNullOrWhiteSpace($env:LOCALAPPDATA)) {
    $candidates.Add((Join-Path $env:LOCALAPPDATA 'Programs\WorkBuddy\resources\skills'))
    $candidates.Add((Join-Path $env:LOCALAPPDATA 'Programs\WorkBuddy\skills'))
    Write-Host ('  [5] LOCALAPPDATA Programs\WorkBuddy: ...resources\skills checked') -ForegroundColor DarkCyan
    $candidates.Add((Join-Path $env:LOCALAPPDATA 'WorkBuddy\skills'))
}
if (-not [string]::IsNullOrWhiteSpace($env:PROGRAMDATA)) {
    $candidates.Add((Join-Path $env:PROGRAMDATA 'WorkBuddy\skills'))
    Write-Host ('  [6] PROGRAMDATA WorkBuddy\skills: {0}' -f (Join-Path $env:PROGRAMDATA 'WorkBuddy\skills')) -ForegroundColor DarkCyan
}

# Registry - Uninstall (HKLM + HKCU)
$regPaths = @(
    'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
)
foreach ($rp in $regPaths) {
    try {
        $items = Get-ItemProperty -Path $rp -ErrorAction SilentlyContinue |
                    Where-Object { ($_.DisplayName -match 'WorkBuddy|Work Buddy') -or ($_.Publisher -match 'WorkBuddy|Buddy|Xiangson|YSir') }
        foreach ($it in $items) {
            $il = $it.InstallLocation
            if (-not [string]::IsNullOrWhiteSpace($il)) {
                $candidates.Add((Join-Path $il 'skills'))
                Write-Host ('  [7] Registry InstallLocation\skills: {0}' -f (Join-Path $il 'skills')) -ForegroundColor DarkCyan
            }
        }
    } catch {}
}

# Drive scan - all logical drives
try {
    $drives = @(Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Root)
    foreach ($d in $drives) {
        if (-not [string]::IsNullOrWhiteSpace($env:USERNAME)) {
            $candidates.Add((Join-Path $d "Users\$($env:USERNAME)\.workbuddy\skills"))
        }
        $candidates.Add((Join-Path $d 'WorkBuddy\skills'))
        $candidates.Add((Join-Path $d 'Program Files\WorkBuddy\skills'))
        $candidates.Add((Join-Path $d 'Program Files (x86)\WorkBuddy\skills'))
        $candidates.Add((Join-Path $d 'ProgramData\WorkBuddy\skills'))
    }
} catch {}

# Launcher CLI
try {
    $cliExes = @('workbuddy', 'wb', 'WorkBuddy')
    foreach ($c in $cliExes) {
        $cmd = Get-Command $c -ErrorAction SilentlyContinue
        if ($null -ne $cmd) {
            $src = Split-Path -Path $cmd.Source -Parent
            $candidates.Add((Join-Path $src 'skills'))
            $candidates.Add((Join-Path (Split-Path -Path $src -Parent) 'skills'))
            Write-Host ('  [8] CLI "{0}" parent\skills: {1}' -f $c, (Join-Path $src 'skills')) -ForegroundColor DarkCyan
        }
    }
} catch {}

# ---------------------------------------------------------
# Phase 2. Verify each candidate; pick first valid
# ---------------------------------------------------------
Write-Host ''
Write-Host '[Phase 2] Verifying WorkBuddy runtime candidates...' -ForegroundColor Yellow
$resolvedSkillsRoot = $null
$hitBy = ''
foreach ($cand in $candidates) {
    if ([string]::IsNullOrWhiteSpace($cand)) { continue }
    if (Test-WorkBuddySkillsDir $cand) {
        $resolvedSkillsRoot = $cand
        $hitBy = 'skills-dir marker'
        break
    }
    $candRoot = Split-Path -Path $cand -Parent
    if (Test-WorkBuddyRoot $cand) {
        $childSkills = Join-Path $cand 'skills'
        if (-not (Test-Path -LiteralPath $childSkills -PathType Container)) {
            if (-not $DryRun) {
                try { New-Item -ItemType Directory -Path $childSkills -Force | Out-Null } catch {}
            }
        }
        $resolvedSkillsRoot = $childSkills
        $hitBy = 'workbuddy-root (auto-created skills\)'
        break
    }
}

# Final fallback: if candidate looks like a skills dir already (USERPROFILE\.workbuddy exists but skills\ doesn't)
if ($null -eq $resolvedSkillsRoot) {
    Write-Host ''
    Write-Warning '  No 100%-sure WorkBuddy runtime found. Attempting USERPROFILE\.workbuddy soft-create...'
    $soft = Join-Path $env:USERPROFILE '.workbuddy\skills'
    $softRoot = Join-Path $env:USERPROFILE '.workbuddy'
    if (Test-Path -LiteralPath $softRoot -PathType Container) {
        if (-not $DryRun) { New-Item -ItemType Directory -Path $soft -Force | Out-Null -ErrorAction SilentlyContinue }
        if (Test-Path -LiteralPath $soft -PathType Container) {
            $resolvedSkillsRoot = $soft
            $hitBy = 'soft-match: USERPROFILE\.workbuddy (skills\ newly created)'
        }
    }
}

# ---------------------------------------------------------
# Phase 3. Not installed -> EXIT with actionable error
# ---------------------------------------------------------
if ($null -eq $resolvedSkillsRoot) {
    Write-Host ''
    Write-Host '=============================================================' -ForegroundColor Red
    Write-Host ' [ABORT] WorkBuddy is NOT detected on this machine.' -ForegroundColor Red
    Write-Host '=============================================================' -ForegroundColor Red
    Write-Host ''
    Write-Host '  Search order exhausted:' -ForegroundColor Yellow
    Write-Host '    1. $env:WORKBUDDY_SKILL_ROOT / $env:WORKBUDDY_ROOT' -ForegroundColor DarkYellow
    Write-Host '    2. $env:USERPROFILE\.workbuddy\ (C:\Users\YS\.workbuddy\ ... D:\Users\YS\.workbuddy\ etc.)' -ForegroundColor DarkYellow
    Write-Host '    3. $env:APPDATA\WorkBuddy\  $env:LOCALAPPDATA\Programs\WorkBuddy\' -ForegroundColor DarkYellow
    Write-Host '    4. HKLM/HKCU Uninstall -> InstallLocation' -ForegroundColor DarkYellow
    Write-Host '    5. All drives: \Users\<YOU>\.workbuddy\  \WorkBuddy\  \Program Files\WorkBuddy\' -ForegroundColor DarkYellow
    Write-Host '    6. workbuddy.exe / wb CLI in PATH' -ForegroundColor DarkYellow
    Write-Host ''
    Write-Host '  Remediation steps (pick one):' -ForegroundColor Green
    Write-Host '    (a) Install WorkBuddy first, then re-run this script.' -ForegroundColor Green
    Write-Host '    (b) OR manually set env before run:' -ForegroundColor Green
    Write-Host '          $env:WORKBUDDY_SKILL_ROOT="D:\real\WorkBuddy\skills"' -ForegroundColor Green
    Write-Host '          .\scripts\deploy_to_workbuddy.ps1 -RepoSlug xxx' -ForegroundColor Green
    Write-Host ''
    Write-Host '  Nothing was written to disk.' -ForegroundColor Gray
    exit 2
}

Write-Host ('  [OK] Resolved WorkBuddy Skills Root (by {0})' -f $hitBy) -ForegroundColor Green
Write-Host ('      Path = {0}' -f $resolvedSkillsRoot) -ForegroundColor Green
Write-Host ''

# ---------------------------------------------------------
# Phase 4. Source validation
# ---------------------------------------------------------
Write-Host '[Phase 3] Source preparation' -ForegroundColor Yellow
$tmpExpand = $null
if (-not [string]::IsNullOrWhiteSpace($SourceZip)) {
    if (-not (Test-Path -LiteralPath $SourceZip -PathType Leaf)) {
        Write-Error ('Source ZIP not found: {0}' -f $SourceZip)
        exit 3
    }
    $tmpExpand = Join-Path $env:TEMP ('wb_deploy_' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmpExpand -Force | Out-Null
    Write-Host ('  Expanding ZIP -> {0} ...' -f $tmpExpand) -ForegroundColor DarkCyan
    Expand-Archive -LiteralPath $SourceZip -DestinationPath $tmpExpand -Force
    $SourceDir = $tmpExpand
}
if ([string]::IsNullOrWhiteSpace($SourceDir)) {
    # Default: current repo root
    $SourceDir = (Get-Location).Path
    Write-Host ('  SourceDir omitted; using CWD = {0}' -f $SourceDir) -ForegroundColor DarkCyan
}
if (-not (Test-Path -LiteralPath $SourceDir -PathType Container)) {
    Write-Error ('SourceDir not found: {0}' -f $SourceDir)
    exit 3
}
$skillMarker = Join-Path $SourceDir 'SKILL.md'
if (-not (Test-Path -LiteralPath $skillMarker -PathType Leaf)) {
    Write-Error ('Source validation FAIL: SKILL.md not found directly inside SourceDir. Unzip/expand level incorrect?')
    Write-Host ('  Expected: {0}\SKILL.md' -f $SourceDir) -ForegroundColor Gray
    exit 4
}

# ---------------------------------------------------------
# Phase 5. Deploy (backup -> copy -> verify)
# ---------------------------------------------------------
$installDir = Join-Path $resolvedSkillsRoot $RepoSlug
Write-Host ''
Write-Host '[Phase 4] Deploy target' -ForegroundColor Yellow
Write-Host ('  Install dir: {0}' -f $installDir) -ForegroundColor Cyan
Write-Host ('  From       : {0}' -f $SourceDir) -ForegroundColor Cyan
Write-Host ''

if ($DryRun) {
    Write-Host '  DRY-RUN mode. No file system changes.' -ForegroundColor Magenta
    Write-Host ('  Would COPY: {0}\*  ->  {1}\' -f $SourceDir, $installDir) -ForegroundColor Magenta
    if ($null -ne $tmpExpand) { Remove-Item -LiteralPath $tmpExpand -Recurse -Force -ErrorAction SilentlyContinue }
    Write-Host ''
    Write-Host '[SUMMARY] DRY-RUN success - no changes made.' -ForegroundColor Green
    Write-Host ('  Detected WorkBuddy Skills Root: {0}' -f $resolvedSkillsRoot) -ForegroundColor Green
    Write-Host ('  Would install to:                {0}' -f $installDir) -ForegroundColor Green
    exit 0
}

# Backup existing (keep 1 copy, unless -NoBackup)
# Robust fallback chain: Move-Item -> Copy-Item + Remove-Item -> Skip backup with -NoBackup override
$backupPerformed = $false
if ((Test-Path -LiteralPath $installDir -PathType Container) -and (-not $NoBackup)) {
    $backupDir = Join-Path $resolvedSkillsRoot ('{0}.bak_{1}' -f $RepoSlug, (Get-Date -Format 'yyyyMMdd_HHmmss'))
    Write-Host ('  [Backup] Existing install found. Moving -> {0}' -f $backupDir) -ForegroundColor DarkCyan
    try {
        Move-Item -LiteralPath $installDir -Destination $backupDir -Force -ErrorAction Stop
        $backupPerformed = $true
    } catch {
        Write-Warning ('  [Backup] Move-Item failed: {0}' -f $_.Exception.Message)
        Write-Warning '  [Backup] Fallback 1: Copy-Item recursively then remove...'
        try {
            Copy-Item -LiteralPath $installDir -Destination $backupDir -Recurse -Force -ErrorAction Stop
            Remove-Item -LiteralPath $installDir -Recurse -Force -ErrorAction Stop
            $backupPerformed = $true
        } catch {
            Write-Warning ('  [Backup] Fallback 1 also failed: {0}' -f $_.Exception.Message)
            Write-Warning '  [Backup] Fallback 2: Skip backup entirely (continue deploy without backup; add -NoBackup to suppress this warning)'
        }
    }
}
# Clean install if target exists AND -Force
if ((Test-Path -LiteralPath $installDir -PathType Container) -and $Force) {
    Remove-Item -LiteralPath $installDir -Recurse -Force
}
if (-not (Test-Path -LiteralPath $installDir -PathType Container)) {
    New-Item -ItemType Directory -Path $installDir -Force | Out-Null
}

# Copy files (robust Get-ChildItem enumeration - same pattern as build_release.ps1 Stage3)
Write-Host '  Copying files ...' -ForegroundColor DarkCyan
$srcLen = $SourceDir.TrimEnd('\','/').Length
$copiedFiles = 0
$copiedDirs  = 0
Get-ChildItem -LiteralPath $SourceDir -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
    $abs  = $_.FullName
    $rel  = $abs.Substring($srcLen).TrimStart('\','/')
    $dest = Join-Path $installDir $rel
    $destParent = [System.IO.Path]::GetDirectoryName($dest)
    if (-not (Test-Path -LiteralPath $destParent -PathType Container)) {
        New-Item -ItemType Directory -Path $destParent -Force | Out-Null
        $copiedDirs++
    }
    Copy-Item -LiteralPath $abs -Destination $dest -Force -ErrorAction Stop
    $copiedFiles++
}
Write-Host ('    Copied: {0} files, {1} sub-directories created' -f $copiedFiles, $copiedDirs) -ForegroundColor DarkGreen

# Verify 4 key anchors
$anchors = @(
    (Join-Path $installDir 'SKILL.md'),
    (Join-Path $installDir 'package.json'),
    (Join-Path $installDir 'README.md'),
    (Join-Path $installDir 'scripts\release-file-policy.psd1')
)
$missing = 0
foreach ($a in $anchors) {
    if (Test-Path -LiteralPath $a) {
        Write-Host ('    + anchor OK: {0}' -f $a.Substring($installDir.Length + 1)) -ForegroundColor DarkGreen
    } else {
        Write-Host ('    - anchor MISSING: {0}' -f $a.Substring($installDir.Length + 1)) -ForegroundColor Red
        $missing++
    }
}

# Cleanup
if ($null -ne $tmpExpand) { Remove-Item -LiteralPath $tmpExpand -Recurse -Force -ErrorAction SilentlyContinue }

# ---------------------------------------------------------
# Summary
# ---------------------------------------------------------
Write-Host ''
Write-Host '=============================================================' -ForegroundColor Magenta
if ($missing -eq 0) {
    Write-Host ' DEPLOY SUCCESS.' -ForegroundColor Green
    Write-Host ('  Installed at : {0}' -f $installDir) -ForegroundColor Green
    Write-Host ('  RepoSlug     : {0}' -f $RepoSlug) -ForegroundColor Green
    if (-not [string]::IsNullOrWhiteSpace($Version)) {
        Write-Host ('  Version      : {0}' -f $Version) -ForegroundColor Green
    }
    Write-Host ''
    Write-Host '  Next steps:' -ForegroundColor Yellow
    Write-Host '    * Restart WorkBuddy, or run skill scan / reload inside IDE.' -ForegroundColor Yellow
    Write-Host ('    * Inside WorkBuddy / Trae / Codex: open skills and confirm "{0}" loaded.' -f $RepoSlug) -ForegroundColor Yellow
    exit 0
} else {
    Write-Host (' DEPLOY PARTIAL. {0} anchor files MISSING. Inspect {1}.' -f $missing, $installDir) -ForegroundColor Red
    exit 5
}
