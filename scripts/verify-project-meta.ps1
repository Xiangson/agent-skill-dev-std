# =========================================================
# scripts/verify-project-meta.ps1
# =========================================================
# Author: YSir
# Version: 0.0.1
# Date: 2026-08-18
# Copyright: Copyright (c) 2026 YSir. All rights reserved.
# License: GNU AGPLv3
# =========================================================
# Purpose:
#   STATICALLY verify that EVERY registered target in SSOT
#   (scripts/project-meta.psd1 Section 7 Targets) matches
#   the SSOT EXPECTED values on author / version / date /
#   copyright / WorkBuddy defaults / main tag / frozen etc.
#   NO file system mutations.
#
#   Called by:
#     A. User manually -> prints all registered targets PASS/FAIL table
#     B. scripts/self_check.ps1 Group 3 (META-7/8/9) via
#        `& .\scripts\verify-project-meta.ps1 -AsSelfCheckGroup`
#        which returns the @{PassCount/TotalCount/Failures} hashtable
#        for self_check to consume as 3 META checks
#
# Usage:
#   .\scripts\verify-project-meta.ps1
#   .\scripts\verify-project-meta.ps1 -AsSelfCheckGroup
#   .\scripts\verify-project-meta.ps1 -Verbose
#
# Exit codes (standalone): 0 = all targets pass; 1 = mismatch(s)
# =========================================================

[CmdletBinding()]
param(
    [switch]$AsSelfCheckGroup   # when called FROM self_check.ps1; returns hashtable not exit code
)

$ErrorActionPreference = 'Stop'
$SCRIPT_FILE = $MyInvocation.MyCommand.Path
$SCRIPT_DIR  = Split-Path -Parent $SCRIPT_FILE
$REPO_ROOT   = Split-Path -Parent $SCRIPT_DIR
Set-Location $REPO_ROOT -ErrorAction Stop

$SSOT_PATH = Join-Path $SCRIPT_DIR 'project-meta.psd1'
if (-not (Test-Path -LiteralPath $SSOT_PATH -PathType Leaf)) {
    if ($AsSelfCheckGroup) { return @{ Ok=$false; Failures=@('FILE MISSING: scripts/project-meta.psd1'); PassCount=0; TotalCount=3 } }
    Write-Error '[FATAL] SSOT missing: scripts/project-meta.psd1'
    exit 1
}
try { $META = Import-PowerShellDataFile -LiteralPath $SSOT_PATH }
catch {
    if ($AsSelfCheckGroup) { return @{ Ok=$false; Failures=@("IMPORT FAIL: $($_.Exception.Message)"); PassCount=0; TotalCount=3 } }
    Write-Error "[FATAL] SSOT parse error: $($_.Exception.Message)"
    exit 1
}

$P = $META.Project; $V = $META.Version; $L = $META.Legal; $W = $META.WorkBuddy; $S = $META.Strict
$failures = [System.Collections.Generic.List[string]]::new()
$pass = 0
$total = 0

function Get-Utf8Text([string]$abs) { return [System.IO.File]::ReadAllText($abs, [System.Text.UTF8Encoding]($true)) }
function Add-Fail([string]$msg) { $script:failures.Add($msg); Write-Warning ("  FAIL: {0}" -f $msg) }
function Add-Pass([string]$id,[string]$msg="") { $script:pass++; Write-Verbose ("  [PASS-{0}] {1}" -f $id,$msg) }

