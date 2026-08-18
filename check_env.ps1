# =========================================
# check_env.ps1
# =========================================
# Author: YSir
# Version: 0.0.1
# Date: 2026-08-18
# Copyright: Copyright (c) 2026 YSir. All rights reserved.
# License: GNU AGPLv3
# =========================================
# Purpose:
#   Environment self-check. Verifies:
#     - PowerShell / Python / Node / Git versions
#     - Key files existence (24 files)
#     - .env loading, write-scope boundary
#   Entry point of Phase P0.
#   scripts/self_check.ps1 will re-invoke this.
#
# Usage:
#   .\check_env.ps1
#   .\check_env.ps1 -StrictMode:$false
#
# Exit codes:
#   0 = all PASS
#   1 = at least 1 FAIL (Strict mode enforces exit code 1)
#
# Frozen notice:
#   Header metadata, check item count/order, and exit code
#   conventions are FROZEN. No unauthorized modification.
# =========================================

[CmdletBinding()]
param(
    [switch]$StrictMode = $true,
    [switch]$InvokeMetaSkillWhatIf = $false,
    [switch]$InvokeDocsSkillSync = $false
)

# ---------- 0. Constants ----------
$REQUIRED_FILES = [System.Collections.Generic.List[string]]::new()
$items = @(
    'SKILL.md',
    'README.md',
    'CHANGELOG.md',
    'package.json',
    'tsconfig.json',
    '.env.example',
    '.gitignore',
    '.vscodeignore',
    'LICENSE.md',
    'LICENSE.zh-CN.md',
    'COPYRIGHT-AND-ATTRIBUTION.md',
    'INTERNAL-USE-NOTICE.zh-CN.md',
    (Join-Path 'src' 'extension.ts'),
    (Join-Path 'scripts' 'self_check.ps1'),
    (Join-Path 'scripts' 'build_release.ps1'),
    (Join-Path 'scripts' 'verify_release.ps1'),
    (Join-Path 'scripts' 'generate_skill_public.py'),
    (Join-Path 'scripts' 'release-file-policy.psd1'),
    (Join-Path 'docs' 'usage.md'),
    (Join-Path 'docs' 'architecture-and-flow.md'),
    (Join-Path 'docs' 'operations-runbook.md'),
    (Join-Path 'docs' 'release.md'),
    (Join-Path 'docs' 'publish-deploy-handbook.md'),
    (Join-Path 'docs' 'diagrams.md')
)
foreach ($it in $items) { $REQUIRED_FILES.Add($it) }

$SCRIPT_ROOT = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $SCRIPT_ROOT -ErrorAction Stop

$script:TOTAL = 0
$script:PASS  = 0
$script:FAIL  = 0
$script:FAILURES = [System.Collections.Generic.List[string]]::new()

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
        if ($Detail -and $PSBoundParameters.ContainsKey('Verbose')) {
            Write-Host ('         -> {0}' -f $Detail) -ForegroundColor DarkGray
        }
    } else {
        $script:FAIL++
        $script:FAILURES.Add(('[{0}] {1} | {2}' -f $Id, $Title, $Detail))
        $line = '  [{0}] FAIL - {1}' -f $Id, $Title
        Write-Host $line -ForegroundColor Red
        if ($Detail) {
            Write-Host ('         !> {0}' -f $Detail) -ForegroundColor DarkRed
        }
    }
}

Write-Host ''
Write-Host '=========================================' -ForegroundColor Cyan
Write-Host ' Agent Skill Dev Standard - Env Check' -ForegroundColor Cyan
Write-Host ' Author: YSir | Ver: 0.0.1 | Date: 2026-08-18' -ForegroundColor DarkCyan
Write-Host '=========================================' -ForegroundColor Cyan
Write-Host ('  StrictMode : {0}' -f $StrictMode)
Write-Host ('  WorkingDir : {0}' -f $SCRIPT_ROOT)
Write-Host ''

# ---------- Group 1: Runtime versions ----------
Write-Host '[Group 1] Runtime version checks (5 items)' -ForegroundColor Yellow

