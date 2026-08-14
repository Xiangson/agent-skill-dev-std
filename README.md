# Agent Skill Dev Standard

> **作者**: YSir
> **版本**: v0.0.1
> **日期**: 2026-08-14
> **版权**: Copyright (c) 2026 YSir. All rights reserved.
> **许可**: GNU AGPLv3
> **别名**: agent-skill-dev-std

---

## ⚠️ 固化锁定声明

本项目为**标准模板项目**，已按用户指令固化锁定。**非经 YSir 显式授权，严禁对项目结构、文档分层、发布链脚本、VS Code 扩展入口等关键内容进行任何形式的修改、删除或重构**。派生项目必须保留全部版权元信息与本声明。

---

## 项目简介

**Agent Skill Dev Standard** 是面向 **Trae / Codex / WorkBuddy** 等 VS Code 兼容 IDE 的 **Agent 与 Skill 开发标准模板**。

它提供：
- ✅ **发布链全流程**：Strict 模式 39/39 项门禁（新增 FILE-16 deploy_to_workbuddy.ps1 存在性 + SCRIPT-05 头部元信息）（自检→打包→校验→发布→部署）
- ✅ **技术文档分层**：薄 README + docs/ 八件套，覆盖使用、架构、运维、发布、部署、可视化
- ✅ **离线部署安装包**：ZIP + SHA256，支持内网离线导入
- ✅ **安装运维文档**：端到端部署手册 + Runbook 故障处理
- ✅ **固化护城河**：Symbol 纯洁性、版本无关性、配置层薄封装
- ✅ **VS Code 扩展兼容**：可直接打包为 `.vsix`，安装到 Trae / Codex / WorkBuddy

## 快速开始（3 步上手）

### Step 1: 环境自检

```powershell
.\check_env.ps1
```

预期: 所有检查项显示 `PASS`

### Step 2: 全链路自检（Strict 门禁）

```powershell
.\scripts\self_check.ps1
```

预期: 输出 `OK: SELF_CHECK (39/39 PASS)`

### Step 3: 构建离线部署包

```powershell
.\scripts\build_release.ps1 -RepoSlug agent-skill-dev-std -Version 0.0.1
```

预期: `dist/` 目录生成 `agent-skill-dev-std-0.0.1.zip` 与 `.sha256`

### Step 4: 一键部署到本机 WorkBuddy

**首选方式（自动探测）：**
```powershell
.\scripts\deploy_to_workbuddy.ps1 -RepoSlug agent-skill-dev-std -Version 0.0.1
```
**标注：** 首选方式：自动探测本机真实 WorkBuddy 运行环境；未安装 WorkBuddy 时 Exit Code 2 给出修复步骤并退出，不写任何文件。

**Dry-Run 仅探测（不写文件）：**
```powershell
.\scripts\deploy_to_workbuddy.ps1 -RepoSlug agent-skill-dev-std -DryRun
```
**标注：** 不写文件，仅探测真实 WorkBuddy 根目录，用于排查"到底装在哪"。

**备用方式（不推荐，当 8 层探测失败且您已知绝对 skills 目录时使用）：**
旧方式，不推荐：手动解压到 `D:\WorkBuddy\skills`（单一硬编码绝对路径在其他机器上 100% 失败）。

### Step 5: VS Code 扩展命令一览

安装 `.vsix` 后，Ctrl+Shift+P 输入「Agent Skill Std」可见 5 条命令：

| 命令 ID | 标题 | 说明 |
|---------|------|------|
| `agent-skill-dev-std.helloWorld` | Agent Skill Std: Hello World | 弹窗显示版本号 + 版权 |
| `agent-skill-dev-std.createSkill` | Agent Skill Std: 从模板创建新 Skill | 脚手架占位（v0.1.0 实现） |
| `agent-skill-dev-std.runSelfCheck` | Agent Skill Std: 运行发布链自检 | 终端执行 self_check.ps1 |
| `agent-skill-dev-std.buildRelease` | Agent Skill Std: 构建发布包 (ZIP + SHA256) | 终端执行 build_release.ps1 |
| `agent-skill-dev-std.deployToWorkBuddy` | 一键部署到本机 WorkBuddy（自动探测） | 命令面板执行后先选「Real Deploy 真实写入 / Dry-Run 仅探测」；接着在终端中执行 deploy_to_workbuddy.ps1 |

