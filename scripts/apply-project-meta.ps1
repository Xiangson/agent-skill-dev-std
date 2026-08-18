# =========================================================
# scripts/apply-project-meta.ps1
# =========================================================
# Author: YSir
# Version: 0.0.1
# Date: 2026-08-18
# Copyright: Copyright (c) 2026 YSir. All rights reserved.
# License: GNU AGPLv3
# =========================================================
# Purpose:
#   READ the SSOT file scripts/project-meta.psd1 ONCE,
#   then INJECT updated author/version/date/copyright values
#   into EVERY target listed in $META.Targets (23 items, 9
#   InjectTypes).
#
#   This is the ONLY command you should run after editing
#   project-meta.psd1. It guarantees no manual 17-place
#   sync drift ever happens again.
#
# Usage:
#   .\scripts\apply-project-meta.ps1                    # Normal mode
#   .\scripts\apply-project-meta.ps1 -WhatIf             # Print plan only
#   .\scripts\apply-project-meta.ps1 -Verbose -WhatIf
#
# Exit codes: 0 = OK; 1 = SSOT missing/parse failure; 2 = target file missing
# =========================================================

[CmdletBinding(SupportsShouldProcess=$true, ConfirmImpact='Low')]
param()

$ErrorActionPreference = 'Stop'

# ---------- 0. Locate SSOT & Import ----------
$SCRIPT_FILE = $MyInvocation.MyCommand.Path
$SCRIPT_DIR  = Split-Path -Parent $SCRIPT_FILE
$REPO_ROOT   = Split-Path -Parent $SCRIPT_DIR
Set-Location $REPO_ROOT -ErrorAction Stop

$SSOT_PATH = Join-Path $SCRIPT_DIR 'project-meta.psd1'
if (-not (Test-Path -LiteralPath $SSOT_PATH -PathType Leaf)) {
    Write-Error "[FATAL] SSOT file missing: $SSOT_PATH"
    exit 1
}
try {
    $META = Import-PowerShellDataFile -LiteralPath $SSOT_PATH
} catch {
    Write-Error "[FATAL] Cannot parse SSOT PSD1: $($_.Exception.Message)"
    exit 1
}

# ---------- 0b. Build variable dictionary (token -> value) ----------
$P = $META.Project
$V = $META.Version
$L = $META.Legal
$W = $META.WorkBuddy
$S = $META.Strict
$H = $META.DocHeaders

$TOK = [ordered]@{
    '{AUTHOR}'          = $L.author
    '{VERSION_SEM}'     = $V.semantic
    '{VERSION_TAGV}'    = $V.versionTagV
    '{VERSION_DATE}'    = $V.date
    '{VERSION_YEAR}'    = $V.year
    '{REPO_SLUG}'       = $P.repoSlug
    '{COPYRIGHT_TEXT}'  = $L.copyrightText
    '{COPYRIGHT_SHORT}' = $L.copyrightShort
    '{LICENSE_SHORT}'   = $L.licenseShort
    '{DISPLAY_NAME}'    = $P.displayName
    '{DESCRIPTION}'     = $P.description
    '{GITHUB_OWNER}'    = $P.githubOwner
    '{GITHUB_REPO}'     = $P.githubRepo
    '{REPO_URL}'        = $P.repositoryUrl
    '{HOMEPAGE_URL}'    = $P.homepageUrl
    '{BUGS_URL}'        = $P.bugsUrl
    '{MAIN_TAG}'        = $V.mainTag
    '{DEPLOY_METHOD}'   = $P.deployMethod
    '{DIAGRAM_PROFILE}' = $P.diagramProfile
    '{FROZEN_BY}'       = $P.frozenBy
    '{FROZEN_DATE}'     = $V.date
    '{WORKBUDDY_ROOT}'  = $W.skillRootDefault
    '{GATE_COUNT}'      = [string]$S.gateCount
}

function Expand-Tokens([string]$s) {
    foreach ($k in $TOK.Keys) { $s = $s.Replace($k, $TOK[$k]) }
    return $s
}

function Read-AllText([string]$abs) { return Get-Content -LiteralPath $abs -Raw -Encoding UTF8 }
function Write-AllText([string]$abs,[string]$c) {
    $utf8Bom = [System.Text.UTF8Encoding]::new($true)   # BOM required for PS5.1 zh safety
    [System.IO.File]::WriteAllText($abs, $c, $utf8Bom)
}

