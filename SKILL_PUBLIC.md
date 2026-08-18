---
name: Agent Skill Dev Standard
description: Trae / Codex / WorkBuddy 平台 Agent 与 Skill 开发标准模板 - 固化锁定版。提供发布链全流程、文档分层、VS Code 扩展入口、离线部署安装包、安装运维文档。非经 YSir 显式授权，严禁修改本技能规范。
version: 0.0.1
frozen: true
frozen_date: 2026-08-18
frozen_by: YSir
author: YSir
date: 2026-08-18
copyright: Copyright (c) 2026 YSir. All rights reserved.
license: GNU AGPLv3
repo_slug: agent-skill-dev-std
github_owner: Xiangson
github_repo: agent-skill-dev-std
deployment_method: ZIP_IMPORT
# workbuddy_skill_root 建议留空 = auto-detect (deploy_to_workbuddy.ps1 8 层探测真实运行环境)
#   1) $env:WORKBUDDY_SKILL_ROOT
#   2) $env:WORKBUDDY_ROOT\skills
#   3) $env:USERPROFILE\.workbuddy\skills  (e.g. C:\Users\YS\.workbuddy\skills  D:\Users\YS\.workbuddy\skills)
#   4) $env:APPDATA\WorkBuddy\skills
#   5) $env:LOCALAPPDATA\Programs\WorkBuddy\resources\skills
#   6) Registry Uninstall\InstallLocation\skills
#   7) 所有盘符: \Users\<YOU>\.workbuddy\skills  \WorkBuddy\skills  \Program Files\WorkBuddy\skills
#   8) workbuddy.exe/wb CLI 父目录\skills
# 仅当 8 层都失败时强制写绝对路径 (不推荐硬编码)
workbuddy_skill_root: auto-detect
main_tag: skill/agent-skill-dev-std/v0.0.1
diagram_profile: Standard
allowed-tools: general_purpose_task,search,Skill,SearchCodebase,Glob,LS,Grep,Read,WebSearch,WebFetch,RunCommand,CheckCommandStatus,StopCommand,GetDiagnostics,DeleteFile,Edit,Write,TodoWrite,AskUserQuestion,NotifyUser,OpenPreview,get_goal,create_goal,update_goal,supabase_get_project,supabase_get_tables,supabase_apply_migration,stripe_get_config,get_llm_config,deploy_to_remote,run_mcp
---


---

# Agent Skill Dev Standard（Agent 与 Skill 开发标准模板）

> **作者**: YSir
> **版本**: v0.0.1
> **日期**: 2026-08-14
> **版权**: Copyright (c) 2026 YSir. All rights reserved.
> **许可**: GNU Affero General Public License v3.0（GNU AGPLv3）
> **别名**: agent-skill-dev-std, agent-skill-template, skill-std

## 1. 技能定位与目标

### 1.1 技能解决什么问题

在开发 Agent 与 Skill 类项目时，团队往往面临以下痛点：
- **发布链不统一**：每个项目的打包、校验、上传、部署方式不同，难以复用
- **文档分层混乱**：README 堆砌信息，缺少架构、运维、发布、部署等专业文档
- **固化缺失**：项目可被任意修改，缺乏版本护城河
- **平台兼容差**：开发完的 Skill 无法直接作为 VS Code 扩展安装到 Trae、Codex、WorkBuddy 等 IDE
- **离线部署困难**：缺少可下载的 ZIP 安装包与 SHA256 校验

本技能作为**标准模板**，强制所有新建 Agent/Skill 项目遵循统一的：
- 发布链（Strict 模式 37/37 门禁）
- 文档分层（薄 README + docs/ 八件套）
- 固化机制（元信息分层 + 锁定声明）
- VS Code 扩展兼容（package.json + extension.ts）
- 离线部署能力（ZIP + SHA256 + 运维文档）

### 1.2 适用场景