foreach ($t in $META.Targets) {
    $rel = $t.Path
    $abs = Join-Path $REPO_ROOT $rel
    if (-not (Test-Path -LiteralPath $abs -PathType Leaf)) {
        # Only add 1 failure per missing file (not repeated for same target rel multiple times)
        if (-not ($failures -like "*FILE MISSING:$rel*")) {
            Add-Fail ("FILE MISSING: {0}" -f $rel)
            $total++; continue
        }
    }
    $raw = Get-Utf8Text $abs
    $total++

    switch ($t.InjectType) {
        'MarkdownHeaderQuote' {
            $expA = "> **作者**: $($L.author)";          if ($raw -notmatch [regex]::Escape($expA)) { Add-Fail ("{0}: 作者 头部不匹配 (expect=[$expA])" -f $rel); continue }
            $expV = "> **版本**: $($V.versionTagV)";     if ($raw -notmatch [regex]::Escape($expV)) { Add-Fail ("{0}: 版本 头部不匹配 (expect=[$expV])" -f $rel); continue }
            $expD = "> **日期**: $($V.date)";            if ($raw -notmatch [regex]::Escape($expD)) { Add-Fail ("{0}: 日期 头部不匹配 (expect=[$expD])" -f $rel); continue }
            $expC = "> **版权**: $($L.copyrightText)";   if ($raw -notmatch [regex]::Escape($expC)) { Add-Fail ("{0}: 版权 头部不匹配 (expect=[$expC])" -f $rel); continue }
            Add-Pass $rel ("MD 4 行元信息匹配")
        }
        'CopyrightCurrentBlock' {
            $expM = "当前维护者: $($L.author) ($($P.githubOwner))"
            $expV = "当前版本: $($V.versionTagV)"
            $expD = "当前日期: $($V.date)"
            if ($raw -notmatch [regex]::Escape($expM)) { Add-Fail ("{0}: 当前维护者不匹配 [{1}]" -f $rel,$expM); continue }
            if ($raw -notmatch [regex]::Escape($expV)) { Add-Fail ("{0}: 当前版本不匹配 [{1}]"   -f $rel,$expV); continue }
            if ($raw -notmatch [regex]::Escape($expD)) { Add-Fail ("{0}: 当前日期不匹配 [{1}]"   -f $rel,$expD); continue }
            Add-Pass $rel ("COPYRIGHT 当前维护者/版本/日期 匹配")
        }
        'PsHeaderBlock' {
            $exp = @(
                ('Author: '    + $L.author),
                ('Version: '   + $V.semantic),
                ('Date: '      + $V.date),
                ('Copyright: ' + $L.copyrightText)
            )
            $okAll = $true
            foreach ($e in $exp) { if ($raw -notmatch [regex]::Escape($e)) { Add-Fail ("{0}: PS 头部缺 [{1}]" -f $rel,$e); $okAll = $false; break } }
            if (-not $okAll) { continue }
            Add-Pass $rel ("PS1 4 Token 匹配")
        }
        'PyHeaderComment' {
            $enA = ('# Author: '    + $L.author)
            $enV = ('# Version: '   + $V.semantic)
            $enD = ('# Date: '      + $V.date)
            $enC = ('# Copyright: ' + $L.copyrightText)
            $zhA = ('# 作者: '    + $L.author)
            $zhV = ('# 版本: '    + $V.semantic)
            $zhD = ('# 日期: '    + $V.date)
            $zhC = ('# 版权: '    + $L.copyrightText)
            foreach ($need in @($enA,$enV,$enD,$enC,$zhA,$zhV,$zhD,$zhC)) {
                if ($raw -notmatch [regex]::Escape($need)) { Add-Fail ("{0}: PY 头部缺 [{1}]" -f $rel,$need); continue 2 }
            }
            Add-Pass $rel ("PY 中英 8 Token 匹配")
        }
        'TsHeaderAndFrozenMeta' {
            $zhA = (' * 作者: ' + $L.author)
            $zhV = (' * 版本: ' + $V.semantic)
            $zhD = (' * 日期: ' + $V.date)
            $zhC = (' * 版权: ' + $L.copyrightText)
            $fmVer = ("  version: '{0}',"  -f $V.semantic)
            $fmD   = ("  frozenDate: '{0}'," -f $V.date)
            $fmA   = ("  author: '{0}',"   -f $L.author)
            $fmC   = ("  copyright: '{0}'," -f $L.copyrightText)
            foreach ($need in @($zhA,$zhV,$zhD,$zhC,$fmVer,$fmD,$fmA,$fmC)) {
                if ($raw -notmatch [regex]::Escape($need)) { Add-Fail ("{0}: TS 头部/FROZEN_META 缺 [{1}]" -f $rel,$need); continue 2 }
            }
            Add-Pass $rel ("TS 头部注释 4 行 + FROZEN_META 4 字段 匹配")
        }
        'PackageJson' {
            try { $pkg = $raw | ConvertFrom-Json -ErrorAction Stop }
            catch { Add-Fail ("{0}: JSON parse error: {1}" -f $rel, $_.Exception.Message); continue }
            if ($pkg.version -ne $V.semantic)      { Add-Fail ("{0}: version [{1}] != [{2}]"  -f $rel,$pkg.version,$V.semantic); continue }
            if ($pkg.name -ne $P.name)             { Add-Fail ("{0}: name [{1}] != [{2}]"     -f $rel,$pkg.name,$P.name); continue }
            if ($pkg.displayName -ne $P.displayName) { Add-Fail ("{0}: displayName [{1}] != [{2}]" -f $rel,$pkg.displayName,$P.displayName); continue }
            if ($pkg.publisher -ne $P.publisher)   { Add-Fail ("{0}: publisher [{1}] != [{2}]"-f $rel,$pkg.publisher,$P.publisher); continue }
            if ($pkg.author.name -ne $L.author)    { Add-Fail ("{0}: author.name [{1}] != [{2}]" -f $rel,$pkg.author.name,$L.author); continue }
            if ($pkg.author.copyright -ne $L.copyrightText) { Add-Fail ("{0}: author.copyright [{1}] != [{2}]" -f $rel,$pkg.author.copyright,$L.copyrightText); continue }
            $expectedBuild  = "build_release.ps1 -RepoSlug $($P.repoSlug) -Version $($V.semantic)"
            $expectedDeploy = "deploy_to_workbuddy.ps1 -RepoSlug $($P.repoSlug) -Version $($V.semantic)"
            if ($pkg.scripts.'build:release' -notmatch [regex]::Escape($expectedBuild))   { Add-Fail ("{0}: scripts.build:release 缺少参数 [{1}]"  -f $rel,$expectedBuild); continue }
            if ($pkg.scripts.'deploy:workbuddy' -notmatch [regex]::Escape($expectedDeploy)) { Add-Fail ("{0}: scripts.deploy:workbuddy 缺少参数 [{1}]" -f $rel,$expectedDeploy); continue }
            Add-Pass $rel ("package.json 6 元字段 + 2 scripts Version 参数匹配")
        }
        'EnvExample' {
            $top = ('# 作者: {0} | 版本: {1} | 日期: {2} | 版权: {3}' -f $L.author,$V.semantic,$V.date,$L.copyrightShort)
            if ($raw -notmatch [regex]::Escape($top)) { Add-Fail ("{0}: top header 不匹配" -f $rel); continue }
            $pv = "PROJECT_VERSION=$($V.semantic)"
            $pa = "PROJECT_AUTHOR=$($L.author)"
            $pr = "REPO_SLUG=$($P.repoSlug)"
            $go = "GITHUB_OWNER=$($P.githubOwner)"
            $gr = "GITHUB_REPO=$($P.githubRepo)"
            foreach ($need in @($pv,$pa,$pr,$go,$gr)) {
                if ($raw -notmatch [regex]::Escape($need)) { Add-Fail ("{0}: 缺 [{1}]" -f $rel,$need); continue 2 }
            }
            Add-Pass $rel (".env.example 顶部行 + PROJECT_/GITHUB_ 5 变量匹配")
        }
        'SkillMdFrontmatter' {
            $need = @(
                ('version: '              + $V.semantic),
                ('author: '               + $L.author),
                ('date: '                 + $V.date),
                ('copyright: '            + $L.copyrightText),
                ('frozen_date: '          + $V.date),
                ('frozen_by: '            + $P.frozenBy),
                ('repo_slug: '            + $P.repoSlug),
                ('github_owner: '         + $P.githubOwner),
                ('github_repo: '          + $P.githubRepo),
                ('deployment_method: '    + $P.deployMethod),
                ('workbuddy_skill_root: ' + $W.skillRootDefault),
                ('main_tag: '             + $V.mainTag),
                ('diagram_profile: '      + $P.diagramProfile),
                ('name: '                 + $P.displayName)
            )
            foreach ($e in $need) {
                if ($raw -notmatch [regex]::Escape($e)) { Add-Fail ("{0}: frontmatter 缺 [{1}]" -f $rel,$e); continue 2 }
            }
            $banner = ('**版本**: {0} | **固化日期**: {1} | **固化人**: {2}' -f $V.versionTagV,$V.date,$P.frozenBy)
            if ($raw -notmatch [regex]::Escape($banner)) { Add-Fail ("{0}: 固化声明 banner 不匹配 [{1}]" -f $rel,$banner); continue }
            Add-Pass $rel ("SKILL.md frontmatter 14 字段 + 固化 banner 匹配 (保留 allowed-tools INTACT)")
        }
        'GitignoreTop' {
            $exp = ('# 作者: {0} | 版本: {1} | 日期: {2} | 版权: {3}' -f $L.author,$V.semantic,$V.date,$L.copyrightShort)
            if ($raw -notmatch [regex]::Escape($exp)) { Add-Fail ("{0}: top line 不匹配 [{1}]" -f $rel,$exp); continue }
            Add-Pass $rel (".gitignore 顶部行匹配")
        }
        default {
            Add-Fail ("{0}: 未知 InjectType={1}" -f $rel,$t.InjectType)
        }
    }
}

