# =========================================
# scripts/self_check.ps1
# =========================================
# Author: YSir
# Version: 0.0.1
# Date: 2026-08-18
# Copyright: Copyright (c) 2026 YSir. All rights reserved.
# License: GNU AGPLv3
# =========================================
# Purpose:
#   Strict-mode full release-chain gate (45 checks).
#   Covers: Env (5) + Files (17) + Meta (9) + Docs (5) +
#           Script headers (7) + Python (2).
#   MUST reach 45/45 PASS before any release.
#
# Usage:
#   .\scripts\self_check.ps1
#   .\scripts\self_check.ps1 -Verbose
#   .\scripts\self_check.ps1 -SkipBuild
#
# Exit codes:
#   0 = 45/45 PASS
#   1 = at least 1 FAIL
#
# Frozen notice:
#   Header metadata, target check count (45), group counts,
#   and exit code conventions are FROZEN. DO NOT reduce check
#   count or relax any FAIL -> PASS criteria.
# =========================================

[CmdletBinding()]
param(
    [switch]$SkipBuild = $false
)

# ---------- 0. Init ----------
$SCRIPT_FILE = $MyInvocation.MyCommand.Path
$SCRIPT_DIR  = Split-Path -Parent $SCRIPT_FILE
$REPO_ROOT   = Split-Path -Parent $SCRIPT_DIR
Set-Location $REPO_ROOT -ErrorAction Stop

$POLICY_PATH = Join-Path $SCRIPT_DIR 'release-file-policy.psd1'
if (-not (Test-Path -LiteralPath $POLICY_PATH)) {
    throw ('[FATAL] policy file missing: {0}' -f $POLICY_PATH)
}
$POLICY = Import-PowerShellDataFile -LiteralPath $POLICY_PATH

# SSOT project metadata (single source of truth for all meta checks)
$SSOT_PATH = Join-Path $SCRIPT_DIR 'project-meta.psd1'
$SSOT_OK = Test-Path -LiteralPath $SSOT_PATH
$SSOT_META = $null
if ($SSOT_OK) {
    try { $SSOT_META = Import-PowerShellDataFile -LiteralPath $SSOT_PATH } catch { $SSOT_META = $null }
}

$script:TOTAL = 0
$script:PASS  = 0
$script:FAIL  = 0
$script:FAILURE_LIST = [System.Collections.Generic.List[string]]::new()

function Write-CheckResult {
    param(
        [Parameter(Mandatory=$true)][string]$Id,
        [Parameter(Mandatory=$true)][string]$Title,
        [Parameter(Mandatory=$true)][bool]$Ok,
        [string]$Detail = ''
    )
    $script:TOTAL++
    if ($Ok) {
        $script:PASS++
        $line = '  [{0}] PASS - {1}' -f $Id, $Title
        Write-Host $line -ForegroundColor Green
        if (($Detail -ne '') -and ($VerbosePreference -ne 'SilentlyContinue')) {
            Write-Host ('         -> {0}' -f $Detail) -ForegroundColor DarkGray
        }
    } else {
        $script:FAIL++
        $script:FAILURE_LIST.Add(('[{0}] {1} | {2}' -f $Id, $Title, $Detail))
        $line = '  [{0}] FAIL - {1}' -f $Id, $Title
        Write-Host $line -ForegroundColor Red
        if ($Detail -ne '') {
            Write-Host ('         !> {0}' -f $Detail) -ForegroundColor DarkRed
        }
    }
}