# ---------- Injection handlers for 9 InjectTypes ----------
# Each handler:
#   - $targetRel = relative path from $REPO_ROOT
#   - returns: $null (just mutates file via Write-AllText if -WhatIf not set)
# ----------

function Inject-MarkdownHeaderQuote([string]$abs,[string]$rel) {
    $lines  = Expand-Tokens ($H.MarkdownQuoteLineTemplate -join "`n")
    $newTop = $lines + "`n"
    $raw    = Read-AllText $abs
    # Match FIRST contiguous block of 3-8 lines starting with `> **XXX**:` (anywhere near top; not only document ^)
    $re = [regex]'(?m)(?:^\s*>\s+\*\*[^*]+\*\*:[^\n]*\r?\n){3,8}'
    if ($raw -match $re) {
        $m = $re.Match($raw)
        $prefix = $raw.Substring(0, $m.Index)
        $suffix = $raw.Substring($m.Index + $m.Length)
        # Keep original prefix (may be title or empty) + new block + suffix
        $new = $prefix + $newTop + $suffix
    } else {
        Write-Warning ("[MarkdownHeaderQuote] No > **XXX**: block detected in {0}. Prepending to top instead." -f $rel)
        $new = $newTop + $raw
    }
    if ($PSCmdlet.ShouldProcess($rel, "Write MarkdownHeaderQuote (4-6 lines author/ver/date/copy)")) {
        Write-AllText $abs $new
    }
    return
}

function Inject-PsHeaderBlock([string]$abs,[string]$rel) {
    $raw = Read-AllText $abs
    # 5 token lines; flexible whitespace regex; supports both LF and CRLF
    $map = [ordered]@{
        'Author'    = Expand-Tokens 'Author: {AUTHOR}'
        'Version'   = Expand-Tokens 'Version: {VERSION_SEM}'
        'Date'      = Expand-Tokens 'Date: {VERSION_DATE}'
        'Copyright' = Expand-Tokens 'Copyright: {COPYRIGHT_TEXT}'
        'License'   = Expand-Tokens 'License: {LICENSE_SHORT}'
    }
    foreach ($k in $map.Keys) {
        $re  = [regex]([string]::Format('(?m)^\s*#?\s*{0}\s*:\s*.*$', [regex]::Escape($k)))
        if (-not ($raw -match $re)) {
            Write-Warning ("[PsHeaderBlock] Token '{0}' not found in {1}. Skipping token." -f $k, $rel)
            continue
        }
        $raw = $re.Replace($raw, ('# ' + $map[$k]), 1)
    }
    # Also match summary log line pattern: `Author: ... | Ver: X.Y.Z | Date: ...`
    $summaryRe = [regex]"(?m)^\s*(?:Write-Host\s+')\s*Author:\s*\S+\s*\|\s*Ver:\s*\S+\s*\|\s*Date:\s*\S+\s*'.*$"
    $summaryNew  = Expand-Tokens "Write-Host ' Author: {AUTHOR} | Ver: {VERSION_SEM} | Date: {VERSION_DATE}' -ForegroundColor DarkCyan"
    if ($raw -match $summaryRe) { $raw = $summaryRe.Replace($raw, $summaryNew, 1) }
    # Also replace any `(37 gate)` style title banner numbers
    $gateRe = [regex]'(Strict Self-Check|full release-chain gate) \(\d+ gate[s]?\)'
    if ($raw -match $gateRe) {
        $newGate = Expand-Tokens '${1} ({GATE_COUNT} gates)'
        $raw = $gateRe.Replace($raw, { param($m)
            $key1 = $m.Groups[1].Value
            return (Expand-Tokens ("$key1 ({GATE_COUNT} gates)"))
        }, 1)
    }
    # `MUST reach X/X PASS before any release` text
    $mustRe = [regex]'MUST reach \d+/\d+ PASS before any release\.'
    if ($raw -match $mustRe) { $raw = $mustRe.Replace($raw, (Expand-Tokens 'MUST reach {GATE_COUNT}/{GATE_COUNT} PASS before any release.'), 1) }
    $exitRe = [regex]'(?m)^#\s*0\s*=\s*\d+/\d+ PASS'
    if ($raw -match $exitRe) { $raw = $exitRe.Replace($raw, (Expand-Tokens '#   0 = {GATE_COUNT}/{GATE_COUNT} PASS'), 1) }
    $frozenTargetCountRe = [regex]'target check count \(\d+\)'
    if ($raw -match $frozenTargetCountRe) { $raw = $frozenTargetCountRe.Replace($raw, (Expand-Tokens 'target check count ({GATE_COUNT})'), 1) }
    $titleBannerRe = [regex]'Agent Skill Dev Standard - Strict Self-Check \(\d+ gate[s]?\)'
    if ($raw -match $titleBannerRe) { $raw = $titleBannerRe.Replace($raw, (Expand-Tokens 'Agent Skill Dev Standard - Strict Self-Check ({GATE_COUNT} gates)'), 1) }
    if ($PSCmdlet.ShouldProcess($rel, "Write PsHeaderBlock (5 tokens + summary + gate counts)")) { Write-AllText $abs $raw }
}