# Build self-check consumable 3 META items (META-7 / META-8 / META-9)
#   META-7 = SSOT parseable AND exists
#   META-8 = ALL registered Targets match (atomic)
#   META-9 = SSOT vs SKILL.md vs package.json vs extension.ts FROZEN_META triple version/author/date cross-check
$ssotOk  = $true
$targetsAllMatch = ($failures.Count -eq 0)

# META-9 cross-check
$crossOk = $true
try {
    $skill   = Get-Utf8Text (Join-Path $REPO_ROOT 'SKILL.md')
    $pkg     = (Get-Utf8Text (Join-Path $REPO_ROOT 'package.json')) | ConvertFrom-Json
    $extRaw  = Get-Utf8Text (Join-Path $REPO_ROOT 'src/extension.ts')
    $skillVer = if ($skill -match '(?m)^version:\s*([\d.]+)\s*$') { $Matches[1] } else { '' }
    $skillA   = if ($skill -match '(?m)^author:\s*(\S+)\s*$')   { $Matches[1] } else { '' }
    $skillD   = if ($skill -match '(?m)^date:\s*(\S+)\s*$')     { $Matches[1] } else { '' }
    if ($skillVer -ne $V.semantic)  { $crossOk = $false; Add-Fail ("CROSS-CHECK: SKILL.md version [{0}] != SSOT [{1}]" -f $skillVer,$V.semantic) }
    if ($skillA -ne $L.author)      { $crossOk = $false; Add-Fail ("CROSS-CHECK: SKILL.md author [{0}] != SSOT [{1}]" -f $skillA,$L.author) }
    if ($skillD -ne $V.date)        { $crossOk = $false; Add-Fail ("CROSS-CHECK: SKILL.md date [{0}] != SSOT [{1}]" -f $skillD,$V.date) }
    if ($pkg.version -ne $V.semantic) { $crossOk = $false; Add-Fail ("CROSS-CHECK: package.json version [{0}] != SSOT [{1}]" -f $pkg.version,$V.semantic) }
    $fmVersion = ("  version: '{0}'," -f $V.semantic)
    if ($extRaw -notmatch [regex]::Escape($fmVersion)) { $crossOk = $false; Add-Fail ("CROSS-CHECK: extension.ts FROZEN_META.version != SSOT [{0}]" -f $fmVersion) }
}
catch { $crossOk = $false; Add-Fail ("CROSS-CHECK EXCEPTION: {0}" -f $_.Exception.Message) }