function Test-FileHeaderMeta {
    param(
        [Parameter(Mandatory=$true)][string]$RelPath,
        [Parameter(Mandatory=$true)][string[]]$RequiredTokens,
        [bool]$IsPython = $false
    )
    $abs = Join-Path $REPO_ROOT $RelPath
    if (-not (Test-Path -LiteralPath $abs -PathType Leaf)) {
        return @{ Ok = $false; Detail = ('File missing: {0}' -f $abs) }
    }
    try {
        $content = Get-Content -LiteralPath $abs -Raw -Encoding UTF8
        $allFound = $true
        $missing  = [System.Collections.Generic.List[string]]::new()
        foreach ($tok in $RequiredTokens) {
            if ($content -match [regex]::Escape($tok)) {
                continue
            }
            $allFound = $false
            $missing.Add($tok)
        }
        if ($allFound) {
            return @{ Ok = $true; Detail = 'All header meta injected' }
        }
        return @{ Ok = $false; Detail = ('Missing tokens: {0}' -f ($missing -join ', ')) }
    } catch {
        return @{ Ok = $false; Detail = ('Read exception: {0}' -f $_.Exception.Message) }
    }
}

Write-Host ''
Write-Host '=============================================================' -ForegroundColor Magenta
Write-Host ' Agent Skill Dev Standard - Strict Self-Check (45 gates)' -ForegroundColor Magenta
Write-Host (' Author: {0} | Ver: {1} | Date: {2}' -f $(if($SSOT_META){$SSOT_META.Legal.author}else{'YSir'}), $(if($SSOT_META){$SSOT_META.Version.semantic}else{'0.0.1'}), $(if($SSOT_META){$SSOT_META.Version.date}else{'2026-08-14'})) -ForegroundColor DarkMagenta
Write-Host '=============================================================' -ForegroundColor Magenta
Write-Host ('  Repo root : {0}' -f $REPO_ROOT)
Write-Host ('  Policy    : {0}' -f $POLICY_PATH)
Write-Host ('  SSOT      : {0}' -f $(if($SSOT_META){('LOADED scripts/project-meta.psd1 (strict {0} targets)' -f $SSOT_META.Targets.Count)}else{'MISSING - required for STRICT 45 gates'})) -ForegroundColor $(if($SSOT_META){'DarkCyan'}else{'Yellow'})
Write-Host ('  SkipBuild : {0}' -f $SkipBuild)
Write-Host ''

# =========================================================
# Group 1: Environment (ENV-*) -> 5 items
# =========================================================
Write-Host '[Group 1] Environment (indirect: run check_env.ps1) = 5 checks' -ForegroundColor Yellow

& (Join-Path $REPO_ROOT 'check_env.ps1') -StrictMode:$true | Out-Null
$envExit = $LASTEXITCODE

