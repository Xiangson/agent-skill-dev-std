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
    [switch]$StrictMode = $true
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