**package.json 快捷命令：**
- `npm run deploy:workbuddy` → 一键部署（自动探测）
- `npm run deploy:workbuddy:dryrun` → Dry-Run 仅探测

## 文档导航（Docs Navigation）

> 本 README 为**薄入口**，细节请进入对应文档。

| 文档 | 路径 | 内容概要 |
|------|------|----------|
| **Skill 规范** | [SKILL.md](./SKILL.md) | 技能完整定义、输入输出、调用方式、固化边界 |
| **Skill 公开版** | [SKILL_PUBLIC.md](./SKILL_PUBLIC.md) | 对外交付版（剥离敏感与内部字段） |
| **变更记录** | [CHANGELOG.md](./CHANGELOG.md) | 版本迭代历史（最新版本在最上方） |
| **使用说明** | [docs/usage.md](./docs/usage.md) | CLI 命令、FAQ、常见场景示例 |
| **架构与流程** | [docs/architecture-and-flow.md](./docs/architecture-and-flow.md) | 仓库结构、职责分层、调用链、与 docs/diagrams.md 协同 |
| **运维 Runbook** | [docs/operations-runbook.md](./docs/operations-runbook.md) | 日常维护、发布前复核、故障处理、三类回滚路径、运维边界 |
| **发布基线** | [docs/release.md](./docs/release.md) | 发布基线、Tag 规则、白名单/黑名单、构建命令、已知缺口 |
| **发布部署手册** | [docs/publish-deploy-handbook.md](./docs/publish-deploy-handbook.md) | 端到端：本地构建→GitHub→下载→WorkBuddy 导入→回滚，区分已具备/暂未具备能力 |
| **可视化图集** | [docs/diagrams.md](./docs/diagrams.md) | Mermaid 图：架构、主流程、业务泳道、时序、阶段、业务模板（档位: Standard） |

## 安装方式一览

| 平台 | 安装方式 | 参考文档 |
|------|----------|----------|
| **Trae IDE** | `.vsix` 安装 / 源码 F5 调试 | [docs/publish-deploy-handbook.md → 章节 2](./docs/publish-deploy-handbook.md) |
| **Codex IDE** | `.vsix` 安装 / 源码 F5 调试 | 同上 |
| **WorkBuddy** | deploy_to_workbuddy.ps1 自动探测（首选）/ ZIP 导入 / Git clone | [docs/publish-deploy-handbook.md → 章节 4](./docs/publish-deploy-handbook.md) |
| **标准 VS Code** | Marketplace / `.vsix` | [docs/usage.md](./docs/usage.md) |

## 发布产物下载

从 [GitHub Releases](https://github.com/Xiangson/agent-skill-dev-std/releases) 获取：

| 资产 | 说明 | 校验方式 |
|------|------|----------|
| `agent-skill-dev-std-0.0.1.zip` | 离线部署安装包 | `scripts/verify_release.ps1` |
| `agent-skill-dev-std-0.0.1.zip.sha256` | SHA256 哈希文件 | 与 zip 同目录 |

## 安全边界与约束

1. **写入范围**：仅允许写入 `{仓库根}`、`{WORKBUDDY_SKILL_ROOT}\{REPO_SLUG}\`，严禁越界
2. **路径规范**：所有路径使用正斜杠 `/`，不允许内嵌反斜杠
3. **配置原则**：业务参数集中于 `.env` / `SKILL.md`，不得散落在代码中
4. **命名空间**：所有命令、导出标识符必须带 `{REPO_SLUG}` 前缀（Symbol 纯洁性）
5. **固化范围**：元信息层、发布链脚本、文档结构层、扩展入口层、标准配置层均已锁定

## 版权与许可

- **版权持有人**: YSir
- **项目许可**: GNU Affero General Public License v3.0
  - 完整协议文本见 [LICENSE.md](./LICENSE.md)
  - 中文译版见 [LICENSE.zh-CN.md](./LICENSE.zh-CN.md)
- **署名与版权归属说明**: [COPYRIGHT-AND-ATTRIBUTION.md](./COPYRIGHT-AND-ATTRIBUTION.md)
- **内部使用注意事项**: [INTERNAL-USE-NOTICE.zh-CN.md](./INTERNAL-USE-NOTICE.zh-CN.md)

---

**如需修改本标准模板，请向 YSir 提交显式授权申请。**