Write-CheckResult -Id 'ENV-1' -Title 'check_env.ps1 exit code 0' -Ok ($envExit -eq 0) `
    -Detail ('Actual exit code: {0}' -f $envExit)

# ENV-2 Python >= 3.9 standalone
try {
    $py = & python --version 2>&1
    $ok = ($LASTEXITCODE -eq 0) -and ($py -match 'Python 3\.(\d+)') -and ([int]$Matches[1] -ge 9)
    Write-CheckResult -Id 'ENV-2' -Title ('Python >= 3.9 (detected: {0})' -f $py.Trim()) -Ok $ok
} catch {
    Write-CheckResult -Id 'ENV-2' -Title 'Python >= 3.9' -Ok $false -Detail ('Ex: ' + $_.Exception.Message)
}

# ENV-3 Node >= 16
try {
    $nd = & node --version 2>&1
    $ok = ($LASTEXITCODE -eq 0) -and ($nd -match 'v(\d+)\.') -and ([int]$Matches[1] -ge 16)
    Write-CheckResult -Id 'ENV-3' -Title ('Node >= 16 (detected: {0})' -f $nd.Trim()) -Ok $ok
} catch {
    Write-CheckResult -Id 'ENV-3' -Title 'Node >= 16' -Ok $false -Detail ('Ex: ' + $_.Exception.Message)
}

# ENV-4 PS >= 5
$psv = $PSVersionTable.PSVersion
Write-CheckResult -Id 'ENV-4' -Title ('PowerShell >= 5 (current: {0})' -f $psv) -Ok ($psv.Major -ge 5)

# ENV-5 Git available
try {
    $gv = & git --version 2>&1
    $ok = ($LASTEXITCODE -eq 0)
    Write-CheckResult -Id 'ENV-5' -Title ('Git available (detected: {0})' -f $gv.Trim()) -Ok $ok
} catch {
    Write-CheckResult -Id 'ENV-5' -Title 'Git available' -Ok $false -Detail ('Ex: ' + $_.Exception.Message)
}
Write-Host ''

# =========================================================
# Group 2: Key file existence (FILE-*) -> 17 items
# =========================================================
Write-Host '[Group 2] Key file existence (17 items)' -ForegroundColor Yellow

$FILE_LIST = [System.Collections.Generic.List[string]]::new()
$fileArr = @(
    'SKILL.md',
    'SKILL_PUBLIC.md',
    'README.md',
    'CHANGELOG.md',
    'check_env.ps1',
    'package.json',
    'tsconfig.json',
    '.env.example',
    'LICENSE.md',
    'COPYRIGHT-AND-ATTRIBUTION.md',
    (Join-Path 'src' 'extension.ts'),
    (Join-Path 'scripts' 'build_release.ps1'),
    (Join-Path 'scripts' 'verify_release.ps1'),
    (Join-Path 'scripts' 'deploy_to_workbuddy.ps1'),
    (Join-Path 'scripts' 'generate_skill_public.py'),
    (Join-Path 'scripts' 'project-meta.psd1'),
    (Join-Path 'docs' 'diagrams.md')
)
foreach ($f in $fileArr) { $FILE_LIST.Add($f) }

for ($i = 0; $i -lt $FILE_LIST.Count; $i++) {
    $rel = $FILE_LIST[$i]
    $abs = Join-Path $REPO_ROOT $rel
    $id = 'FILE-{0:D2}' -f ($i + 1)
    $ok = Test-Path -LiteralPath $abs -PathType Leaf
    $len = if ($ok) { (Get-Item -LiteralPath $abs).Length } else { 0 }
    Write-CheckResult -Id $id -Title ('Exists: {0}' -f $rel) -Ok $ok `
        -Detail ('Size = {0} bytes' -f $len)
}
Write-Host ''

# =========================================================
# Group 3: Metadata consistency (META-*) -> 9 items
# =========================================================
Write-Host '[Group 3] Metadata consistency (SKILL vs package vs SSOT cross-check) = 9 items' -ForegroundColor Yellow

try {
    $skillRaw = Get-Content -LiteralPath (Join-Path $REPO_ROOT 'SKILL.md') -Raw -Encoding UTF8
} catch { $skillRaw = '' }
try {
    $pkg = Get-Content -LiteralPath (Join-Path $REPO_ROOT 'package.json') -Raw -Encoding UTF8 | ConvertFrom-Json
} catch { $pkg = $null }
try {
    $changelogRaw = Get-Content -LiteralPath (Join-Path $REPO_ROOT 'CHANGELOG.md') -Raw -Encoding UTF8
} catch { $changelogRaw = '' }

# Parse SKILL.md frontmatter version
$skillVersion = 'UNKNOWN'
if ($skillRaw -match '(?ms)^---\s*$(.*?)^---\s*$') {
    $fm = $Matches[1]
    if ($fm -match '(?m)^version\s*:\s*([^\s#]+)') {
        $skillVersion = $Matches[1].Trim().Trim("'").Trim('"')
    }
}

