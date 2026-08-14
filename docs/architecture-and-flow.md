# 架构与流程 / Architecture and Flow

> **作者**: YSir
> **版本**: v0.0.1
> **日期**: 2026-08-14
> **版权**: Copyright (c) 2026 YSir. All rights reserved.
> **许可**: GNU AGPLv3
> **协同文档**: [diagrams.md](./diagrams.md)（可视化图集） / [usage.md](./usage.md)（命令速查）

---

## 1. 文档目标

本文件面向**架构师**与**维护者**，说明：
- 仓库结构与职责分层
- 核心调用链与数据流
- 固化锁定与可扩展的边界
- 与 [diagrams.md](./diagrams.md) 的图-文协同关系

---

## 2. 仓库结构（固化标准）

```
agent-skill-dev-std/                     ← 项目根
│
├─ 📄 SKILL.md                           ← [固化] Skill 完整规范（内部权威版）
├─ 📄 SKILL_PUBLIC.md                    ← [生成] 对外交付版（由 generate_skill_public.py 生成）
├─ 📄 README.md                          ← [固化] 薄入口 + 文档导航
├─ 📄 CHANGELOG.md                       ← [固化结构] 版本变更记录
│
├─ 📦 package.json                       ← [固化] VS Code 扩展清单
├─ ⚙️  tsconfig.json                     ← [固化] TypeScript 编译配置
├─ 📁 src/                               ← VS Code 扩展源代码
│   └─ extension.ts                      ← [固化入口] activate/deactivate + 命令注册
├─ 📁 out/                               ← [编译产物] TS → JS，不入库
│
├─ 📁 scripts/                           ← [固化结构] 发布链脚本
│   ├─ self_check.ps1                    ← Strict 门禁：37 项回归
│   ├─ build_release.ps1                 ← ZIP + SHA256 构建
│   ├─ verify_release.ps1                ← SHA256 校验
│   ├─ generate_skill_public.py          ← SKILL_PUBLIC.md 生成器
│   ├─ release-file-policy.psd1          ← 发布白名单单一事实源
│   └─ (run_*.ps1 快捷脚本可按需追加)
│
├─ 📁 docs/                              ← [固化结构] 文档八件套
│   ├─ usage.md                          ← 使用说明 + FAQ（本协同链的入口）
│   ├─ architecture-and-flow.md          ← 本文件：结构、分层、调用链
│   ├─ operations-runbook.md             ← 维护/发布/故障/回滚 Runbook
│   ├─ release.md                        ← 发布基线、白名单、校验矩阵
│   ├─ publish-deploy-handbook.md        ← 端到端发布部署手册
│   └─ diagrams.md                       ← Mermaid 图集（档位: Standard）
│
├─ 📁 dist/                              ← [发布产物] ZIP + SHA256
│   ├─ _stage_{timestamp}/               ← [临时] 构建中间目录，构建后删除
│   ├─ {slug}-{ver}.zip                  ← 离线部署安装包
│   └─ {slug}-{ver}.zip.sha256           ← SHA256 校验文件
│
├─ 📄 check_env.ps1                      ← [固化] 环境自检
├─ 📄 .env.example                       ← [固化结构] 环境变量模板
├─ 📄 .gitignore                         ← [固化结构] 忽略规则
├─ 📄 .vscodeignore                      ← [固化结构] .vsix 打包排除
│
├─ 📄 LICENSE.md                         ← [固化] GNU AGPLv3 英文原文
├─ 📄 LICENSE.zh-CN.md                   ← [固化] AGPLv3 中文译版
├─ 📄 COPYRIGHT-AND-ATTRIBUTION.md       ← [固化] 版权与署名归属说明
└─ 📄 INTERNAL-USE-NOTICE.zh-CN.md       ← [固化] 内部使用注意事项
```

### 2.1 职责分层（固化 vs 可扩展）