本技能适用于（但不限于）：
- 在 Trae / Codex / WorkBuddy 中开发 AI Agent 或 Skill 插件
- 需要对外发布、交付第三方、上传 GitHub Release 的 Skill 项目
- 需要离线部署、内网安装的企业级 Skill
- 需要作为标准 VS Code 扩展（.vsix）安装的项目
- 要求文档完备、流程固化、可追溯的团队协作项目

### 1.3 不适用场景

- 仅本地一次性试验的脚本（请使用 wb-skill-release-kit 的 **Lite** 模式）
- 不需要任何文档的纯私有代码
- 非 PowerShell / TypeScript 技术栈且无法兼容的项目

---

## 2. 输入输出规范

### 2.1 输入（Input）

开发本模板派生的 Skill 时，必须在创建阶段提供以下参数：

| 参数名 | 类型 | 必填 | 示例 | 说明 |
|--------|------|------|------|------|
| `REPO_SLUG` | string | 是 | `my-awesome-skill` | 仓库标识，仅小写字母/数字/连字符 |
| `VERSION` | string | 是 | `1.0.0` | 语义化版本号（SemVer） |
| `GITHUB_OWNER` | string | 是 | `Xiangson` | GitHub 所有者用户名或组织 |
| `DEPLOY_METHOD` | enum | 是 | `ZIP_IMPORT` | 部署方式: ZIP_IMPORT / GIT_CLONE / COPY_DIR |
| `SKILL_NAME_CN` | string | 推荐 | `我的超棒技能` | 技能中文名称，用于文档展示 |
| `TAG_NAME` | string | 可选 | `custom-tag` | 兼容短 Tag，仅在外部系统依赖时使用 |

### 2.2 输出（Output / 交付物）

Strict 模式下必须产出以下交付物，缺一不可：

#### A. 代码与结构
- 完整的 VS Code 扩展结构（package.json / src / tsconfig.json）
- Skill 规范文件（SKILL.md / SKILL_PUBLIC.md）

#### B. 文档分层（docs/ 八件套）
- `README.md`：薄入口 + 文档导航
- `CHANGELOG.md`：版本变更记录
- `docs/usage.md`：使用说明
- `docs/architecture-and-flow.md`：架构与流程
- `docs/operations-runbook.md`：运维手册
- `docs/release.md`：发布基线
- `docs/publish-deploy-handbook.md`：端到端发布部署手册
- `docs/diagrams.md`：Mermaid 可视化图集

#### C. 发布链脚本
- `check_env.ps1`：环境自检
- `scripts/self_check.ps1`：一键回归自检
- `scripts/build_release.ps1`：构建 ZIP + SHA256
- `scripts/verify_release.ps1`：校验 SHA256
- `scripts/generate_skill_public.py`：生成 SKILL_PUBLIC.md

#### D. 发布产物（dist/）
- `dist/{REPO_SLUG}-{VERSION}.zip`：离线部署安装包
- `dist/{REPO_SLUG}-{VERSION}.zip.sha256`：SHA256 校验文件

---

## 3. 运行环境与依赖

### 3.1 最小运行环境

| 环境项 | 最低版本 | 推荐版本 | 说明 |
|--------|----------|----------|------|
| 操作系统 | Windows 10 21H2 | Windows 11 | （Strict 模式要求 PowerShell） |
| PowerShell | 5.1 | 7.4+ | 发布链脚本依赖 PS 语法 |
| Python | 3.9 | 3.11+ | SKILL_PUBLIC 生成器需要 |
| Node.js | 16 LTS | 20 LTS | VS Code 扩展编译 |
| TypeScript | 5.1 | 5.4+ | 扩展开发语言 |
| Git | 2.30 | 2.45+ | 版本管理与 Tag |

### 3.2 工作目录边界（安全约束）

