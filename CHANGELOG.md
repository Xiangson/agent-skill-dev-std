# Changelog

> **作者**: YSir
> **版本**: v0.0.1
> **日期**: 2026-08-14
> **版权**: Copyright (c) 2026 YSir. All rights reserved.
> **许可**: GNU AGPLv3
> **格式规范**: Keep a Changelog 1.1.0 + 组织标准扩展
> **排序规则**: 最新版本在最上方

---

## [v0.0.1] - 2026-08-14

### Added

- **VS Code 扩展入口**: 新增 `package.json` / `tsconfig.json` / `src/extension.ts`，注册 5 个命令（新增 `deployToWorkBuddy`）：
  - `helloWorld`: 验证扩展激活
  - `createSkill`: Skill 脚手架（预留，将在下个版本实现）
  - `runSelfCheck`: 触发发布链自检
  - `buildRelease`: 触发 ZIP + SHA256 构建
  - `deployToWorkBuddy`: **一键部署到本机真实 WorkBuddy 运行环境（8 层自动探测）**
- **WorkBuddy 自动部署脚本（本轮核心交付）**: 新增 `scripts/deploy_to_workbuddy.ps1`，能力如下：
  - **8 层路径自动探测**（优先级从高到低）：
    1. `$env:WORKBUDDY_SKILL_ROOT` / `$env:WORKBUDDY_ROOT` 显式覆盖
    2. `{USERPROFILE}\.workbuddy\skills`（本机实测命中：`D:\Users\YS\.workbuddy\skills`）
    3. `{APPDATA}\WorkBuddy\skills`
    4. `{LOCALAPPDATA}\Programs\WorkBuddy\resources\skills`
    5. `{PROGRAMDATA}\WorkBuddy\skills`
    6. 注册表 HKLM / HKCU `Uninstall\* → InstallLocation`
    7. 所有盘符枚举（×5 子模式常规路径全量扫描）
    8. `workbuddy.exe` / `wb` CLI in PATH 的父目录反推
  - **根目录 Marker 验证**：命中后必须存在 `skills\` 子目录或至少 1 个 Marker 项（`workbuddy.exe` / `settings.json` / `config.yaml` / `workbuddy.db` / `resources\extensions` / `extensions` / `packages`），防止误命中假目录
  - **软匹配兜底**：若 8 层硬匹配均 0 命中、但 `{USERPROFILE}\.workbuddy\` 已存在，则自动在内部 `mkdir skills` 并记录 `hitBy="soft-match"`
  - **未安装安全退出**：若 WorkBuddy 完全不存在 → **Exit Code 2** 并给出 3 种修复方案（先安装 WorkBuddy / 临时设置环境变量覆盖 / 写 `$PROFILE` 永久生效），**零写入磁盘立即退出**
  - **Source 形态三选一**：`-SourceZip`（Release ZIP）/ `-SourceDir`（任意目录）/ 省略（默认使用 CWD 仓库根）
  - **部署三段式安全链**：备份（`{slug}.bak_{yyyyMMdd_HHmmss}`）→ 若 Force=True 清理目录 → `Copy-Item * -Recurse` → **4 Anchor 验收**（`SKILL.md` / `package.json` / `README.md` / `scripts/release-file-policy.psd1`）
  - **语义化 Exit Code**：`0=成功 / 2=未安装WorkBuddy / 3=Source缺 / 4=SKILL层级错 / 5=锚点缺`
- **Skill 规范**: 新增 `SKILL.md`（固化锁定版 v0.0.1），完整定义技能定位、IO、边界、工作流
- **公开版生成器**: 新增 `scripts/generate_skill_public.py`，剥离敏感字段与固化声明生成 `SKILL_PUBLIC.md`
- **发布链脚本**: 新增 6 份 Strict 模式脚本（新增 deploy_to_workbuddy.ps1）：
  - `check_env.ps1`: 环境自检
  - `scripts/self_check.ps1`: 一键回归（**39 项门禁**，新增 FILE-16 + SCRIPT-05）
  - `scripts/build_release.ps1`: 构建 ZIP + SHA256
  - `scripts/verify_release.ps1`: SHA256 校验
  - `scripts/deploy_to_workbuddy.ps1`: **一键部署到真实 WorkBuddy（本轮新增）**
  - `scripts/release-file-policy.psd1`: 文件白名单单一事实源（EntryScripts 4→5 项）
- **npm 快捷命令**：`package.json` 新增 2 条部署快捷：
  - `npm run deploy:workbuddy` → 一键真实部署
  - `npm run deploy:workbuddy:dryrun` → 仅探测路径不写文件
- **文档八件套**: 新增完整 docs 分层（6 文档 + README + SKILL.md 正文共 52 处独立路径/命令/门禁变更）：
  - `README.md`（薄入口）
  - `CHANGELOG.md`（本文件）
  - `docs/usage.md`
  - `docs/architecture-and-flow.md`
  - `docs/operations-runbook.md`
  - `docs/release.md`
  - `docs/publish-deploy-handbook.md`
  - `docs/diagrams.md`（档位: Standard / 7 张 Mermaid 图，安装路径公式变量化为 `WORKBUDDY_RUNTIME_ROOT\skills\{slug}`）
- **版权与固化文件**: 新增 `LICENSE.md` (AGPLv3)、`LICENSE.zh-CN.md`、`COPYRIGHT-AND-ATTRIBUTION.md`、`INTERNAL-USE-NOTICE.zh-CN.md`
- **环境与配置**: 新增 `.env` / `.env.example`（25+ 参数模板）、`.gitignore`、`.vscodeignore`
- **GitHub 配置**: 新增仓库坐标（Owner: Xiangson，Repo: agent-skill-dev-std）与主发布 Tag

### Changed

- **门禁总数**：`scripts/self_check.ps1` 37 → **39**（新增 FILE-16 = `deploy_to_workbuddy.ps1` 存在性；新增 SCRIPT-05 = `deploy_to_workbuddy.ps1` 头部 4 Token 校验）
- **EntryScripts 白名单**：`scripts/release-file-policy.psd1` EntryScripts 数组 4 → 5 项（新增 `'scripts\deploy_to_workbuddy.ps1'`）
- **安装路径去硬编码**：`.env` / `.env.example` / `SKILL.md` frontmatter 中 `WORKBUDDY_SKILL_ROOT=D:/WorkBuddy/skills` 原值彻底删除；新默认值 `留空 = auto-detect`，推荐使用 `deploy_to_workbuddy.ps1` 8 层自动探测
- **扩展激活事件**：`package.json` activationEvents 4 → 5 条（追加 `onCommand:agent-skill-dev-std.deployToWorkBuddy`）；contributes.commands 4 → 5 条（新增 shortTitle / tooltip 双属性）
- **文档 52 处独立变更（6 文档 + README）**：
  - 所有旧 `D:\WorkBuddy\skills` / `C:\WorkBuddy\skills` 硬编码示例 → 变量化公式 `WORKBUDDY_RUNTIME_ROOT\skills\{slug}` + 本机真实探测示例 `D:\Users\YS\.workbuddy\skills\agent-skill-dev-std\`
  - 新增首选部署命令 4 种场景（默认 Deploy / DryRun / SourceZip / Force-NoBackup）
  - 新增 VS Code 第 5 条命令 + npm 2 条快捷
  - 门禁 37 项 → 39 项（全部文档中同步）
  - FAQ 新增 Q7/Q8/Q9：「导入后 WorkBuddy 不可见 / WorkBuddy Not Detected / 多副本冲突路径错」
  - diagrams.md 中所有公式变量化，真实路径示例改为 D:\Users\YS\.workbuddy\skills\agent-skill-dev-std

### Fixed

- **`release-file-policy.psd1` PSD1 语法错误**：EntryScripts 中写了 `(Join-Path ...)` 表达式导致 `Import-PowerShellDataFile` "无法分析为 PowerShell 数据文件" → 改为纯字符串字面量
- **`build_release.ps1` Copy 递归空目录 Bug**：`Copy-Item -LiteralPath -Recurse` 在 Windows PS 上对「目标不存在」行为不可预测，导致构建结果 4 个 IncludeDir 0 文件空文件夹残留 → 重写 Stage 3 为 `Get-ChildItem` 枚举 + 精确构造 `repoRel` + `mkdir` + 单文件 Copy 透明遍历法，最终 13 子目录文件（src=1, scripts=6, docs=6, schemas=1）全部进入 ZIP
- **`self_check.ps1` DOC 组 README 链接分隔符匹配陷阱**：反斜杠正则去匹配 README Markdown 正斜杠链接导致 DOC-03~05 FAIL → 在 DOC 处同时尝试 `正斜杠版本` 和 `反斜杠版本`，任一命中即为 linkInReadme=True
- **部署层级错经典 Bug**：旧流程从 ZIP 导入时可能多嵌套一层（根目录还包一层 slug 目录），导致 WorkBuddy 加载不到 `SKILL.md` → 新增「Deploy 源一级必须含 SKILL.md」门禁，从源头阻止嵌套导入
- **PS5.1 中文乱码防御**：`deploy_to_workbuddy.ps1` 所有运行时字符串（Write-Host / Warning / Error / Phase 标题）全英文书写，避免 UTF-8 无 BOM 在 PS5.1 下 100% 乱码风险

### Docs

- README.md: 采用薄入口定位，显式导航到全部 8 份核心文档；新增 「WorkBuddy 一键自动部署」章节（首选命令 + DryRun + 未安装处理）
- docs/usage.md: 新增 4 种 deploy CLI 场景详解 + npm 快捷 + VS Code 面板命令 + ExitCode 0/2/3/4/5 含义对照表
- docs/operations-runbook.md: 新增「WorkBuddy 路径定位失败处置 Runbook」「多副本冲突排查 Runbook」
- docs/release.md: 新增 release.md 2.1 白名单 deploy_to_workbuddy.ps1 说明、3.3 39 门禁矩阵、4 差距表 Git 推送未初始化说明、6 Release Notes 模板中新增自动探测部署段落
- docs/publish-deploy-handbook.md: 新增 WorkBuddy「ZIP_IMPORT 手动导入 / deploy_to_workbuddy.ps1 一键部署」双路径对比表，FAQ Q7/Q8/Q9
- docs/diagrams.md: 采用 `Standard` 档位，包含架构图、主流程图、业务泳道图（四泳道：维护者 / 执行环境 / GitHub / WorkBuddy）、时序图、阶段甘特图、2 张业务模板图（可信度矩阵 + 升级路径），安装路径公式全部变量化

### Release

- **主 Tag**: `skill/agent-skill-dev-std/v0.0.1`
- **兼容 Tag**: 无（首个版本，无历史兼容需求）
- **Release Assets**:
  - `agent-skill-dev-std-0.0.1.zip`（96.05 KB，28 个文件，scripts=6 份）
  - `agent-skill-dev-std-0.0.1.zip.sha256`
- **自检结果**: `scripts/self_check.ps1` → **39/39 PASS**（新增 FILE-16 + SCRIPT-05）
- **WorkBuddy 路径探测（本机实测 Dry-Run）**：
  - Detected WorkBuddy Skills Root: `D:\Users\YS\.workbuddy\skills`（hitBy = skills-dir marker）
  - Would install to: `D:\Users\YS\.workbuddy\skills\agent-skill-dev-std\`
  - **DRY-RUN mode. No file system changes.**
- **WorkBuddy 部署首选方式**：`scripts/deploy_to_workbuddy.ps1` 一键部署（8 层自动探测；未安装时 Exit Code 2 + 3 种修复方案退出）；旧方式手动解压 ZIP 到 `skills\` 仅作为备用
- **发布模式**: Strict 模式（完整交付链）