# META-1 SKILL.md version == package.json version
$pkgVersion = if ($pkg) { $pkg.version } else { 'MISSING' }
Write-CheckResult -Id 'META-1' -Title `
    ('SKILL.md version({0}) == package version({1})' -f $skillVersion, $pkgVersion) `
    -Ok ($skillVersion -eq $pkgVersion) `
    -Detail 'All 4 places (skill/pkg/changelog/ext.ts) must sync before release'

# META-2 CHANGELOG contains [v{version}] near top
$changelogVersionTag = '[v{0}]' -f $skillVersion
$hasChangelogVer = ($changelogRaw -match [regex]::Escape($changelogVersionTag))
Write-CheckResult -Id 'META-2' -Title `
    ('CHANGELOG.md top contains entry {0}' -f $changelogVersionTag) `
    -Ok $hasChangelogVer -Detail 'Keep-a-Changelog style: newest on top'

# META-3 package name == policy RepoSlug
$slugFromPolicy = $POLICY.RepoSlug
$pkgName = if ($pkg) { $pkg.name } else { 'MISSING' }
Write-CheckResult -Id 'META-3' -Title `
    ('package.json name({0}) == policy slug({1})' -f $pkgName, $slugFromPolicy) `
    -Ok ($pkgName -eq $slugFromPolicy)

# META-4 extension.ts FROZEN_META.version == skillVersion
$extPath = Join-Path $REPO_ROOT (Join-Path 'src' 'extension.ts')
$extVer = 'UNKNOWN'
if (Test-Path -LiteralPath $extPath) {
    $extRaw = Get-Content -LiteralPath $extPath -Raw -Encoding UTF8
    if ($extRaw -match "version\s*:\s*'([^']+)'") {
        $extVer = $Matches[1]
    }
}
Write-CheckResult -Id 'META-4' -Title `
    ('extension.ts FROZEN_META.version({0}) == SKILL({1})' -f $extVer, $skillVersion) `
    -Ok ($extVer -eq $skillVersion)

# META-5 SKILL.md author == YSir (fixed copyright holder)
$skillAuthor = 'UNKNOWN'
if ($skillRaw -match '(?m)^author\s*:\s*([^\r\n#]+)') {
    $skillAuthor = $Matches[1].Trim()
}
Write-CheckResult -Id 'META-5' -Title `
    ('SKILL.md author({0}) == fixed holder(YSir)' -f $skillAuthor) `
    -Ok ($skillAuthor -eq 'YSir')

# META-6 COPYRIGHT file mentions YSir
$cpPath = Join-Path $REPO_ROOT 'COPYRIGHT-AND-ATTRIBUTION.md'
$cpOk = $false
$cpDetail = ''
if (Test-Path -LiteralPath $cpPath) {
    $cpRaw = Get-Content -LiteralPath $cpPath -Raw -Encoding UTF8
    $cpOk = ($cpRaw -match 'YSir')
    $cpDetail = if ($cpOk) { 'YSir attribution found' } else { 'YSir string NOT found in COPYRIGHT file' }
} else {
    $cpDetail = 'COPYRIGHT file missing'
}
Write-CheckResult -Id 'META-6' -Title 'COPYRIGHT-AND-ATTRIBUTION.md contains YSir' -Ok $cpOk -Detail $cpDetail

# META-7 SSOT project-meta.psd1 exists AND Import-PowerShellDataFile OK
Write-CheckResult -Id 'META-7' -Title 'SSOT project-meta.psd1 exists + parseable' -Ok $([bool]$SSOT_META) `
    -Detail $(if ($SSOT_META) { ('Version={0} ({1}), Targets={2}, gateCount={3}' -f $SSOT_META.Version.semantic,$SSOT_META.Version.date,$SSOT_META.Targets.Count,$SSOT_META.Strict.gateCount) } else { 'FAIL: SSOT missing or unparseable' })