```
固化写入范围（Safe Write Scope）:
├─ 仓库根目录 {REPO_ROOT}               ← 允许生成文件
├─ {REPO_ROOT}/scripts/                 ← 允许生成/修改脚本
├─ {REPO_ROOT}/docs/                    ← 允许生成文档
├─ {REPO_ROOT}/dist/                    ← 允许生成发布产物
├─ {REPO_ROOT}/src/                     ← 允许修改扩展代码
├─ {WORKBUDDY_SKILL_ROOT}/{REPO_SLUG}/  ← 仅部署时允许写入
└─ ❌ 系统目录、用户目录、其他项目根     ← 严禁越界写入
```

**强制执行**：
- 所有路径处理使用正斜杠 `/`，跨平台语义纯净
- 严禁在路径字面量中内嵌反斜杠 `\`
- 严禁直接使用 `Join-Path` 混合反斜杠字面量

### 3.3 升级护城河三原则

本模板强制所有派生 Skill 遵循：
1. **Symbol 纯洁性**：全局命名空间、命令前缀、导出标识符必须携带 `{REPO_SLUG}` 前缀，避免与其他 Skill 冲突
2. **版本无关性**：脚本不得硬编码版本号，统一从 `SKILL.md` frontmatter 或 `.env` 读取
3. **配置层薄封装**：业务逻辑与配置严格分离，所有可调节参数集中于 `.env` / `SKILL.md`，不得散落在代码中

---

## 4. 调用方式（How to Use）

### 4.1 作为模板派生新项目

```powershell
# Step 1: 克隆或下载本标准模板
git clone https://github.com/Xiangson/agent-skill-dev-std.git my-new-skill
cd my-new-skill

# Step 2: 修改关键参数（.env + SKILL.md frontmatter）
# .env: REPO_SLUG, PROJECT_VERSION, GITHUB_OWNER
# SKILL.md: name, description, version, repo_slug, github_owner

# Step 3: 运行环境自检
.\check_env.ps1

# Step 4: 运行全链路自检（Strict 模式门禁）
.\scripts\self_check.ps1

# Step 5: 构建发布包
.\scripts\build_release.ps1 -RepoSlug my-new-skill -Version 1.0.0
```

### 4.2 作为 VS Code 扩展安装

```powershell
# 方式 A: 从源码调试运行
# 在 Trae / Codex / VS Code 中按 F5，启动扩展开发宿主

# 方式 B: 打包为 .vsix 后安装
npm install
npm run compile
npx vsce package
# 生成: agent-skill-dev-std-0.0.1.vsix
# 在 IDE 中: 扩展 → ... → 从 VSIX 安装
```

### 4.3 在 WorkBuddy 中部署（**自动探测真实运行环境**，取代硬编码路径）

```powershell
# 1. 下载 Release 中的 zip 与 sha256，或从源码仓库直接部署
#    GitHub Release -> Assets

# 2. 校验 SHA256（可选，但推荐）
.\scripts\verify_release.ps1 -ZipPath ".\agent-skill-dev-std-0.0.1.zip" -ExpectedSHA256 "<从 .sha256 文件复制的哈希值>"

# 3a. 推荐：使用 deploy_to_workbuddy.ps1 自动探测本机真实 WorkBuddy 运行环境并部署
#    - 自动探测 8 层常见路径: $env:USERPROFILE\.workbuddy\skills、APPDATA、LOCALAPPDATA、Registry、所有盘符、CLI ...
#    - 若本机未安装 WorkBuddy -> 给出修复步骤并立即退出 (Exit Code 2)，不写入磁盘
#    - 部署前自动备份已有目录 ({slug}.bak_YYYYMMDD_HHmmss)
#    - 部署后 4 个 anchor 验收 (SKILL.md / package.json / README.md / release-file-policy.psd1)
.\scripts\deploy_to_workbuddy.ps1 -RepoSlug agent-skill-dev-std -Version 0.0.1

# 3b. 仅预览，不写入任何文件（Dry-Run）：
.\scripts\deploy_to_workbuddy.ps1 -RepoSlug agent-skill-dev-std -DryRun
#    输出示例: Detected WorkBuddy Skills Root: D:\Users\YS\.workbuddy\skills
#              Would install to:              D:\Users\YS\.workbuddy\skills\agent-skill-dev-std

