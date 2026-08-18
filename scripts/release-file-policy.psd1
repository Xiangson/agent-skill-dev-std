@{
    # ---------- Metadata ----------
    PolicyVersion   = '1.0.0'
    PolicyAuthor    = 'YSir'
    PolicyDate      = '2026-08-14'
    PolicyCopyright = 'Copyright (c) 2026 YSir. All rights reserved.'
    RepoSlug        = 'agent-skill-dev-std'
    DiagramProfile  = 'Standard'

    # ---------- Include root files ----------
    IncludeRootFiles = @(
        'SKILL.md',
        'SKILL_PUBLIC.md',
        'README.md',
        'CHANGELOG.md',
        'check_env.ps1',
        'package.json',
        'tsconfig.json',
        '.env.example',
        '.gitignore',
        '.vscodeignore',
        'LICENSE.md',
        'LICENSE.zh-CN.md',
        'COPYRIGHT-AND-ATTRIBUTION.md',
        'INTERNAL-USE-NOTICE.zh-CN.md'
    )

    # ---------- Include whole subdirectories ----------
    IncludeDirs = @(
        'src',
        'scripts',
        'docs',
        'schemas',
        'assets',
        'templates'
    )

    # ---------- Exclude patterns (relative path match) ----------
    ExcludePatterns = @(
        'node_modules\*',
        '.venv\*',
        '__pycache__\*',
        'out\*',
        '.vscode\*',
        '.vscode-test\*',
        '.idea\*',
        'dist\*',
        '_stage_*\*',
        '*.vsix',
        '.env',
        '.env.local',
        '.env.*.local',
        '*.key',
        '*.pem',
        '*.log',
        '*.tmp',
        '*.temp',
        '.trae\*',
        '.cache\*',
        '.DS_Store',
        'Thumbs.db',
        '.git\*'
    )

    # ---------- Entry scripts: header meta MUST be present (self_check gate) ----------
    EntryScripts = @(
        'check_env.ps1',
        'scripts\self_check.ps1',
        'scripts\build_release.ps1',
        'scripts\verify_release.ps1',
        'scripts\deploy_to_workbuddy.ps1',
        'scripts\apply-project-meta.ps1',
        'scripts\verify-project-meta.ps1'
    )

    # ---------- SSOT project metadata PSD1 (new; keep with scripts) ----------
    RequiredKeyFiles = @(
        'scripts\project-meta.psd1'
    )

    # ---------- Key Python generator scripts (self_check gate) ----------
    PythonKeyScripts = @(
        'scripts\generate_skill_public.py'
    )

    # ---------- Required docs navigation for README (self_check gate) ----------
    DocsNavigation = @(
        'README.md',
        'CHANGELOG.md',
        'docs\usage.md',
        'docs\architecture-and-flow.md',
        'docs\operations-runbook.md',
        'docs\release.md',
        'docs\publish-deploy-handbook.md',
        'docs\diagrams.md'
    )

    # ---------- SKILL_PUBLIC generator ----------
    SkillPublicGenerator = @{
        ScriptPath  = 'scripts\generate_skill_public.py'
        InputFile   = 'SKILL.md'
        OutputFile  = 'SKILL_PUBLIC.md'
        DefaultArgs = @('--encoding', 'utf-8')
    }
}
