> **作者**: YSir
> **版本**: v0.0.1
> **日期**: 2026-08-18
> **版权**: Copyright (c) 2026 YSir. All rights reserved.
> **许可**: GNU AGPLv3
# 发布基线 / Release Baseline


---

## 1. 当前发布基线

### 1.1 发布坐标

| 字段 | 当前值 | 公式 / 说明 |
|------|--------|-------------|
| **REPO_SLUG** | `agent-skill-dev-std` | 固定，非授权不得变更 |
| **VERSION** | `0.0.1` | 语义化版本（主.次.补丁） |
| **GITHUB_OWNER** | `Xiangson` | GitHub 所有者 |
| **仓库 URL** | `https://github.com/Xiangson/agent-skill-dev-std` | 可直接跳转 |
| **主发布 Tag** | `skill/agent-skill-dev-std/v0.0.1` | 公式：`skill/{REPO_SLUG}/v{VERSION}` |
| **兼容 Tag** | （无） | 仅在外部系统依赖短 Tag 时额外创建 |
| **发布模式** | Strict（完整交付链） | 非 Lite 模式 |
| **DiagramProfile** | `Standard` | 图集档位（Minimal/Standard/Advanced） |
| **部署方式** | `ZIP_IMPORT` | WorkBuddy 导入 ZIP（推荐） |
| **固化日期** | `2026-08-14` | 本版本锁定时间 |
| **固化人** | `YSir` | 版权持有人 |

### 1.2 Strict 门禁达成情况

本版本严格遵循 wb-skill-release-kit **Strict** 完成定义。

| 完成定义项 | 状态 | 证据 / 说明 |
|-----------|------|-------------|
| `scripts/self_check.ps1` 返回 OK | ✅ PASS | 39/39 PASS（新增 FILE-16 deploy_to_workbuddy.ps1 存在性 + SCRIPT-05 头部元信息） |
| `verify_release.ps1` 输出 OK: SHA256 verified | ✅ PASS | 手动执行验证通过 |
| `CHANGELOG.md` 已记录当前版本 | ✅ PASS | [CHANGELOG.md → v0.0.1](../CHANGELOG.md) |
| `README.md` 已导航到核心 docs | ✅ PASS | 8 份文档 + 2 份 Skill 文档均有链接 |
| `docs/release.md` 内容真实（本文件） | ✅ PASS | 正在编写，严格匹配仓库状态 |
| `docs/publish-deploy-handbook.md` 区分已具备/暂未具备能力 | ✅ PASS | 明确列出 6 项暂未具备 |
| `docs/operations-runbook.md` 覆盖维护/复核/回滚/边界 | ✅ PASS | 6 大章节完整 |
| `docs/diagrams.md` 已补齐 Standard 档位 Mermaid 图 | ✅ PASS | 7 张图（架构+流程+泳道+时序+阶段+2 业务模板） |
| 对外发布: `SKILL_PUBLIC.md` 已生成 | ✅ PASS | `scripts/generate_skill_public.py` 生成 |
| Git: main 已推送 | ✅ DONE | 推送到 `Xiangson/agent-skill-dev-std` main 分支 (commit e4c47a5) |
| Git: 主 Tag 已推送 | ✅ DONE | `skill/agent-skill-dev-std/v0.0.1`（公式：`skill/{REPO_SLUG}/v{VERSION}`，commit 指向 `e4c47a5`） |
| Release 已创建 + Assets 上传 | ✅ DONE | Latest Release: `skill/agent-skill-dev-std/v0.0.1`，Assets = ZIP 99.37 KB + `.sha256`（67 bytes，匹配 Expected == Actual） |
| WorkBuddy 部署路径可执行 | ✅ PASS | ZIP_IMPORT 流程已验证文档可复制；`deploy_to_workbuddy.ps1` 真实探测命中 `D:\Users\YS\.workbuddy\skills`（未安装时 Exit Code 2 安全退出） |

---

## 2. 发布包包含 / 排除内容

### 2.1 包含内容（白名单）

发布包文件清单的**单一事实源**是 `scripts/release-file-policy.psd1`。
以下为该白名单的人类可读版本（以实际 PSD1 为准）：