# E-1 PowerShell version
$psVer = $PSVersionTable.PSVersion
$psOk = $psVer.Major -ge 5
Write-CheckResult -Id 'E-1' -Title ('PowerShell >= 5 (current: {0})' -f $psVer) -Ok $psOk `
    -Detail 'PS 5.1+ required for full release-chain syntax'

# E-2 Python detection
try {
    $pyVerStr = & python --version 2>&1
    if ($LASTEXITCODE -eq 0 -and ($pyVerStr -match 'Python (\d+)\.(\d+)\.(\d+)')) {
        $pyMajor = [int]$Matches[1]
        $pyMinor = [int]$Matches[2]
        $pyOk = (($pyMajor -eq 3) -and ($pyMinor -ge 9)) -or ($pyMajor -gt 3)
        Write-CheckResult -Id 'E-2' -Title ('Python >= 3.9 (current: {0})' -f $pyVerStr.Trim()) -Ok $pyOk `
            -Detail 'SKILL_PUBLIC generator needs Python 3.9+'
    } else {
        Write-CheckResult -Id 'E-2' -Title 'Python >= 3.9' -Ok $false `
            -Detail ('Python invoke failed. Output: {0}' -f $pyVerStr)
    }
} catch {
    Write-CheckResult -Id 'E-2' -Title 'Python >= 3.9' -Ok $false `
        -Detail ('Exception: {0}' -f $_.Exception.Message)
}

# E-3 Node detection
try {
    $nodeVerStr = & node --version 2>&1
    if ($LASTEXITCODE -eq 0 -and ($nodeVerStr -match 'v(\d+)\.')) {
        $nodeMajor = [int]$Matches[1]
        $nodeOk = $nodeMajor -ge 16
        Write-CheckResult -Id 'E-3' -Title ('Node.js >= 16 (current: {0})' -f $nodeVerStr.Trim()) -Ok $nodeOk `
            -Detail 'VS Code extension compile (tsc) needs Node 16+'
    } else {
        Write-CheckResult -Id 'E-3' -Title 'Node.js >= 16' -Ok $false `
            -Detail ('Node invoke failed. Output: {0}' -f $nodeVerStr)
    }
} catch {
    Write-CheckResult -Id 'E-3' -Title 'Node.js >= 16' -Ok $false `
        -Detail ('Exception: {0}' -f $_.Exception.Message)
}

# E-4 Git detection (optional for Lite, mandatory for Strict)
try {
    $gitVer = & git --version 2>&1
    $gitOk = ($LASTEXITCODE -eq 0)
    if ((-not $StrictMode) -and (-not $gitOk)) {
        Write-CheckResult -Id 'E-4' -Title 'Git available (Strict=OFF, optional)' -Ok $true `
            -Detail 'Git missing ignored in non-Strict mode'
    } else {
        Write-CheckResult -Id 'E-4' -Title ('Git available (current: {0})' -f $gitVer.Trim()) -Ok $gitOk `
            -Detail 'Tag/Push/Release phases need Git'
    }
} catch {
    Write-CheckResult -Id 'E-4' -Title 'Git available' -Ok (-not $StrictMode) `
        -Detail ('Exception: {0}' -f $_.Exception.Message)
}

# E-5 OS (Windows preferred; warn otherwise only when Strict)
$osOk = $true
$osDetail = ('OS: {0}' -f [Environment]::OSVersion.VersionString)
if ($StrictMode) {
    $isWin = ($PSVersionTable.ContainsKey('Platform') -eq $false) -or ($PSVersionTable.Platform -eq 'Win32NT')
    if (-not $isWin) {
        $osOk = $false
        $osDetail += ' | Strict mode requires Windows PowerShell'
    }
}
Write-CheckResult -Id 'E-5' -Title 'OS compatible' -Ok $osOk -Detail $osDetail

Write-Host ''

# ---------- Group 2: Required file existence (24 items) ----------
Write-Host ('[Group 2] Required file existence ({0} items)' -f $REQUIRED_FILES.Count) -ForegroundColor Yellow