function Inject-PyHeaderComment([string]$abs,[string]$rel) {
    $raw = Read-AllText $abs
    # Line 1 English, 2 English, Line 9 Chinese, Line 10 Chinese (see generate_skill_public.py top)
    $tokPairs = @(
        @('^# Author\s*:.+$',    (Expand-Tokens '# Author: {AUTHOR}')),
        @('^# Version\s*:.+$',   (Expand-Tokens '# Version: {VERSION_SEM}')),
        @('^# Date\s*:.+$',      (Expand-Tokens '# Date: {VERSION_DATE}')),
        @('^# Copyright\s*:.+$', (Expand-Tokens '# Copyright: {COPYRIGHT_TEXT}')),
        @('^# License\s*:.+$',   (Expand-Tokens '# License: {LICENSE_SHORT}')),
        @('^# 作者\s*:.+$',      (Expand-Tokens '# 作者: {AUTHOR}')),
        @('^# 版本\s*:.+$',      (Expand-Tokens '# 版本: {VERSION_SEM}')),
        @('^# 日期\s*:.+$',      (Expand-Tokens '# 日期: {VERSION_DATE}')),
        @('^# 版权\s*:.+$',      (Expand-Tokens '# 版权: {COPYRIGHT_TEXT}')),
        @('^# 许可\s*:.+$',      (Expand-Tokens '# 许可: {LICENSE_SHORT}'))
    )
    foreach ($pair in $tokPairs) {
        $re = [regex]('(?m)' + $pair[0])
        if ($raw -match $re) { $raw = $re.Replace($raw, $pair[1], 1) }
    }
    if ($PSCmdlet.ShouldProcess($rel, "Write PyHeaderComment (EN+ZH 5 tokens each)")) { Write-AllText $abs $raw }
}

function Inject-TsHeaderAndFrozenMeta([string]$abs,[string]$rel) {
    $raw = Read-AllText $abs
    # 1) /* ... */ top block: `作者: X`  |  `版本: X`  |  `日期: X` | `版权: X` line inside comment
    $zhMap = [ordered]@{
        '作者' = Expand-Tokens '作者: {AUTHOR}'
        '版本' = Expand-Tokens '版本: {VERSION_SEM}'
        '日期' = Expand-Tokens '日期: {VERSION_DATE}'
        '版权' = Expand-Tokens '版权: {COPYRIGHT_TEXT}'
        '许可' = Expand-Tokens '许可: {LICENSE_SHORT}'
    }
    foreach ($k in $zhMap.Keys) {
        $re  = [regex]([string]::Format('(?m)^\s*\*\s*{0}\s*:\s*.+$', [regex]::Escape($k)))
        if ($raw -match $re) { $raw = $re.Replace($raw, (' * ' + $zhMap[$k]), 1) }
    }
    # 2) FROZEN_META = Object.freeze({ ... }) single quoted values: version / author / frozenDate / copyright / repoSlug
    $fm = [ordered]@{
        'version'    = Expand-Tokens "  version: '{VERSION_SEM}',"
        'author'     = Expand-Tokens "  author: '{AUTHOR}',"
        'frozenDate' = Expand-Tokens "  frozenDate: '{VERSION_DATE}',"
        'copyright'  = Expand-Tokens "  copyright: '{COPYRIGHT_TEXT}',"
        'repoSlug'   = Expand-Tokens "  repoSlug: '{REPO_SLUG}',"
    }
    foreach ($k in $fm.Keys) {
        $re = [regex]([string]::Format('(?m)^\s*{0}\s*:\s*''[^'']*'',?$', [regex]::Escape($k)))
        if ($raw -match $re) { $raw = $re.Replace($raw, $fm[$k], 1) }
    }
    if ($PSCmdlet.ShouldProcess($rel, "Write TsHeaderAndFrozenMeta (top comment + FROZEN_META 5 fields)")) { Write-AllText $abs $raw }
}