# META-8 / META-9: run verify-project-meta.ps1 AsSelfCheckGroup
$verifyResult = $null
$verifyOk = $false
$meta8Ok = $false; $meta8Detail = ''
$meta9Ok = $false; $meta9Detail = ''
try {
    $verifyScript = Join-Path $SCRIPT_DIR 'verify-project-meta.ps1'
    if (Test-Path -LiteralPath $verifyScript) {
        $verifyResult = & $verifyScript -AsSelfCheckGroup -ErrorAction Stop
        if ($verifyResult -and $verifyResult.Items) {
            foreach ($it in $verifyResult.Items) {
                if ($it.Id -eq 'META-8') { $meta8Ok = [bool]$it.Ok; $meta8Detail = $it.Detail }
                if ($it.Id -eq 'META-9') { $meta9Ok = [bool]$it.Ok; $meta9Detail = $it.Detail }
            }
            $verifyOk = ($meta8Ok -and $meta9Ok)
        }
    } else { $meta8Detail='verify-project-meta.ps1 MISSING'; $meta9Detail='verify-project-meta.ps1 MISSING' }
} catch {
    $meta8Detail = ('exception: {0}' -f $_.Exception.Message)
    $meta9Detail = ('exception: {0}' -f $_.Exception.Message)
}
$meta8Count = if($SSOT_META){$SSOT_META.Targets.Count}else{26}
Write-CheckResult -Id 'META-8' -Title ('SSOT {0} Targets ALL header injection matches' -f $meta8Count) -Ok $meta8Ok -Detail $(if($meta8Detail){$meta8Detail}else{('{0}/{0} PASS' -f $meta8Count)})
Write-CheckResult -Id 'META-9' -Title 'SSOT <-> SKILL.md <-> package <-> FROZEN_META cross-check' -Ok $meta9Ok -Detail $(if($meta9Detail){$meta9Detail}else{'SSOT consistent'})

Write-Host ''

# =========================================================
# Group 4: README docs navigation reachable (DOC-*) -> 5 items
# =========================================================
Write-Host '[Group 4] README docs navigation + file existence (5 items)' -ForegroundColor Yellow

$readmePath = Join-Path $REPO_ROOT 'README.md'
$readmeRaw = if (Test-Path -LiteralPath $readmePath) {
    Get-Content -LiteralPath $readmePath -Raw -Encoding UTF8
} else { '' }

$DOC_NAV = [System.Collections.Generic.List[string]]::new()
$navArr = @(
    'SKILL.md',
    'CHANGELOG.md',
    (Join-Path 'docs' 'usage.md'),
    (Join-Path 'docs' 'architecture-and-flow.md'),
    (Join-Path 'docs' 'publish-deploy-handbook.md')
)
foreach ($d in $navArr) { $DOC_NAV.Add($d) }