# 3c. 从 ZIP 文件直接部署：
.\scripts\deploy_to_workbuddy.ps1 -RepoSlug agent-skill-dev-std -SourceZip ".\dist\agent-skill-dev-std-0.0.1.zip"

# 3d. 强制覆盖已有安装（跳过备份）：
.\scripts\deploy_to_workbuddy.ps1 -RepoSlug agent-skill-dev-std -Force -NoBackup
```

> ⚠️ **不再需要** 手动记忆 `D:\WorkBuddy\skills`、`C:\WorkBuddy\skills` 等硬编码路径。
> deploy_to_workbuddy.ps1 会在本机真实安装的 WorkBuddy 数据目录中定位 `skills\` 子目录；
> 如果您的 WorkBuddy 安装在**非常规路径**，只需在运行前设置一次环境变量：
> `$env:WORKBUDDY_SKILL_ROOT = "E:\Your\Weird\Path\WorkBuddy\skills"`
> 然后再运行部署脚本即可。

---

## 5. 自检与故障排查

### 5.1 自检清单（Checklist）

| 序号 | 检查项 | 检查命令 / 方法 | 预期结果 |
|------|--------|-----------------|----------|
| 1 | 环境依赖版本 | `.\check_env.ps1` | 全部 PASS |
| 2 | 关键文件存在 | `.\scripts\self_check.ps1` | 37/37 PASS（Strict） |
| 3 | TypeScript 编译 | `npm run compile` | 无 Error |
| 4 | ZIP 构建成功 | `.\scripts\build_release.ps1` | 生成 zip + sha256 |
| 5 | SHA256 校验通过 | `.\scripts\verify_release.ps1` | OK: SHA256 verified |
| 6 | SKILL_PUBLIC 生成 | `python scripts/generate_skill_public.py` | SKILL_PUBLIC.md 生成 |
| 7 | VS Code 扩展激活 | F5 调试宿主 | HelloWorld 命令可用 |
| 8 | WorkBuddy 环境探测（Dry-Run） | `.\scripts\deploy_to_workbuddy.ps1 -RepoSlug <slug> -DryRun` | 输出 Detected WorkBuddy Skills Root，或 Exit 2 "未安装"提示 |
| 9 | WorkBuddy 部署成功 | `.\scripts\deploy_to_workbuddy.ps1 -RepoSlug <slug> -Version <ver>` | 4 anchors OK + `DEPLOY SUCCESS` 日志 |

### 5.2 常见故障处理

| 故障现象 | 可能原因 | 解决步骤 |
|----------|----------|----------|
| `check_env.ps1` 提示 Python 版本不足 | 系统 Python 低于 3.9 | 安装 Python 3.9+ 并确保 PATH 优先 |
| `npm install` 失败 | 网络/镜像问题 | 设置 npm registry: `npm config set registry https://registry.npmmirror.com` |
| SHA256 校验不通过 | ZIP 文件损坏 / 下载不完整 | 重新从 GitHub Release 下载 |
| WorkBuddy 导入后不可见 | 解压目录层级错误 / 未重启 WorkBuddy | ①使用 `deploy_to_workbuddy.ps1` 自动部署（自动保证层级正确）②重启 WorkBuddy 触发技能扫描 |
| `deploy_to_workbuddy.ps1` 提示 "WorkBuddy is NOT detected" | 本机未安装 WorkBuddy，或安装路径超出 8 层自动探测范围 | ①先安装 WorkBuddy（推荐，首选）；②或运行前设置：`$env:WORKBUDDY_SKILL_ROOT = "<绝对路径到 skills 目录>"`（临时覆盖 30 秒）；③或写入 `$PROFILE` 永久生效 |
| `deploy_to_workbuddy.ps1` 探测出的根目录和我预期不一样 | 机器上存在多个 WorkBuddy 安装副本（例如老版本 + 新版本） | 探测优先级 = 环境变量 > USERPROFILE\.workbuddy > APPDATA > 注册表 > 盘符扫描。用 `$env:WORKBUDDY_SKILL_ROOT` 强制指定您想要的那个即可 |
| 扩展命令面板找不到命令 | activationEvents 未匹配 | 确认 `package.json` 中命令 ID 与 `registerCommand` 调用一致 |