function Inject-PackageJson([string]$abs,[string]$rel) {
    $raw = Read-AllText $abs
    try {
        $pkg = $raw | ConvertFrom-Json -ErrorAction Stop
    } catch {
        Write-Error "[PackageJson] Cannot parse $rel`: $($_.Exception.Message)"
        exit 1
    }
    $pkg.version       = $V.semantic
    $pkg.publisher     = $P.publisher
    $pkg.name          = $P.name
    $pkg.displayName   = $P.displayName
    $pkg.description   = $P.description
    if (-not $pkg.author) { $pkg | Add-Member -NotePropertyName author -NotePropertyValue ([pscustomobject]@{}) -Force }
    $pkg.author.name      = $L.author
    $pkg.author.copyright = $L.copyrightText
    if (-not $pkg.repository) { $pkg | Add-Member -NotePropertyName repository -NotePropertyValue ([pscustomobject]@{}) -Force }
    $pkg.repository.type = 'git'
    $pkg.repository.url  = $P.repositoryUrl
    if ($pkg.PSObject.Properties['homepage']) { $pkg.homepage = $P.homepageUrl }
    if ($pkg.PSObject.Properties['bugs'])     { $pkg.bugs     = [pscustomobject]@{url=$P.bugsUrl} }
    $pkg.categories = $P.categories
    $pkg.keywords   = $P.keywords
    $pkg.engines    = [pscustomobject]@{vscode=$P.vscodeMinVer}
    # scripts.build:release / deploy:workbuddy Version parameter inline
    if ($pkg.PSObject.Properties['scripts']) {
        $buildCmd  = Expand-Tokens 'powershell -ExecutionPolicy Bypass -File ./scripts/build_release.ps1 -RepoSlug {REPO_SLUG} -Version {VERSION_SEM}'
        $deployCmd = Expand-Tokens 'powershell -ExecutionPolicy Bypass -File ./scripts/deploy_to_workbuddy.ps1 -RepoSlug {REPO_SLUG} -Version {VERSION_SEM}'
        if ($pkg.scripts.PSObject.Properties['build:release'])    { $pkg.scripts.'build:release'    = $buildCmd }
        if ($pkg.scripts.PSObject.Properties['deploy:workbuddy']) { $pkg.scripts.'deploy:workbuddy' = $deployCmd }
    }
    # Roundtrip JSON with indent=2; preserve order via ConvertTo-Json -Depth 8
    $newJson = $pkg | ConvertTo-Json -Depth 8
    if ($PSCmdlet.ShouldProcess($rel, "Write PackageJson (name/version/author/copyright/repo/scripts 2 items)")) { Write-AllText $abs $newJson }
}