for ($i = 0; $i -lt $DOC_NAV.Count; $i++) {
    $rel = $DOC_NAV[$i]
    $relFwd = $rel -replace '\\', '/'
    $relBwd = $rel -replace '/', '\'
    $id = 'DOC-{0:D2}' -f ($i + 1)
    $fileExist = Test-Path -LiteralPath (Join-Path $REPO_ROOT $rel) -PathType Leaf
    # README Markdown uses fwd-slash links, but accept both for safety
    $matchFwd = ($readmeRaw -match [regex]::Escape($relFwd))
    $matchBwd = ($readmeRaw -match [regex]::Escape($relBwd))
    $linkExist = ($matchFwd -or $matchBwd)
    $ok = ($fileExist -and $linkExist)
    $detail = if ($ok) { 'File exists AND README contains nav link' } `
              else { ('fileExist={0}, linkInReadme={1} (fwd={2}, bwd={3})' -f $fileExist, $linkExist, $matchFwd, $matchBwd) }
    Write-CheckResult -Id $id -Title ('README nav + file exists: {0}' -f $rel) -Ok $ok -Detail $detail
}
Write-Host ''

# =========================================================
# Group 5: Entry script header metadata (SCRIPT-*) -> 7 items
# =========================================================
Write-Host '[Group 5] Entry script header meta completeness (7 items)' -ForegroundColor Yellow

if ($SSOT_META) {
    $REQUIRED_META = @(
        ('Author: '    + $SSOT_META.Legal.author),
        ('Version: '   + $SSOT_META.Version.semantic),
        ('Date: '      + $SSOT_META.Version.date),
        ('Copyright: ' + $SSOT_META.Legal.copyrightText)
    )
} else {
    $REQUIRED_META = @('Author: YSir', 'Version: 0.0.1', 'Date: 2026-08-14', 'Copyright: Copyright (c) 2026 YSir. All rights reserved.')
}
$SCRIPT_CHECKS = $POLICY.EntryScripts
for ($i = 0; $i -lt $SCRIPT_CHECKS.Count; $i++) {
    $rel = $SCRIPT_CHECKS[$i]
    $id = 'SCRIPT-{0:D2}' -f ($i + 1)
    $r = Test-FileHeaderMeta -RelPath $rel -RequiredTokens $REQUIRED_META
    Write-CheckResult -Id $id -Title ('Header meta complete: {0}' -f $rel) -Ok $r.Ok -Detail $r.Detail
}
Write-Host ''

# =========================================================
# Group 6: Key Python script headers + runnable (PY-*) -> 2 items
# =========================================================
Write-Host '[Group 6] Key Python generator header integrity (2 items)' -ForegroundColor Yellow

if ($SSOT_META) {
    $PY_REQUIRED = @(
        ('Author: '    + $SSOT_META.Legal.author),
        ('Version: '   + $SSOT_META.Version.semantic),
        ('Date: '      + $SSOT_META.Version.date),
        ('Copyright: ' + $SSOT_META.Legal.copyrightText)
    )
} else {
    $PY_REQUIRED = @('Author: YSir', 'Version: 0.0.1', 'Date: 2026-08-14', 'Copyright: Copyright (c) 2026 YSir. All rights reserved.')
}
for ($i = 0; $i -lt $POLICY.PythonKeyScripts.Count; $i++) {
    $rel = $POLICY.PythonKeyScripts[$i]
    $id = 'PY-{0:D2}' -f ($i + 1)
    $r = Test-FileHeaderMeta -RelPath $rel -RequiredTokens $PY_REQUIRED -IsPython $true
    Write-CheckResult -Id $id -Title ('Header meta + integrity: {0}' -f $rel) -Ok $r.Ok -Detail $r.Detail
}
# PY-02: Verify generator runs end-to-end without error (default mode: regenerate SKILL_PUBLIC.md)
$pyRel02 = $POLICY.SkillPublicGenerator.ScriptPath
$pyFull02 = Join-Path $REPO_ROOT $pyRel02
try {
    Push-Location $REPO_ROOT
    & python $pyFull02 *>$null
    $code = $LASTEXITCODE
    Pop-Location
    $runnable = ($code -eq 0)
    $rMsg = if ($runnable) { 'python SKILL_PUBLIC generator ran OK (exit 0)' } else { ('generator exited with code {0}' -f $code) }
} catch {
    try { Pop-Location } catch {}
    $runnable = $false
    $rMsg = ('exception: {0}' -f $_.Exception.Message)
}
Write-CheckResult -Id 'PY-02' -Title ('Generator runnable: {0}' -f $pyRel02) -Ok $runnable -Detail $rMsg
Write-Host ''

# =========================================================
# Summary
# =========================================================
Write-Host '=============================================================' -ForegroundColor Magenta
Write-Host ('  SELF_CHECK total: TOTAL={0} | PASS={1} | FAIL={2}' -f $TOTAL, $PASS, $FAIL) -ForegroundColor Magenta
Write-Host '=============================================================' -ForegroundColor Magenta

if ($TOTAL -ne 45) {
    Write-Warning ('Check count != 45 (actual={0}). Possible unauthorized modification.' -f $TOTAL)
}

if ($FAIL -gt 0) {
    Write-Host ''
    Write-Host '[FAIL] FAIL items list:' -ForegroundColor DarkRed
    foreach ($item in $FAILURE_LIST) {
        Write-Host ('    {0}' -f $item) -ForegroundColor Red
    }
    Write-Host ''
    Write-Host ('[ERROR] Strict self-check NOT passed ({0}/{1} PASS). Fix FAIL items above then retry.' -f $PASS, $TOTAL) -ForegroundColor Red
    exit 1
}

Write-Host ''
Write-Host ('[OK] SELF_CHECK ({0}/{1} PASS). Strict gate fully passed. Proceed to build_release.ps1.' -f $PASS, $TOTAL) -ForegroundColor Green
exit 0