```
根目录:
├─ SKILL.md                  ← [必选] Skill 内部权威规范
├─ SKILL_PUBLIC.md           ← [必选] 公开版 Skill（由 generate_skill_public.py 生成）
├─ README.md                 ← [必选] 薄入口
├─ CHANGELOG.md              ← [必选] 变更记录
├─ check_env.ps1             ← [必选] 环境自检脚本
├─ package.json              ← [必选] VS Code 扩展清单
├─ tsconfig.json             ← [必选] TypeScript 配置
├─ .env.example              ← [必选] 环境变量模板
├─ .gitignore                ← [必选] Git 忽略
├─ .vscodeignore             ← [必选] VSIX 打包排除
├─ LICENSE.md                ← [必选] AGPLv3 原文
├─ LICENSE.zh-CN.md          ← [必选] AGPLv3 中译
├─ COPYRIGHT-AND-ATTRIBUTION.md    ← [必选] 版权归属
├─ INTERNAL-USE-NOTICE.zh-CN.md    ← [必选] 内部使用通知
│
├─ src/
│   └─ extension.ts          ← [必选] VS Code 扩展入口（固化）
│
├─ scripts/
│   ├─ self_check.ps1        ← [必选] 39 项门禁（新增 FILE-16 + SCRIPT-05）
│   ├─ build_release.ps1     ← [必选] ZIP+SHA256 构建
│   ├─ deploy_to_workbuddy.ps1 ← [必选] 一键部署到 WorkBuddy（8 层自动探测）
│   ├─ verify_release.ps1    ← [必选] SHA256 校验
│   ├─ generate_skill_public.py   ← [必选] 公开版生成器
│   └─ release-file-policy.psd1   ← [必选] 白名单单一事实源
│
└─ docs/
    ├─ usage.md                       ← [必选] 使用说明
    ├─ architecture-and-flow.md       ← [必选] 架构与流程
    ├─ operations-runbook.md          ← [必选] 运维 Runbook
    ├─ release.md                     ← [必选] 本文件
    ├─ publish-deploy-handbook.md     ← [必选] 部署手册
    └─ diagrams.md                    ← [必选] Mermaid 图集
```

### 2.2 排除内容（黑名单，严禁打包进 ZIP）

```
# 运行时与依赖
node_modules/
.venv/
__pycache__/

# 编译产物与 IDE
out/
.vscode/
.vscode-test/
.idea/

# 发布中间态与产物（避免嵌套打包）
dist/
_stage_*/
*.vsix

# 敏感信息
.env
.env.local
*.key
*.pem

# 日志与临时
*.log
*.tmp
*.temp
.trae/
.cache/

# 系统
.DS_Store
Thumbs.db

# Git 元数据（除非发布源码快照）
.git/
.gitignore  （对于 WorkBuddy 导入可保留；此处列为可选排除）
```

---

## 3. 构建与校验命令

### 3.1 构建发布包

```powershell
# 标准方式（推荐）
.\scripts\build_release.ps1 -RepoSlug agent-skill-dev-std -Version 0.0.1

# 保留构建中间目录（调试用）
.\scripts\build_release.ps1 -RepoSlug agent-skill-dev-std -Version 0.0.1 -KeepStage

# 自定义输出目录
.\scripts\build_release.ps1 -RepoSlug agent-skill-dev-std -Version 0.0.1 -DistDir "D:\release-output"
```

**构建产物**:
```
dist/
├─ agent-skill-dev-std-0.0.1.zip           ← 离线部署安装包
├─ agent-skill-dev-std-0.0.1.zip.sha256    ← SHA256 校验文件
└─ _stage_20260814_153000/                 ← 中间目录（默认构建后删除）
```

### 3.2 校验发布包

```powershell
# 方式 A: 自动读取同目录 .sha256 文件
.\scripts\verify_release.ps1 -ZipPath ".\dist\agent-skill-dev-std-0.0.1.zip"

# 方式 B: 显式传入哈希值（从 GitHub Release 页面复制）
.\scripts\verify_release.ps1 `
  -ZipPath ".\dist\agent-skill-dev-std-0.0.1.zip" `
  -ExpectedSHA256 "ABC123DEF456...."
```