for ($i = 0; $i -lt $REQUIRED_FILES.Count; $i++) {
    $rel = $REQUIRED_FILES[$i]
    $abs = Join-Path $SCRIPT_ROOT $rel
    $id = 'F-{0:D2}' -f ($i + 1)
    $exists = Test-Path -LiteralPath $abs -PathType Leaf
    Write-CheckResult -Id $id -Title ('Exists: {0}' -f $rel) -Ok $exists `
        -Detail ('Abs: {0}' -f $abs)
}

Write-Host ''

# ---------- Group 3: .env loading & scope boundary ----------
Write-Host '[Group 3] .env loading & write-scope boundary' -ForegroundColor Yellow

# S-1 .env exists (optional for Lite, mandatory for Strict)
$envExample = Join-Path $SCRIPT_ROOT '.env.example'
$envActual   = Join-Path $SCRIPT_ROOT '.env'
$envExists = Test-Path -LiteralPath $envActual -PathType Leaf
if ($envExists) {
    Write-CheckResult -Id 'S-1' -Title '.env file exists (private config ready)' -Ok $true `
        -Detail 'Can load REPO_SLUG / PROJECT_VERSION'
} else {
    if ($StrictMode) {
        Write-CheckResult -Id 'S-1' -Title '.env file exists (Strict mode REQUIRED)' -Ok $false `
            -Detail 'Run: Copy-Item .env.example .env then edit'
    } else {
        Write-CheckResult -Id 'S-1' -Title '.env file exists (optional)' -Ok $true `
            -Detail 'Recommended: Copy .env.example -> .env for private params'
    }
}