---

## 6. 工作流与里程碑（P0-P4）

| 阶段 | 里程碑 | 完成定义 |
|------|--------|----------|
| **P0** | 环境就绪 | check_env.ps1 全通过，npm install 完成 |
| **P1** | 代码与 Skill 规范 | SKILL.md 编写完成，业务代码实现，extension.ts 注册命令 |
| **P2** | 文档八件套 | README / CHANGELOG + docs/ 6 份文档全部可导航、无虚假陈述 |
| **P3** | 发布链闭环 | self_check.ps1 (37/37 PASS) → build_release → verify_release 全部通过 |
| **P4** | 发布与部署 | Git push main → Tag push → GitHub Release 创建 → Assets 上传 → WorkBuddy 导入验收 |

---

## 7. 固化锁定范围（What is FROZEN）

以下文件与内容纳入**固化锁定**范围，非经 YSir 显式授权不得修改：

| 锁定层级 | 包含文件 | 锁定内容 |
|----------|----------|----------|
| **元信息层** | SKILL.md frontmatter、所有 docs 头部元信息 | 作者、版本、日期、版权字段 |
| **发布链层** | check_env.ps1 / self_check.ps1 / build_release.ps1 / verify_release.ps1 | 脚本头部元信息、校验逻辑、退出码约定 |
| **文档结构层** | README.md 章节顺序、docs/ 八件套的文件名与章节骨架 | 文件名、目录结构、必填章节标题 |
| **扩展入口层** | package.json（activationEvents / contributes / __frozen 字段）、extension.ts（activate/deactivate 签名、FROZEN_META 常量） | 命令 ID、固化元信息、激活事件 |
| **标准配置层** | tsconfig.json、.gitignore、.vscodeignore、.env.example | 排除规则、编译目标、环境变量模板 |

---

## 8. 版权与许可

- **版权持有人**: YSir（固定，不随 GitHub Owner 变化）
- **项目许可**: GNU Affero General Public License v3.0（GNU AGPLv3）
- **署名要求**: 任何派生或分发必须保留原始作者、版本、日期、版权声明
- **商业使用**: 如需商业授权或移除 AGPL Copyleft 约束，请联系版权持有人 YSir

---

## 9. 参考资料

- [wb-skill-release-kit 技能规范](./docs/architecture-and-flow.md)
- [发布部署端到端手册](./docs/publish-deploy-handbook.md)
- [运维 Runbook](./docs/operations-runbook.md)
- [Mermaid 可视化图集](./docs/diagrams.md)
- [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)
- [Semantic Versioning 2.0.0](https://semver.org/lang/zh-CN/)
- [GNU AGPLv3 官方文本](https://www.gnu.org/licenses/agpl-3.0.html)

---

## ℹ️ 关于本文档（公开版 / Public Edition）

- **生成时间**: 2026-08-18 19:56:48
- **源文件版本**: vunknown
- **生成器版本**: v0.0.1
- **生成器作者**: YSir
- **版权声明**: Copyright (c) 2026 YSir. All rights reserved.
- **许可说明**: 本公开版文档在 GNU AGPLv3 许可下分发。如需完整工具列表、内部维护说明或商业授权，请联系版权持有人。
- **差异提示**: 本文件由 `scripts/generate_skill_public.py` 从 `SKILL.md` 自动生成。与内部版相比，已剥离:
  1. YAML frontmatter 中的 `allowed-tools` 完整列表
  2. 固化锁定声明（FROZEN SKILL — DO NOT MODIFY）章节
  3. 其他非公开字段与内部维护者注释
- **权威性说明**: 如与 `SKILL.md`（内部版）存在歧义，以内部版为准。