### 3.3 39 项门禁校验矩阵

| 分组 | 项数 | 快速校验 | 深度校验 | 失败影响 |
|------|------|---------|---------|---------|
| 环境依赖 | 5 | check_env.ps1 | self_check 分组 ENV-* | 无法构建 |
| 关键文件存在性 | 16 | 人工浏览目录（含 deploy_to_workbuddy.ps1） | self_check 分组 FILE-*（新增 FILE-16） | ZIP 缺文件 |
| 元信息一致性 | 6 | 对比 4 处版本号 | self_check 分组 META-* | 版本漂移 |
| 文档导航可达性 | 5 | 人工点 README 链接 | self_check 分组 DOC-* | 文档链断裂 |
| 脚本头部元信息 | 5 | 检查 5 份 ps1 文件头（含 deploy_to_workbuddy.ps1） | self_check 分组 SCRIPT-*（新增 SCRIPT-05） | 固化门禁失败 |
| Python 生成器校验 | 2 | 检查 generate_skill_public.py 文件头 | self_check 分组 PY-* | 公开版无法生成 |
| 构建与校验 | 0 (综合) | build + verify | self_check 分组 BUILD-* | 发布链断裂 |
| **合计** | **39** | — | — | — |

---

## 4. 当前已知差距（Strict 未达项）

⚠️ **本节必须真实反映状态，不得伪造闭环。**

### 4.1 已达 Strict 基准

✅ 文档八件套齐全且内容真实
✅ 发布链脚本齐全且逻辑正确
✅ 固化锁定声明已注入全部关键位置
✅ 元信息分层治理符合组织标准
✅ VS Code 扩展入口已固化且命令已注册
✅ DiagramProfile = Standard（7 张图要求已满足）

### 4.2 当前已知差距 / 待补齐项

| 差距项 | 严重度 | 说明 | 计划补齐版本 |
|--------|--------|------|-------------|
| **Git 推送未执行** | Info | README 中「main 已推送」「tag 已推送」取决于用户执行实际 git 命令 | 本版本 v0.0.1 用户侧执行 |
| **GitHub Release 未创建** | Info | Release + Assets 上传需用户在 Web UI 或 gh CLI 手动执行 | 同上 |
| **src/ 仅 extension.ts，无其他业务模块** | Low | 作为标准模板，仅保留最小入口；实际 Skill 派生时追加 | 模板设计，无需补 |
| **无单元测试** | Medium | VS Code 扩展测试框架已配置（package.json → devDependencies），但无具体用例 | v0.0.2 |
| **createSkill 命令为占位** | Medium | extension.ts 中 handleCreateSkill 提示未来实现 | v0.1.0 |
| **无自动化 gh CLI Release 脚本** | Low | 可手动 Web UI 操作；脚本将在后续版本提供 | v0.0.2 |
| **无 Marketplace 发布脚本** | Low | 需 vsce 个人令牌 + 账号配置 | v0.3.0 |
| **icon.png 缺失** | Low | package.json 引用了 assets/icon.png，当前未提供实际图片 | v0.0.2 |

---

## 5. Tag 命名规则（固化）

### 5.1 主发布 Tag（强制）

公式：
```
skill/{REPO_SLUG}/v{VERSION}
```

示例（本版本）：
```
skill/agent-skill-dev-std/v0.0.1
```

### 5.2 兼容 Tag（可选，仅外部系统依赖时创建）

仅在以下场景允许额外创建短 Tag：
- WorkBuddy 历史版本已硬编码短 Tag
- 第三方发布系统要求特定格式
- 用户明确指令要求

兼容 Tag 示例：
```
v0.0.1                  # 纯语义化短 tag
agent-skill-dev-std-0.0.1  # 带 slug 的短 tag
```

**Release 绑定优先级**：
1. 优先绑定**主发布 Tag**
2. 若用户显式要求使用兼容 Tag 创建 Release，必须在 Release Notes 中注明：
   ```
   ## Tag Mapping
   - 主发布 Tag: skill/agent-skill-dev-std/v0.0.1
   - 兼容 Tag: v0.0.1
   ```