| 层级 | 目录/文件 | 固化强度 | 允许修改的范围 |
|------|-----------|----------|----------------|
| **L0 元信息层** | SKILL.md frontmatter / 所有 docs 头部元信息 / package.json 的 `__frozen` | ⭐⭐⭐⭐⭐ 强锁定 | 仅版本号、日期可在发布新版本时变更 |
| **L1 发布链层** | check_env.ps1 / scripts/*.ps1 / release-file-policy.psd1 | ⭐⭐⭐⭐ 强锁定 | 仅可追加非破坏性功能，不得修改退出码约定与校验逻辑 |
| **L2 文档结构层** | README.md / CHANGELOG.md / docs/*.md 的章节骨架 | ⭐⭐⭐⭐ 强锁定 | 章节标题不得改；内容可根据项目实际更新 |
| **L3 扩展入口层** | src/extension.ts（activate/deactivate/FROZEN_META） | ⭐⭐⭐⭐ 强锁定 | 不得修改函数签名；可在保留 FROZEN_META 的前提下追加命令 |
| **L4 业务逻辑层** | src/ 内除 extension.ts 外的其他模块 / 新增的业务脚本 | ⭐⭐ 弱锁定 | 可自由编写，需遵守命名空间纯洁性 |
| **L5 数据层** | dist/ / output/ / data/ / cache/ | ⭐ 无锁定 | 构建产物，.gitignore 排除 |

---

## 3. 核心调用链

### 3.1 发布链调用顺序（P0 → P4）

```
P0 环境就绪
  └─ check_env.ps1 (12 项)
        ├─ Python 版本检测
        ├─ Node 版本检测
        ├─ 关键文件存在性（30+ 文件）
        ├─ .env 加载
        └─ 写入范围校验

P1 代码就绪
  └─ npm run compile
        └─ tsc -p ./ (TS → out/)

P2 文档就绪
  ├─ docs/ 八件套人工复核
  └─ generate_skill_public.py
        ├─ 读取 SKILL.md
        ├─ 剥离 allowed-tools / 固化声明
        └─ 写入 SKILL_PUBLIC.md

P3 发布链闭环
  └─ self_check.ps1 (37 项)
        ├─ 重跑 check_env
        ├─ 关键文件存在性增强校验
        ├─ 元信息一致性（SKILL ↔ package.json ↔ CHANGELOG）
        ├─ 文档导航链接可达性
        ├─ 入口脚本头部元信息校验
        ├─ Python 生成器头部元信息校验
        ├─ build_release 试构建（干跑）
        └─ verify_release 校验哈希
     ↓ 37/37 PASS
  └─ build_release.ps1
        ├─ 读取 release-file-policy.psd1
        ├─ 创建 dist/_stage_{ts}
        ├─ 白名单拷贝
        ├─ Compress-Archive → zip
        ├─ Get-FileHash → sha256
        └─ 清理 staging（可选保留）

P4 发布与部署
  ├─ git push origin main
  ├─ git tag + push skill/{slug}/v{ver}
  ├─ GitHub Release 创建 + Assets 上传
  └─ verify_release.ps1 → WorkBuddy ZIP 导入
```

### 3.2 VS Code 扩展激活调用链

```
用户启动 IDE (Trae / Codex / VS Code)
  │
  ├─ 加载 package.json
  │     ├─ 读取 activationEvents (onCommand:*)
  │     └─ 注册 contributes.commands (4 个)
  │
  └─ 用户首次触发任一命令 → 懒激活 (activate)
        │
        ├─ 固化日志输出（3 行，禁止删除）
        ├─ registerCommand × 4
        │     ├─ helloWorld            → showInformationMessage
        │     ├─ createSkill           → showInputBox + showOpenDialog
        │     ├─ runSelfCheck          → createTerminal → check_env.ps1
        │     └─ buildRelease          → createTerminal → build_release.ps1
        └─ subscriptions.push(...)
```

---

## 4. 数据流与单一事实源

为避免版本漂移，以下关键信息采用**单一事实源（Single Source of Truth）**策略：

| 信息 | 单一事实源 | 其他使用方 | 同步方式 |
|------|-----------|-----------|----------|
| 版本号 | `SKILL.md` frontmatter `version:` | `package.json` / `CHANGELOG.md` / `.env` / `extension.ts: FROZEN_META.version` | 发布新版本时人工同步 + self_check 校验一致性 |
| REPO_SLUG | `SKILL.md` frontmatter `repo_slug:` | `.env` / `package.json:name` / 所有脚本入参默认值 | self_check 校验一致性 |
| 版权持有人 | 所有文档头部元信息硬编码为 `YSir` | — | 禁止漂移（固化） |
| 发布文件白名单 | `scripts/release-file-policy.psd1` | `build_release.ps1` / `self_check.ps1` / `verify_release.ps1` | 直接 Import-PowerShellDataFile 读取 |
| Tag 命名规则 | `docs/release.md` 定义公式 | `.env` / `self_check.ps1` / 人工打 tag 时 | 公式：`skill/{REPO_SLUG}/v{VERSION}` |
| DiagramProfile | `SKILL.md` frontmatter `diagram_profile:` | `docs/diagrams.md` / `self_check.ps1` | 自校验：Standard 档位至少 7 张图 |

---

## 5. 固化护城河三原则的代码映射

### 5.1 Symbol 纯洁性（防止命名冲突）

```typescript
// src/extension.ts - 正确示范
const FROZEN_META = Object.freeze({
  extensionId: 'agent-skill-dev-std'  // 全局前缀
});
vscode.commands.registerCommand(
  `${FROZEN_META.extensionId}.helloWorld`,  // 永远带前缀
  handler
);
```

禁止出现以下写法：
```typescript
// ❌ 错误：裸露命令 ID，与其他 Skill 冲突
vscode.commands.registerCommand('helloWorld', handler);
```

### 5.2 版本无关性（防止硬编码漂移）

```powershell
# build_release.ps1 - 正确示范
param(
  [string]$RepoSlug = $env:REPO_SLUG,
  [string]$Version  = $env:PROJECT_VERSION
)
# 版本从入参/环境变量读取，不硬编码
$zipPath = Join-Path $distDir "$RepoSlug-$Version.zip"
```

禁止出现：
```powershell
# ❌ 错误：硬编码版本号
$zipPath = Join-Path $distDir "agent-skill-dev-std-0.0.1.zip"
```

### 5.3 配置层薄封装（防止配置散落）

所有可调参数必须集中在以下位置之一：
1. `.env`（环境相关：密钥、路径、GitHub 凭据）
2. `SKILL.md` frontmatter（Skill 身份：版本、名称、作者、所有者）
3. `scripts/release-file-policy.psd1`（发布白名单）

禁止在业务代码中出现裸字符串配置：
```typescript
// ❌ 错误：配置散落在代码中
const githubUrl = "https://github.com/Xiangson/agent-skill-dev-std";
// ✅ 正确：从固化元信息常量或 env 读取
const githubUrl = `https://github.com/${FROZEN_META.githubOwner}/${FROZEN_META.repoSlug}`;
```

---

## 6. 与 diagrams.md 的图-文协同

本文件提供**文字解释**，[diagrams.md](./diagrams.md) 提供**可视化表达**。两者一一对应：

| 本章 | 对应 diagrams.md 的图 | 关系 |
|------|----------------------|------|
| 章节 2（仓库结构） | 图 1: 交付物结构图 | 图是结构的可视化；本文件是图的详细标注 |
| 章节 3.1（发布链） | 图 2: 交付链路图 / 图 5: 阶段甘特图 | 图是时序；本文件是每个步骤的输入输出详解 |
| 章节 3.2（扩展激活） | 图 4: VS Code 扩展激活动时序图 | 图是调用序列；本文件是函数签名说明 |
| — | 图 3: 四泳道业务泳道图 | 维护者/执行环境/GitHub/WorkBuddy 四泳道覆盖章节 3.1 的动作链 |
| — | 图 6-7: 业务模板图 | 图是章节 4 数据流与章节 5 三原则的结构化表达 |

---

## 7. 维护链路（找谁改什么）

| 问题分类 | 维护者动作 | 涉及文件 | 需通过的门禁 |
|----------|-----------|----------|-------------|
| 版本号变更 | 更新 SKILL.md / package.json / CHANGELOG / .env | 4 处同步 | self_check 的元信息一致性校验 |
| 新业务命令 | 在 extension.ts 追加 registerCommand，并同步 package.json | 2 处同步 | npm run compile 无 Error |
| 发布白名单变更 | 修改 release-file-policy.psd1 的 Include 列表 | 1 处 | build_release 产物大小符合预期 |
| 文档内容更新 | 修改 docs/*.md 对应章节 | 按需 | self_check 的文档导航可达性 |
| 固化锁定解除 | 向 YSir 申请显式授权 | — | 未授权前严禁任何变更 |