function Inject-EnvExample([string]$abs,[string]$rel) {
    $raw = Read-AllText $abs
    # Line 4 top comment line with 作者: X | 版本: Y | 日期: Z | 版权: C
    $topRe = [regex]'(?m)^#\s*作者\s*:\s*\S+\s*\|\s*版本\s*:\s*\S+\s*\|\s*日期\s*:\s*\S+'
    if ($raw -match $topRe) {
        $newTop = Expand-Tokens '# 作者: {AUTHOR} | 版本: {VERSION_SEM} | 日期: {VERSION_DATE} | 版权: {COPYRIGHT_SHORT}'
        $raw = $topRe.Replace($raw, $newTop, 1)
    }
    # PROJECT_VERSION= / PROJECT_AUTHOR=
    $pvRe = [regex]'(?m)^PROJECT_VERSION=.*$'
    $paRe = [regex]'(?m)^PROJECT_AUTHOR=.*$'
    $prRe = [regex]'(?m)^REPO_SLUG=.*$'
    $goRe = [regex]'(?m)^GITHUB_OWNER=.*$'
    $grRe = [regex]'(?m)^GITHUB_REPO=.*$'
    $wbRe = [regex]'(?m)^#?\s*WORKBUDDY_SKILL_ROOT=.*$'
    if ($raw -match $pvRe) { $raw = $pvRe.Replace($raw, (Expand-Tokens 'PROJECT_VERSION={VERSION_SEM}'), 1) }
    if ($raw -match $paRe) { $raw = $paRe.Replace($raw, (Expand-Tokens 'PROJECT_AUTHOR={AUTHOR}'), 1) }
    if ($raw -match $prRe) { $raw = $prRe.Replace($raw, (Expand-Tokens 'REPO_SLUG={REPO_SLUG}'), 1) }
    if ($raw -match $goRe) { $raw = $goRe.Replace($raw, (Expand-Tokens 'GITHUB_OWNER={GITHUB_OWNER}'), 1) }
    if ($raw -match $grRe) { $raw = $grRe.Replace($raw, (Expand-Tokens 'GITHUB_REPO={GITHUB_REPO}'), 1) }
    if ($raw -match $wbRe) { $raw = $wbRe.Replace($raw, (Expand-Tokens '# WORKBUDDY_SKILL_ROOT={WORKBUDDY_ROOT}  # 留空 / auto-detect (默认) = 8 层自动探测'), 1) }
    if ($PSCmdlet.ShouldProcess($rel, "Write EnvExample (top line + PROJECT_* / GITHUB_* / WORKBUDDY_ROOT)")) { Write-AllText $abs $raw }
}

function Inject-SkillMdFrontmatter([string]$abs,[string]$rel) {
    $raw = Read-AllText $abs
    # YAML frontmatter fields 12 simple scalar lines between --- fences at very top
    $fields = [ordered]@{
        'name'                 = Expand-Tokens 'name: {DISPLAY_NAME}'
        'description'          = Expand-Tokens 'description: {DESCRIPTION}'
        'version'              = Expand-Tokens 'version: {VERSION_SEM}'
        'frozen'               = 'frozen: true'
        'frozen_date'          = Expand-Tokens 'frozen_date: {VERSION_DATE}'
        'frozen_by'            = Expand-Tokens 'frozen_by: {FROZEN_BY}'
        'author'               = Expand-Tokens 'author: {AUTHOR}'
        'date'                 = Expand-Tokens 'date: {VERSION_DATE}'
        'copyright'            = Expand-Tokens 'copyright: {COPYRIGHT_TEXT}'
        'license'              = Expand-Tokens 'license: {LICENSE_SHORT}'
        'repo_slug'            = Expand-Tokens 'repo_slug: {REPO_SLUG}'
        'github_owner'         = Expand-Tokens 'github_owner: {GITHUB_OWNER}'
        'github_repo'         = Expand-Tokens 'github_repo: {GITHUB_REPO}'
        'deployment_method'    = Expand-Tokens 'deployment_method: {DEPLOY_METHOD}'
        'workbuddy_skill_root' = Expand-Tokens 'workbuddy_skill_root: {WORKBUDDY_ROOT}'
        'main_tag'             = Expand-Tokens 'main_tag: {MAIN_TAG}'
        'diagram_profile'      = Expand-Tokens 'diagram_profile: {DIAGRAM_PROFILE}'
    }
    foreach ($k in $fields.Keys) {
        # regex matches `key: anything` only on its own line at top level
        $re = [regex]([string]::Format('(?m)^{0}\s*:\s*.+$', [regex]::Escape($k)))
        if ($raw -match $re) { $raw = $re.Replace($raw, $fields[$k], 1) }
    }
    # also the human-readable line right after frontmatter: `**版本**: vX.Y.Z | **固化日期**: ... | **固化人**: ...`
    $bannerRe = [regex]'\*\*版本\*\*:\s*v?[\d.]+\s*\|\s*\*\*固化日期\*\*:\s*\S+\s*\|\s*\*\*固化人\*\*:\s*\S+'
    if ($raw -match $bannerRe) {
        $newBanner = Expand-Tokens '**版本**: {VERSION_TAGV} | **固化日期**: {VERSION_DATE} | **固化人**: {FROZEN_BY}'
        $raw = $bannerRe.Replace($raw, $newBanner, 1)
    }
    if ($PSCmdlet.ShouldProcess($rel, "Write SkillMdFrontmatter (16 scalars + banner line, KEEPS allowed-tools list INTACT)")) { Write-AllText $abs $raw }
}