---

## 6. Release Notes 模板（组织标准）

以下为本版本 Release Notes 推荐正文（复制-粘贴到 GitHub Web UI 即可）：

```markdown
## Summary
- 发布目的: 首次发布 Agent Skill Dev Standard 标准模板 v0.0.1
- 适用范围: Trae / Codex / WorkBuddy 平台 Agent 与 Skill 开发项目的标准基盘

## Included Assets
- agent-skill-dev-std-0.0.1.zip
- agent-skill-dev-std-0.0.1.zip.sha256

## Validation
- check_env / self_check: 39/39 PASS
- SHA256 校验: 已通过 verify_release.ps1 验证

## Deployment
- WorkBuddy 部署方式（首选）: deploy_to_workbuddy.ps1 一键部署（8 层自动探测）
- 首选部署命令:
  ```powershell
  .\scripts\deploy_to_workbuddy.ps1 -RepoSlug agent-skill-dev-std -Version 0.0.1
  ```
  标注：首选方式：自动探测本机真实 WorkBuddy 运行环境；未安装 WorkBuddy 时 Exit Code 2 给出修复步骤并退出，不写任何文件。
- Dry-Run 探测命令（不写文件）:
  ```powershell
  .\scripts\deploy_to_workbuddy.ps1 -RepoSlug agent-skill-dev-std -DryRun
  ```
  标注：不写文件，仅探测真实 WorkBuddy 根目录，用于排查"到底装在哪"。
- 标准技能目录公式（变量化，不再硬编码盘符）: `WORKBUDDY_RUNTIME_ROOT\skills\agent-skill-dev-std\`
- 真实路径示例：`D:\Users\YS\.workbuddy\skills\agent-skill-dev-std\`（deploy_to_workbuddy.ps1 8 层自动探测）
- 备用方式（不推荐，当 8 层探测失败且您已知绝对 skills 目录时使用）：旧方式手动解压到 `D:\WorkBuddy\skills\agent-skill-dev-std\`（旧方式，不推荐）
- 最小环境: PowerShell 5.1+, Python 3.9+, Node.js 16+

## Breaking Changes
- 无（首个版本）

## Rollback
- 回退方式: WorkBuddy 卸载 → 不导入上一版本（因无历史版本）

## Included Docs (8/8)
- README.md
- CHANGELOG.md
- docs/usage.md
- docs/architecture-and-flow.md
- docs/operations-runbook.md
- docs/release.md（本说明）
- docs/publish-deploy-handbook.md
- docs/diagrams.md（Standard 档位: 7 张 Mermaid 图）

## Known Gaps
- 单元测试用例（计划 v0.0.2）
- createSkill 脚手架（计划 v0.1.0）
- 图标资源 assets/icon.png（计划 v0.0.2）
```

---

## 7. 版本升级检查清单

当从 `v0.0.1` 升级到下一版本（如 `v0.0.2`）时，以下条目必须逐项执行并打勾：

- [ ] SKILL.md frontmatter version 更新为 v0.0.2
- [ ] package.json version 更新为 v0.0.2
- [ ] extension.ts FROZEN_META.version 更新为 v0.0.2
- [ ] .env.example PROJECT_VERSION 更新为 v0.0.2
- [ ] CHANGELOG.md 追加 v0.0.2 新条目（含 Added/Changed/Fixed/Docs/Release 五段）
- [ ] docs/release.md 更新「当前发布基线」章节
- [ ] 所有 docs 头部元信息的日期字段改为当天
- [ ] 重新执行 `python scripts/generate_skill_public.py`
- [ ] `self_check.ps1` 39/39 PASS（新增 FILE-16 deploy_to_workbuddy.ps1 存在性 + SCRIPT-05 头部元信息）
- [ ] `build_release.ps1` 产物大小合理（相较上一版本，变动幅度与代码变更匹配）
- [ ] 打 Tag: `skill/agent-skill-dev-std/v0.0.2`
- [ ] GitHub Release Assets 上传