# S-2 Scope: script dir equals repo root (ensures SKILL.md at first level)
$rootMarker = Test-Path (Join-Path $SCRIPT_ROOT 'SKILL.md') -PathType Leaf
Write-CheckResult -Id 'S-2' -Title 'Working dir equals repo root (SKILL.md in first level)' -Ok $rootMarker `
    -Detail 'Prevents accidental script execution from a subdirectory'

# S-3 dist/ directory writable
try {
    $distDir = Join-Path $SCRIPT_ROOT 'dist'
    if (-not (Test-Path $distDir)) { New-Item -ItemType Directory -Path $distDir -Force | Out-Null }
    $probeName = '_probe_{0}.tmp' -f [Guid]::NewGuid().ToString('N')
    $probe = Join-Path $distDir $probeName
    Set-Content -Path $probe -Value 'probe' -Encoding UTF8
    Remove-Item $probe -Force
    Write-CheckResult -Id 'S-3' -Title 'dist/ directory is writable' -Ok $true `
        -Detail ('dist: {0}' -f $distDir)
} catch {
    Write-CheckResult -Id 'S-3' -Title 'dist/ directory is writable' -Ok $false `
        -Detail ('Exception: {0}' -f $_.Exception.Message)
}

Write-Host ''

# ---------- Group 4: project-meta-standardizer skill availability & suggestion ----------
Write-Host '[Group 4] project-meta-standardizer skill detection & suggestion' -ForegroundColor Yellow

$SKILL_NAME      = 'project-meta-standardizer'
$GLOBAL_SKILL    = Join-Path $env:USERPROFILE (Join-Path '.trae' (Join-Path 'skills' $SKILL_NAME))
$GLOBAL_APPLY    = Join-Path $GLOBAL_SKILL (Join-Path 'scripts' 'apply-project-meta.ps1')
$GLOBAL_VERIFY   = Join-Path $GLOBAL_SKILL (Join-Path 'scripts' 'verify-project-meta.ps1')
$GLOBAL_TEMPLATE = Join-Path $GLOBAL_SKILL (Join-Path 'templates' 'project-meta-template.psd1')
$LOCAL_SSOT      = Join-Path $SCRIPT_ROOT (Join-Path 'scripts' 'project-meta.psd1')
$LOCAL_APPLY     = Join-Path $SCRIPT_ROOT (Join-Path 'scripts' 'apply-project-meta.ps1')
$LOCAL_VERIFY    = Join-Path $SCRIPT_ROOT (Join-Path 'scripts' 'verify-project-meta.ps1')
$DEV_DIR         = 'D:\Projects\project-meta-standardizer'

$skillInstalled = (Test-Path -LiteralPath $GLOBAL_SKILL -PathType Container) -and
                  (Test-Path -LiteralPath $GLOBAL_APPLY -PathType Leaf) -and
                  (Test-Path -LiteralPath $GLOBAL_VERIFY -PathType Leaf) -and
                  (Test-Path -LiteralPath $GLOBAL_TEMPLATE -PathType Leaf)

if ($skillInstalled) {
    Write-Host ('  [Skill OK] {0} is installed at' -f $SKILL_NAME) -ForegroundColor Green
    Write-Host ('             {0}' -f $GLOBAL_SKILL) -ForegroundColor DarkGray
    $ssotReady = (Test-Path -LiteralPath $LOCAL_SSOT -PathType Leaf) -and
                 (Test-Path -LiteralPath $LOCAL_APPLY -PathType Leaf) -and
                 (Test-Path -LiteralPath $LOCAL_VERIFY -PathType Leaf)
    if ($ssotReady) {
        Write-Host '  [SSOT OK]  3 SSOT files already present in this repo (scripts\project-meta.psd1 | apply-project-meta.ps1 | verify-project-meta.ps1)' -ForegroundColor Green
        if ($InvokeMetaSkillWhatIf) {
            Write-Host ''
            Write-Host '  [Invoke]  Running apply-project-meta.ps1 -WhatIf (DryRun, NO writes)...' -ForegroundColor Cyan
            try {
                & $LOCAL_APPLY -WhatIf 2>&1 | ForEach-Object { Write-Host ('             {0}' -f $_) -ForegroundColor DarkGray }
                if ($LASTEXITCODE -eq 0) {
                    Write-Host '  [DryRun]  apply-project-meta.ps1 -WhatIf succeeded (exit 0). Next: run without -WhatIf for real injection.' -ForegroundColor Green
                } else {
                    Write-Host ('  [DryRun]  apply-project-meta.ps1 -WhatIf non-zero exit ({0}). Check SSOT/Targets.' -f $LASTEXITCODE) -ForegroundColor DarkYellow
                }
            } catch {
                Write-Host ('  [DryRun]  Exception: {0}' -f $_.Exception.Message) -ForegroundColor DarkYellow
            }
        } else {
            Write-Host ''
            Write-Host '  [Suggest] To invoke meta-standardize on this repo:' -ForegroundColor Cyan
            Write-Host '    1) Edit scripts\project-meta.psd1 top "SSOT EDIT BLOCK" (Section A~F): Author / SemanticVer / Date / Slug / GateCount' -ForegroundColor DarkCyan
            Write-Host '    2) DryRun: powershell -NoProfile -File .\scripts\apply-project-meta.ps1 -WhatIf -Verbose' -ForegroundColor DarkCyan
            Write-Host '    3) Inject: powershell -NoProfile -File .\scripts\apply-project-meta.ps1 -Confirm:$false' -ForegroundColor DarkCyan
            Write-Host '    4) Verify: powershell -NoProfile -File .\scripts\verify-project-meta.ps1' -ForegroundColor DarkCyan
            Write-Host '    Or auto-DryRun this entry: .\check_env.ps1 -InvokeMetaSkillWhatIf' -ForegroundColor DarkCyan
        }
    } else {
        Write-Host '  [SSOT ??]  3 SSOT files NOT present in this repo (expected scripts\project-meta.psd1 + apply-project-meta.ps1 + verify-project-meta.ps1)' -ForegroundColor DarkYellow
        Write-Host ''
        Write-Host '  [Suggest] To ENABLE project-meta-standardizer for this repo, copy 3 files & fill SSOT:' -ForegroundColor Cyan
        Write-Host ('    Step 1: Copy-Item "{0}" -> "{1}"' -f $GLOBAL_TEMPLATE, $LOCAL_SSOT) -ForegroundColor DarkCyan
        Write-Host ('    Step 2: Copy-Item "{0}" -> "{1}"' -f $GLOBAL_APPLY,    $LOCAL_APPLY) -ForegroundColor DarkCyan
        Write-Host ('    Step 3: Copy-Item "{0}" -> "{1}"' -f $GLOBAL_VERIFY,   $LOCAL_VERIFY) -ForegroundColor DarkCyan
        Write-Host '    Step 4: Edit scripts\project-meta.psd1 top "SSOT EDIT BLOCK" (A~F): Author / SemanticVer / Date / repoSlug / gateCount' -ForegroundColor DarkCyan
        Write-Host '    Step 5: Edit Section 7 -> Targets = @() list 9 InjectTypes per your project files' -ForegroundColor DarkCyan
        Write-Host '    Step 6: DryRun: powershell -NoProfile -File .\scripts\apply-project-meta.ps1 -WhatIf -Verbose' -ForegroundColor DarkCyan
        Write-Host '    Step 7: Inject: powershell -NoProfile -File .\scripts\apply-project-meta.ps1 -Confirm:$false' -ForegroundColor DarkCyan
    }
} else {
    Write-Host ('  [Skill ??]  {0} NOT installed in TRAE global skills' -f $SKILL_NAME) -ForegroundColor DarkYellow
    Write-Host ('             Expected path: {0}' -f $GLOBAL_SKILL) -ForegroundColor DarkGray
    $devDirExists = Test-Path -LiteralPath $DEV_DIR -PathType Container
    Write-Host ''
    Write-Host '  [Suggest] To INSTALL project-meta-standardizer skill into TRAE:' -ForegroundColor Cyan
    if ($devDirExists) {
        Write-Host ('    (Source dev dir detected: {0})' -f $DEV_DIR) -ForegroundColor DarkGray
        Write-Host ('    Step 1: New-Item -ItemType Directory -Force -Path "{0}" | Out-Null' -f $GLOBAL_SKILL) -ForegroundColor DarkCyan
        Write-Host ('    Step 2: Copy-Item -Recurse -Force "{0}\*" -Destination "{0}"' -f $DEV_DIR, $GLOBAL_SKILL) -ForegroundColor DarkCyan
    } else {
        Write-Host ('    Step 1: Clone/Grab skill from D:\Projects\project-meta-standardizer (or GitHub Xiangson/agent-skill-dev-std)') -ForegroundColor DarkCyan
        Write-Host ('    Step 2: Copy entire skill dir -> {0}' -f $GLOBAL_SKILL) -ForegroundColor DarkCyan
    }
    Write-Host '    Step 3: Verify: dir "%USERPROFILE%\.trae\skills\project-meta-standardizer\SKILL.md" should exist' -ForegroundColor DarkCyan
    Write-Host '    Step 4: Then re-run: .\check_env.ps1  (skill will be detected -> show Copy 3 SSOT files suggestion)' -ForegroundColor DarkCyan
}

Write-Host ''

# ---------- Group 5: skill-release-docs skill availability & suggestion ----------
Write-Host '[Group 5] skill-release-docs skill detection & suggestion' -ForegroundColor Yellow

$DOCS_SKILL_NAME  = 'skill-release-docs'
$DOCS_ALIAS       = 'release-docs'
$DOCS_GLOBAL      = Join-Path $env:USERPROFILE (Join-Path '.trae' (Join-Path 'skills' $DOCS_SKILL_NAME))
$DOCS_SKILL_MD    = Join-Path $DOCS_GLOBAL 'SKILL.md'
$DOCS_TEMPLATES   = Join-Path $DOCS_GLOBAL 'templates'
$DOCS_SCRIPTS_DIR = Join-Path $DOCS_GLOBAL 'scripts'
$DOCS_UPGRADE     = Join-Path $DOCS_SCRIPTS_DIR 'upgrade_global_skill.ps1'
$DOCS_DEV_DIR     = 'D:\Projects\skill-release-docs'

$DOCS_EXPECTED_DOCS = [ordered]@{
    'README.md'                                        = Join-Path $DOCS_TEMPLATES 'README.md'
    'CHANGELOG.md'                                     = Join-Path $DOCS_TEMPLATES 'CHANGELOG.template.md'
    (Join-Path 'docs' 'usage.md')                      = Join-Path $DOCS_TEMPLATES 'docs-usage.template.md'
    (Join-Path 'docs' 'architecture-and-flow.md')      = Join-Path $DOCS_TEMPLATES 'docs-architecture-and-flow.template.md'
    (Join-Path 'docs' 'operations-runbook.md')         = Join-Path $DOCS_TEMPLATES 'docs-operations-runbook.template.md'
    (Join-Path 'docs' 'release.md')                    = Join-Path $DOCS_TEMPLATES 'docs-release.template.md'
    (Join-Path 'docs' 'publish-deploy-handbook.md')    = Join-Path $DOCS_TEMPLATES 'docs-publish-deploy-handbook.template.md'
    (Join-Path 'docs' 'diagrams.md')                   = Join-Path $DOCS_TEMPLATES 'docs-diagrams.template.md'
}
$DOCS_EXPECTED_SCRIPTS = [ordered]@{
    'check_env.ps1'                                  = Join-Path $DOCS_GLOBAL 'check_env.ps1'
    (Join-Path 'scripts' 'build_release.ps1')        = Join-Path $DOCS_SCRIPTS_DIR 'build_release.ps1'
    (Join-Path 'scripts' 'verify_release.ps1')       = Join-Path $DOCS_SCRIPTS_DIR 'verify_release.ps1'
    (Join-Path 'scripts' 'self_check.ps1')           = Join-Path $DOCS_SCRIPTS_DIR 'self_check.ps1'
    (Join-Path 'scripts' 'generate_skill_public.py') = Join-Path $DOCS_SCRIPTS_DIR 'generate_skill_public.py'
    (Join-Path 'scripts' 'release-file-policy.psd1') = Join-Path $DOCS_SCRIPTS_DIR 'release-file-policy.psd1'
}

$docsSkillInstalled = (Test-Path -LiteralPath $DOCS_GLOBAL -PathType Container) -and
                      (Test-Path -LiteralPath $DOCS_SKILL_MD -PathType Leaf) -and
                      (Test-Path -LiteralPath $DOCS_TEMPLATES -PathType Container) -and
                      (Test-Path -LiteralPath $DOCS_SCRIPTS_DIR -PathType Container)

if (-not $docsSkillInstalled) {
    Write-Host ('  [Skill ??] {0} (alias: {1}) NOT installed in TRAE global skills' -f $DOCS_SKILL_NAME, $DOCS_ALIAS) -ForegroundColor DarkYellow
    Write-Host ('             Expected path: {0}' -f $DOCS_GLOBAL) -ForegroundColor DarkGray
    $devDirExists = Test-Path -LiteralPath $DOCS_DEV_DIR -PathType Container
    Write-Host ''
    Write-Host '  [Suggest] To INSTALL skill-release-docs skill into TRAE:' -ForegroundColor Cyan
    if ($devDirExists) {
        Write-Host ('    (Source dev dir detected: {0})' -f $DOCS_DEV_DIR) -ForegroundColor DarkGray
        Write-Host ('    Step 1: New-Item -ItemType Directory -Force -Path "{0}" | Out-Null' -f $DOCS_GLOBAL) -ForegroundColor DarkCyan
        Write-Host ('    Step 2: Copy-Item -Recurse -Force "{0}\*" -Destination "{0}"' -f $DOCS_DEV_DIR, $DOCS_GLOBAL) -ForegroundColor DarkCyan
    } else {
        Write-Host '    Step 1: Clone/Grab skill-repo (or copy from peer machine Xiangson/agent-skill-dev-std upstream skill-release-docs)' -ForegroundColor DarkCyan
        Write-Host ('    Step 2: Copy entire skill dir -> {0}' -f $DOCS_GLOBAL) -ForegroundColor DarkCyan
    }
    Write-Host ('    Step 3: Verify: dir "{0}\SKILL.md" should exist' -f $DOCS_GLOBAL) -ForegroundColor DarkCyan
    Write-Host '    Step 4: Re-run: .\check_env.ps1  (skill detected -> show delivery-suite compliance suggestion)' -ForegroundColor DarkCyan
} else {
    Write-Host ('  [Skill OK] {0} (alias: {1}) is installed at' -f $DOCS_SKILL_NAME, $DOCS_ALIAS) -ForegroundColor Green
    Write-Host ('             {0}' -f $DOCS_GLOBAL) -ForegroundColor DarkGray

    $missingDocs    = [System.Collections.Generic.List[string]]::new()
    $missingScripts = [System.Collections.Generic.List[string]]::new()
    foreach ($k in $DOCS_EXPECTED_DOCS.Keys) {
        if (-not (Test-Path -LiteralPath (Join-Path $SCRIPT_ROOT $k) -PathType Leaf)) { $missingDocs.Add($k) }
    }
    foreach ($k in $DOCS_EXPECTED_SCRIPTS.Keys) {
        if (-not (Test-Path -LiteralPath (Join-Path $SCRIPT_ROOT $k) -PathType Leaf)) { $missingScripts.Add($k) }
    }
    $nDocs    = $DOCS_EXPECTED_DOCS.Count
    $nScripts = $DOCS_EXPECTED_SCRIPTS.Count
    $nMissDocs    = $missingDocs.Count
    $nMissScripts = $missingScripts.Count
    $fullyCompliant = ($nMissDocs -eq 0) -and ($nMissScripts -eq 0)

    if ($fullyCompliant) {
        Write-Host ('  [Delivery COMPLIANT] Strict 8 docs + 6 scripts = {0}/{0} docs present + {1}/{1} scripts present' -f $nDocs, $nScripts) -ForegroundColor Green
        Write-Host ''
        Write-Host '  [Suggest] Next available actions:' -ForegroundColor Cyan
        Write-Host ('    A) Diff current docs vs global latest templates: compare your docs/* against "{0}\docs-*.template.md"' -f $DOCS_TEMPLATES) -ForegroundColor DarkCyan
        Write-Host ('    B) Pull latest templates: copy "{0}\docs-release.template.md" etc. -> your ./docs/ (after backup current files)' -f $DOCS_TEMPLATES) -ForegroundColor DarkCyan
        Write-Host ('    C) Upgrade global skill itself (if you own the skill): {0} -RunSelfCheck' -f $DOCS_UPGRADE) -ForegroundColor DarkCyan
        if ($InvokeDocsSkillSync) {
            Write-Host ''
            Write-Host '  [Sync]  InvokeDocsSkillSync: Full compliance already. No-op template copy. Flag reserved for future partial-auto patching.' -ForegroundColor DarkGreen
        }
    } else {
        Write-Host ('  [Delivery ??] Missing {0}/{1} docs + {2}/{3} scripts (Strict 8+6 delivery-suite)' -f $nMissDocs, $nDocs, $nMissScripts, $nScripts) -ForegroundColor DarkYellow
        if ($nMissDocs -gt 0) {
            Write-Host ('             Missing docs: {0}' -f ($missingDocs -join ', ')) -ForegroundColor DarkGray
        }
        if ($nMissScripts -gt 0) {
            Write-Host ('             Missing scripts: {0}' -f ($missingScripts -join ', ')) -ForegroundColor DarkGray
        }
        Write-Host ''
        Write-Host '  [Suggest] To ENABLE skill-release-docs Strict delivery-suite for this repo:' -ForegroundColor Cyan
        $stepCounter = 1
        foreach ($k in $DOCS_EXPECTED_DOCS.Keys) {
            if (-not (Test-Path -LiteralPath (Join-Path $SCRIPT_ROOT $k) -PathType Leaf)) {
                $tpl = $DOCS_EXPECTED_DOCS[$k]
                Write-Host ('    Step {0}: Copy-Item "{1}" -> "{2}"   (then edit placeholders)' -f $stepCounter, $tpl, (Join-Path $SCRIPT_ROOT $k)) -ForegroundColor DarkCyan
                $stepCounter++
            }
        }
        foreach ($k in $DOCS_EXPECTED_SCRIPTS.Keys) {
            if (-not (Test-Path -LiteralPath (Join-Path $SCRIPT_ROOT $k) -PathType Leaf)) {
                $tpl = $DOCS_EXPECTED_SCRIPTS[$k]
                Write-Host ('    Step {0}: Copy-Item "{1}" -> "{2}"' -f $stepCounter, $tpl, (Join-Path $SCRIPT_ROOT $k)) -ForegroundColor DarkCyan
                $stepCounter++
            }
        }
        Write-Host ('    Step {0}: Customize copied templates: fill {REPO_SLUG} / {VERSION} / {TAG} / {OWNER} / WorkBuddy deploy method' -f $stepCounter) -ForegroundColor DarkCyan
        $stepCounter++
        Write-Host ('    Step {0}: Verify full compliance: re-run .\check_env.ps1' -f $stepCounter) -ForegroundColor DarkCyan
        if ($InvokeDocsSkillSync) {
            Write-Host ''
            Write-Host '  [Sync]  InvokeDocsSkillSync: Auto-copy missing templates...' -ForegroundColor Cyan
            foreach ($k in $DOCS_EXPECTED_DOCS.Keys) {
                $dst = Join-Path $SCRIPT_ROOT $k
                if (-not (Test-Path -LiteralPath $dst -PathType Leaf)) {
                    $tpl = $DOCS_EXPECTED_DOCS[$k]
                    $parent = Split-Path -Parent $dst
                    if (-not (Test-Path -LiteralPath $parent -PathType Container)) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
                    Copy-Item -LiteralPath $tpl -Destination $dst -Force
                    Write-Host ('          + copied doc:  {0}' -f $k) -ForegroundColor DarkGreen
                }
            }
            foreach ($k in $DOCS_EXPECTED_SCRIPTS.Keys) {
                $dst = Join-Path $SCRIPT_ROOT $k
                if (-not (Test-Path -LiteralPath $dst -PathType Leaf)) {
                    $tpl = $DOCS_EXPECTED_SCRIPTS[$k]
                    $parent = Split-Path -Parent $dst
                    if (-not (Test-Path -LiteralPath $parent -PathType Container)) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
                    Copy-Item -LiteralPath $tpl -Destination $dst -Force
                    Write-Host ('          + copied script:  {0}' -f $k) -ForegroundColor DarkGreen
                }
            }
            Write-Host '  [Sync]  Done. Re-run .\check_env.ps1 -> expect Delivery COMPLIANT. Then edit placeholders in copied files.' -ForegroundColor Green
        }
    }
}

Write-Host ''

# ---------- Summary & exit ----------
Write-Host '=========================================' -ForegroundColor Cyan
Write-Host ('  Summary: {0} checks | PASS={1} | FAIL={2}' -f $TOTAL, $PASS, $FAIL) -ForegroundColor Cyan
Write-Host '=========================================' -ForegroundColor Cyan

if ($FAIL -gt 0) {
    Write-Host ''
    Write-Host 'FAIL details:' -ForegroundColor DarkRed
    foreach ($f in $FAILURES) {
        Write-Host ('  * {0}' -f $f) -ForegroundColor Red
    }
    Write-Host ''
    Write-Host '[ERROR] Env check NOT passed. Fix FAIL items above then retry.' -ForegroundColor Red
    exit 1
}

Write-Host ''
Write-Host '[OK] CHECK_ENV all PASS. Next step: run scripts/self_check.ps1 OR build_release.ps1.' -ForegroundColor Green
exit 0
