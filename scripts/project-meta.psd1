# =========================================================
# Project Metadata SSOT (Single Source of Truth)
# =========================================================
# File: scripts/project-meta.psd1
# Purpose:
#   CENTRAL PLACE for all author / version / copyright / date /
#   project description / strict gate / doc header / injection
#   target rules.
#
#   ANY project-wide metadata change SHOULD ONLY be made HERE,
#   then run:
#       .\scripts\apply-project-meta.ps1
#   which will REFRESH all 23+ headers / frontmatters / frozen
#   objects / package fields in the entire repo in ONE go.
#
#   This file itself is FROZEN in structure (7 sections below).
#   Only leaf VALUES should be updated; do NOT rename keys.
#
# Reader: Import-PowerShellDataFile -LiteralPath .\scripts\project-meta.psd1
# Python reader: parse_psyche_psd1() inside scripts/apply-project-meta.ps1 (minimal regex)
# =========================================================
#
# =========================================================
# SSOT EDIT BLOCK —— ONLY EDIT VALUES HERE FOR DAILY USE
# =========================================================
# 提示：
#   日常只需要改下列 6 组值；其它所有位置均为字面量同步引用，
#   任何版本 / 日期变更均会在 Import-PowerShellDataFile 后
#   由 apply-project-meta.ps1 自动批量注入到 23+ 个下游文件。
#   (PSD1 不允许 $VAR，因此以下所有值为纯字面量)
# ---------------------------------------------------------
# A. Version bump (改版本时必改 3 行)
#     semantic      : 0.0.1 / 0.0.2 / 0.1.0 ... (SemVer 2)
#     date          : YYYY-MM-DD  (发布当日日期；当前 = 2026-08-18)
#     versionTagV   : 'v' + semantic  (例: v0.0.1)
# B. Identity (skill-release-docs §6 固定版权持有人)
#     author        : YSir   (FROZEN —— 不允许改)
#     copyrightHolder : YSir  (FROZEN —— 不允许改)
#     maintainer    : 派生项目可填 "YourName (GitHubOwner)"
# C. Project (项目身份信息)
#     name/repoSlug/githubOwner/githubRepo/displayName
# D. Strict gate 总数  (仅在新增门禁时改，非版本日常改)
# E. 版权年份 year  (随 date 的年份变化)
# F. 主 Tag:  mainTag  = 'skill/<repoSlug>/<versionTagV>'
# =========================================================
@{
    # =====================================================
    # Section 1: Project Identity
    # =====================================================
    Project = @{
        name           = 'agent-skill-dev-std'
        displayName    = 'Agent Skill Dev Standard'
        description    = 'Trae / Codex / WorkBuddy 平台 Agent 与 Skill 开发标准模板 - 固化锁定版。提供发布链全流程、文档分层、VS Code 扩展入口、离线部署安装包、安装运维文档。非经 YSir 显式授权，严禁修改本技能规范。'
        longDescription= 'Trae / Codex / WorkBuddy 三端 Agent & Skill 开发的标准基盘（Strict 模式 45 门禁）。模板内置：VS Code 扩展 5 条命令面板、SKILL.md 规范双入口（内部/公开版）、发布链 4 脚本（self_check/build_release/verify_release/deploy_to_workbuddy + apply/verify project-meta）、8 层 WorkBuddy 真实运行环境自动探测、8 份文档分层薄导航、Standard 档位 7 张 Mermaid 图集。'
        repoSlug       = 'agent-skill-dev-std'
        githubOwner    = 'Xiangson'
        githubRepo     = 'agent-skill-dev-std'
        repositoryUrl  = 'https://github.com/Xiangson/agent-skill-dev-std'
        homepageUrl    = 'https://github.com/Xiangson/agent-skill-dev-std#readme'
        bugsUrl        = 'https://github.com/Xiangson/agent-skill-dev-std/issues'
        deployMethod   = 'ZIP_IMPORT'
        diagramProfile = 'Standard'   # skill-release-docs: Minimal | Standard | Advanced
        frozen         = $true
        frozenBy       = 'YSir'
        frozenNotice   = '本项目已纳入固化锁定范围。非经 YSir 显式授权，严禁修改作者/版本/版权/冻结日期字段、严禁修改门禁总数与判定阈值。'
        vscodeMinVer   = '^1.80.0'
        publisher      = 'YSir'
        categories     = @('Other','Snippets','Programming Languages')
        keywords       = @('trae','codex','workbuddy','agent','skill','ai','template','standard')
    }

    # =====================================================
    # Section 2: Version / Release Coordinates
    # =====================================================
    Version = @{
        semantic      = '0.0.1'        # MAJOR.MINOR.PATCH (SemVer 2) —— 日常版本改这行 (配合 date / mainTag 改)
        date          = '2026-08-18'   # YYYY-MM-DD of release     —— 发布时改为今天
        year          = '2026'         # used in copyright          —— 与 date 年份保持一致
        versionTagV   = 'v0.0.1'       # Keep-a-Changelog section header format (= 'v' + semantic)
        tagFormula    = 'skill/{REPO_SLUG}/v{SEMVER}'   # skill-release-docs §1 (固化公式，无需改)
        compatibleTag = ''             # leave empty = no compat tag
        mainTag       = 'skill/agent-skill-dev-std/v0.0.1'   # 按 §1 Tag 公式: skill/<repoSlug>/<versionTagV>
    }

    # =====================================================
    # Section 3: Legal / Attribution (Fixed owner per skill-release-docs §6)
    # =====================================================
    Legal = @{
        author           = 'YSir'                 # FROZEN per §6
        authorEnglish    = 'YSir'                 # FROZEN
        maintainer       = 'YSir (Xiangson)'      # 派生项目: "您的名字 (您的 GitHub ID)"
        copyrightHolder  = 'YSir'                 # FROZEN: DO NOT CHANGE per §6 copyright holder fixed to YSir
        copyrightText    = 'Copyright (c) 2026 YSir. All rights reserved.'   # year = Version.year; holder = copyrightHolder
        copyrightShort   = 'Copyright (c) 2026 YSir'                            # 用于顶部 banner 短行
        licenseShort     = 'GNU AGPLv3'
        licenseFull      = 'GNU Affero General Public License v3.0'
        licenseFile      = 'LICENSE.md'
        copyrightBannerZH= '版权: Copyright (c) 2026 YSir. 保留所有权利。'
        licenseZh        = 'GNU AGPLv3（中文）'
    }

    # =====================================================
    # Section 4: WorkBuddy Runtime Defaults
    # =====================================================
    WorkBuddy = @{
        skillRootDefault = 'auto-detect'   # empty | auto-detect = deploy_to_workbuddy.ps1 8-layer probe
        deployMethods    = @('ZIP_IMPORT','COPY_DIR','GIT_CLONE')
        userProfileHint  = 'USERPROFILE\.workbuddy\skills (e.g. D:\Users\YS\.workbuddy\skills, C:\Users\YS\.workbuddy\skills)'
    }

    # =====================================================
    # Section 5: Strict Gate Targets (self_check numbers)
    # =====================================================
    Strict = @{
        gateCount       = 45   # Strict (ENV 5 + FILE 17 + META 9 + DOC 5 + SCRIPT 7 + PY 2) = 45 gates (v0.0.1 baseline)
        groupCounts = @{
            ENV    = 5
            FILE   = 17   # +1 = scripts/project-meta.psd1
            META   = 9    # +3 = META-7 SSOT 存在 / 可导入 / 与 SKILL|package|extension 一致
            DOC    = 5
            SCRIPT = 7    # +2 = apply-project-meta.ps1 / verify-project-meta.ps1 (header tokens)
            PY     = 2
        }
        formatVersion = 'v1.0'   # of this PSD1 structure
    }

    # =====================================================
    # Section 6: Doc Header Templates (used by MD/PS/PY/TS inject via {TOKEN}s)
    # =====================================================
    DocHeaders = @{
        MarkdownQuoteLineTemplate = @(
            '> **作者**: {AUTHOR}',
            '> **版本**: {VERSION_TAGV}',
            '> **日期**: {VERSION_DATE}',
            '> **版权**: {COPYRIGHT_TEXT}',
            '> **许可**: {LICENSE_SHORT}'
        )
        PsHeaderTokenTemplate = @(
            'Author: {AUTHOR}',
            'Version: {VERSION_SEM}',
            'Date: {VERSION_DATE}',
            'Copyright: {COPYRIGHT_TEXT}',
            'License: {LICENSE_SHORT}'
        )
        PyHeaderLine1_EN = '# Author: {AUTHOR}  |  Version: {VERSION_SEM}  |  Date: {VERSION_DATE}'
        PyHeaderLine2_EN = '# Copyright: {COPYRIGHT_TEXT}  |  License: {LICENSE_SHORT}'
        PyHeaderLine1_ZH = '# 作者: {AUTHOR}  |  版本: {VERSION_SEM}  |  日期: {VERSION_DATE}'
        PyHeaderLine2_ZH = '# 版权: {COPYRIGHT_TEXT}  |  许可: {LICENSE_SHORT}'
        GitignoreTop     = '# 作者: {AUTHOR} | 版本: {VERSION_SEM} | 日期: {VERSION_DATE} | 版权: {COPYRIGHT_SHORT}'
    }

    # =====================================================
    # Section 7: Targets - WHERE to inject WHICH values
    # =====================================================
    # InjectType enumeration (handled in apply-project-meta.ps1):
    #   1. MarkdownHeaderQuote   -> replace the first 4-7 lines starting with `> **XXX**:` block in MD file
    #   2. PsHeaderBlock         -> replace Author/Version/Date/Copyright/License 5 token lines inside PS1 `# ===` top block
    #   3. PyHeaderComment       -> replace 5 lines `# Author/Version/Date/Copyright/License` in PY header
    #   4. TsHeaderAndFrozenMeta -> replace TS /* */ header AND FROZEN_META object fields
    #   5. PackageJson           -> JSON modify: version/author/publisher/copyright/scripts (build:release, deploy:workbuddy Version param)
    #   6. EnvExample            -> line 4-5 header comment, PROJECT_VERSION / PROJECT_AUTHOR / WORKBUDDY_SKILL_ROOT values
    #   7. SkillMdFrontmatter    -> YAML frontmatter L2-L29 fields (SKILL.md frontmatter; LEAVE allowed-tools untouched!)
    #   8. GitignoreTop          -> replace the 1st comment line of .gitignore
    #   9. CopyrightCurrentBlock -> replace 3 lines in COPYRIGHT-AND-ATTRIBUTION: 当前维护者/版本/日期
    # Targets are sorted for stable apply order
    # =====================================================
    Targets = @(
        # --- Markdown (InjectType=MarkdownHeaderQuote) [13 items] ---
        @{ Path='README.md';                           InjectType='MarkdownHeaderQuote' },
        @{ Path='CHANGELOG.md';                        InjectType='MarkdownHeaderQuote' },
        @{ Path='docs\usage.md';                       InjectType='MarkdownHeaderQuote' },
        @{ Path='docs\architecture-and-flow.md';       InjectType='MarkdownHeaderQuote' },
        @{ Path='docs\operations-runbook.md';          InjectType='MarkdownHeaderQuote' },
        @{ Path='docs\release.md';                     InjectType='MarkdownHeaderQuote' },
        @{ Path='docs\publish-deploy-handbook.md';     InjectType='MarkdownHeaderQuote' },
        @{ Path='docs\diagrams.md';                    InjectType='MarkdownHeaderQuote' },
        @{ Path='COPYRIGHT-AND-ATTRIBUTION.md';        InjectType='MarkdownHeaderQuote' },
        @{ Path='LICENSE.zh-CN.md';                    InjectType='MarkdownHeaderQuote' },
        @{ Path='INTERNAL-USE-NOTICE.zh-CN.md';        InjectType='MarkdownHeaderQuote' },
        # LICENSE.md has its own slightly different top block, handle via MarkdownHeaderQuote then special-case if miss
        @{ Path='LICENSE.md';                          InjectType='MarkdownHeaderQuote' },
        # --- Special COPYRIGHT-AND-ATTRIBUTION inner block ---
        @{ Path='COPYRIGHT-AND-ATTRIBUTION.md';        InjectType='CopyrightCurrentBlock' },
        # --- PowerShell (7 items) ---
        @{ Path='check_env.ps1';                       InjectType='PsHeaderBlock' },
        @{ Path='scripts\self_check.ps1';              InjectType='PsHeaderBlock' },
        @{ Path='scripts\build_release.ps1';           InjectType='PsHeaderBlock' },
        @{ Path='scripts\verify_release.ps1';          InjectType='PsHeaderBlock' },
        @{ Path='scripts\deploy_to_workbuddy.ps1';     InjectType='PsHeaderBlock' },
        @{ Path='scripts\apply-project-meta.ps1';      InjectType='PsHeaderBlock' },
        @{ Path='scripts\verify-project-meta.ps1';     InjectType='PsHeaderBlock' },
        # --- Python (1 item) ---
        @{ Path='scripts\generate_skill_public.py';    InjectType='PyHeaderComment' },
        # --- TypeScript (extension.ts): header + FROZEN_META ---
        @{ Path='src\extension.ts';                    InjectType='TsHeaderAndFrozenMeta' },
        # --- package.json ---
        @{ Path='package.json';                        InjectType='PackageJson' },
        # --- .env.example ---
        @{ Path='.env.example';                        InjectType='EnvExample' },
        # --- .gitignore top line ---
        @{ Path='.gitignore';                          InjectType='GitignoreTop' },
        # --- SKILL.md YAML frontmatter (last so earlier MD block is overridden by frontmatter later)
        @{ Path='SKILL.md';                            InjectType='SkillMdFrontmatter' }
    )
}