$selfCheckGroup3Items = @(
    @{ Id='META-7'; Title='SSOT project-meta.psd1 exists + Import-PowerShellDataFile OK'; Ok=$ssotOk },
    @{ Id='META-8'; Title=('SSOT {0} Targets header injection ALL match' -f $total); Ok=$targetsAllMatch; Detail=("{0}/{1} PASS, failures={2}" -f $pass,$total,$failures.Count) },
    @{ Id='META-9'; Title='SSOT vs SKILL.md vs package vs extension FROZEN_META cross'; Ok=$crossOk;        Detail="version=$($V.semantic) author=$($L.author) date=$($V.date)" }
)

if ($AsSelfCheckGroup) {
    # Return flat array consumable by self_check.ps1 loop
    return @{
        Items    = $selfCheckGroup3Items
        Failures = $failures.ToArray()
    }
}

# Standalone: print table + exit 0/1
Write-Host ''
Write-Host '=============================================================' -ForegroundColor Magenta
Write-Host (' verify-project-meta.ps1: SSOT -> {0} Targets STATIC VERIFY' -f $META.Targets.Count) -ForegroundColor Magenta
Write-Host (' SSOT version: {0} ({1})' -f $V.versionTagV,$V.date) -ForegroundColor DarkCyan
Write-Host (' Targets pass: {0}/{1}' -f $pass,$total) -ForegroundColor $(if ($targetsAllMatch) {'Green'} else {'Red'})
Write-Host (' Cross-check:  {0} (SSOT vs SKILL.md/package/FROZEN_META)' -f $(if ($crossOk) {'PASS'} else {'FAIL'})) -ForegroundColor $(if ($crossOk) {'Green'} else {'Red'})
Write-Host '============================================================='
if ($failures.Count -gt 0) {
    Write-Host "`nFAILURES LIST ($($failures.Count)):" -ForegroundColor Red
    $failures | ForEach-Object { Write-Host ('  - {0}' -f $_) -ForegroundColor DarkRed }
    exit 1
}
Write-Host ("`n[OK] All SSOT targets verified. Next: self_check.ps1 (Strict {0}/{0})." -f $S.gateCount) -ForegroundColor Green
exit 0