function Inject-GitignoreTop([string]$abs,[string]$rel) {
    $raw    = Read-AllText $abs
    $newTop = Expand-Tokens ($H.GitignoreTop) + "`r`n"
    # Replace line 1 if it looks like `# 作者: X | 版本: ...` (full line, including optional \r before \n)
    $re = [regex]'(?s)^#\s*作者\s*:\s*[^\r\n]*(?:\r?\n)?'
    if ($raw -match $re) {
        $raw = $re.Replace($raw, $newTop, 1)
    } else {
        $raw = $newTop + $raw
    }
    if ($PSCmdlet.ShouldProcess($rel, "Write GitignoreTop (single banner line)")) { Write-AllText $abs $raw }
}

function Inject-CopyrightCurrentBlock([string]$abs,[string]$rel) {
    $raw = Read-AllText $abs
    # 3 fields: 当前维护者 / 当前版本 / 当前日期
    $map3 = [ordered]@{
        '当前维护者' = Expand-Tokens '当前维护者: {AUTHOR} ({GITHUB_OWNER})'
        '当前版本'   = Expand-Tokens '当前版本: {VERSION_TAGV}'
        '当前日期'   = Expand-Tokens '当前日期: {VERSION_DATE}'
    }
    foreach ($k in $map3.Keys) {
        $re = [regex]([string]::Format('(?m)^{0}\s*:\s*.+$', [regex]::Escape($k)))
        if ($raw -match $re) { $raw = $re.Replace($raw, $map3[$k], 1) }
    }
    # Also update original section fields (原版本 / 原日期  etc. keep static? -> leave untouched unless value == old v0.0.1, no, keep ORIGINAL untouched per COPYRIGHT policy)
    if ($PSCmdlet.ShouldProcess($rel, "Write CopyrightCurrentBlock (维护者/版本/日期 3 lines)")) { Write-AllText $abs $raw }
}

# ---------- 1. Iterate Targets, call correct handler ----------
$okCount = 0
$skipCount = 0
foreach ($t in $META.Targets) {
    $rel = $t.Path
    $abs = Join-Path $REPO_ROOT $rel
    if (-not (Test-Path -LiteralPath $abs -PathType Leaf)) {
        Write-Warning ("[Target SKIP] file not found: {0}" -f $rel)
        $skipCount++
        continue
    }
    switch ($t.InjectType) {
        'MarkdownHeaderQuote'   { Inject-MarkdownHeaderQuote   $abs $rel }
        'PsHeaderBlock'         { Inject-PsHeaderBlock         $abs $rel }
        'PyHeaderComment'       { Inject-PyHeaderComment       $abs $rel }
        'TsHeaderAndFrozenMeta' { Inject-TsHeaderAndFrozenMeta $abs $rel }
        'PackageJson'           { Inject-PackageJson           $abs $rel }
        'EnvExample'            { Inject-EnvExample            $abs $rel }
        'SkillMdFrontmatter'    { Inject-SkillMdFrontmatter    $abs $rel }
        'GitignoreTop'          { Inject-GitignoreTop          $abs $rel }
        'CopyrightCurrentBlock' { Inject-CopyrightCurrentBlock $abs $rel }
        default { Write-Warning ("[Target SKIP] Unknown InjectType={0} for {1}" -f $t.InjectType, $rel); $skipCount++ ; continue }
    }
    $okCount++
    Write-Verbose ("[OK] InjectType={0,-22} -> {1}" -f $t.InjectType, $rel)
}

# ---------- 2. Summary ----------
Write-Host ''
Write-Host '=============================================================' -ForegroundColor Magenta
Write-Host (' apply-project-meta.ps1: SSOT -> {0} Targets injection DONE' -f $META.Targets.Count) -ForegroundColor Magenta
Write-Host (' SSOT version: {0}  ({1})' -f $V.versionTagV, $V.date) -ForegroundColor DarkCyan
Write-Host (' Author      : {0}   Copyright holder: {1}' -f $L.author, $L.copyrightHolder) -ForegroundColor DarkCyan
Write-Host (' OK={0} / SKIP={1} / Total={2}' -f $okCount, $skipCount, $META.Targets.Count) -ForegroundColor Green
Write-Host (' Next step: run .\scripts\self_check.ps1 to verify STRICT {0}/{0} gates' -f $S.gateCount) -ForegroundColor DarkGreen
Write-Host '============================================================='

exit 0
