# 端到端发布部署手册 / Publish and Deploy Handbook

> **作者**: YSir
> **版本**: v0.0.1
> **日期**: 2026-08-14
> **版权**: Copyright (c) 2026 YSir. All rights reserved.
> **许可**: GNU AGPLv3
> **协同文档**: [release.md](./release.md) / [operations-runbook.md](./operations-runbook.md)

---

## 0. 特别声明：已具备能力 vs 暂未具备能力

### ✅ 已具备的能力（v0.0.1）

1. **本地构建**: ZIP + SHA256 双产物构建能力
2. **Strict 门禁**: `self_check.ps1` 39 项校验能力（新增 FILE-16 deploy_to_workbuddy.ps1 存在性 + SCRIPT-05 头部元信息）
3. **WorkBuddy 一键部署**: `deploy_to_workbuddy.ps1` 8 层自动探测 + DryRun 仅探测 + npm 快捷命令
4. **公开版 SKILL 生成**: `generate_skill_public.py` 脱敏生成能力
5. **WorkBuddy 导入**: ZIP_IMPORT 方式的完整文档与校验链路
6. **文档八件套**: README / CHANGELOG + 6 份 docs 完整交付
7. **VS Code 扩展编译**: TypeScript → out/ 编译（package.json:main 指向正确）
8. **固化锁定注入**: 5 个固化层级元信息全部注入

### ❌ 暂未具备的能力（v0.0.1，禁止伪造）

1. **一键自动化 GitHub Release**: 本版本未提供 `scripts/publish_to_github.ps1`，需 Web UI 手动创建（计划 v0.0.2 提供）
2. **一键 .vsix 发布到 VS Code Marketplace**: 未提供 `scripts/publish_vsce.ps1`，需手动 `vsce publish`
3. **Git 自动打 Tag 与推送**: 未提供脚本，需手动 `git tag` / `git push`
4. **createSkill 脚手架功能**: extension.ts 中为占位提示，未实现实际目录生成
5. **单元测试用例**: 框架已配置，无实际测试用例
6. **多 OS 构建验证**: 本版本仅在 Windows PowerShell 下验证；Linux/macOS pwsh 未跑通

---

## 1. 总体流程（端到端全景）

```
本地构建 → GitHub 推送 → Release 创建 → 下载校验 → WorkBuddy 部署 → 验收 → 回滚预案
   P2/P3      P4 Step1     P4 Step2     P4 Step3     P4 Step4     P4 Step5   P4 Plan B
```

---

## 2. 阶段一：本地构建（P2/P3）

### 2.1 前置条件

| 检查项 | 命令 | 期望结果 |
|--------|------|---------|
| PowerShell 可用 | `$PSVersionTable.PSVersion` | ≥ 5.1 |
| Python 可用 | `python --version` | ≥ 3.9 |
| Node.js 可用 | `node --version` | ≥ 16 LTS |
| 仓库干净 | `git status --porcelain` | 无未提交变更（或均为预期变更） |
| 版本号确认 | 打开 SKILL.md / package.json | 一致为 0.0.1 |

### 2.2 执行步骤

```powershell
# 2.2.1 环境自检
.\check_env.ps1
# 期望: 所有项目 PASS

# 2.2.2 生成公开版 SKILL
python scripts\generate_skill_public.py
# 期望: 输出 [OK]   SKILL_PUBLIC.md 生成成功

# 2.2.3 Strict 门禁（核心步骤，不通过禁止进入下一阶段）
.\scripts\self_check.ps1
# 期望: OK: SELF_CHECK (39/39 PASS)

# 2.2.4 构建 ZIP + SHA256
.\scripts\build_release.ps1 -RepoSlug agent-skill-dev-std -Version 0.0.1
# 期望: dist\ 下生成 2 个文件:
#   agent-skill-dev-std-0.0.1.zip
#   agent-skill-dev-std-0.0.1.zip.sha256

# 2.2.5 本地校验 ZIP
.\scripts\verify_release.ps1 -ZipPath ".\dist\agent-skill-dev-std-0.0.1.zip"
# 期望: OK: SHA256 verified

# 2.2.6 手动解压验证（防止目录层级嵌套问题）
Expand-Archive -Path ".\dist\agent-skill-dev-std-0.0.1.zip" -DestinationPath ".\dist\_verify_unzip" -Force
Test-Path ".\dist\_verify_unzip\SKILL.md"
# 期望: True（SKILL.md 必须在 ZIP 内的第一层根目录）
Remove-Item -Recurse -Force ".\dist\_verify_unzip"
```

---

## 3. 阶段二：GitHub 推送与 Release 创建（P4）

### 3.1 Git 推送与 Tag

```powershell
# 3.1.1 提交变更（如有）
git add -A
git status
# 确认变更无误后：
git commit -m "release: agent-skill-dev-std v0.0.1 (Strict 39/39 PASS)"

# 3.1.2 推送 main
git push origin main
# 期望: 无报错；若有 Branch Protection，先走 PR 流程

# 3.1.3 打主发布 Tag（使用组织标准公式）
$TAG = "skill/agent-skill-dev-std/v0.0.1"
git tag -a $TAG -m "Release v0.0.1 | Strict 39/39 PASS | agent-skill-dev-std"
git push origin $TAG
# 期望: new tag 提示
```

### 3.2 创建 GitHub Release

因 v0.0.1 暂未提供自动化脚本，请使用 Web UI 手动创建：

```
Step 1: 打开仓库 Releases 页面
  https://github.com/Xiangson/agent-skill-dev-std/releases/new

Step 2: 选择 Tag
  Tag: skill/agent-skill-dev-std/v0.0.1
  Target: main

Step 3: 填写 Release 标题
  Release title: v0.0.1 | Strict 39/39 PASS | Agent Skill Dev Standard

Step 4: 填写 Release Notes
  → 复制 docs/release.md 第 6 节「Release Notes 模板」内容粘贴

Step 5: 上传 Assets（2 个文件，缺一不可）
  [ ] dist\agent-skill-dev-std-0.0.1.zip
  [ ] dist\agent-skill-dev-std-0.0.1.zip.sha256

Step 6: 勾选 Set as the latest release（若是正式版）
  → 取消勾选 Set as a pre-release（若是正式版）

Step 7: 点击 Publish release
```

### 3.3 Release 后验证

打开 Release 页面确认：
- [ ] 2 个 Assets 均已上传，大小非零
- [ ] Release Notes 格式正确，无乱码
- [ ] Tag 显示正确（skill/agent-skill-dev-std/v0.0.1）

---

## 4. 阶段三：下载校验与 WorkBuddy 部署

### 4.1 从 Release 下载 Assets

```
方式 A（手动）:
  浏览器打开 https://github.com/Xiangson/agent-skill-dev-std/releases/tag/skill%2Fagent-skill-dev-std%2Fv0.0.1
  点击 2 个 Assets 下载到本地同一目录（如 C:\Downloads\）

方式 B（PowerShell + gh CLI，若已装）:
  gh release download skill/agent-skill-dev-std/v0.0.1 `
    --repo Xiangson/agent-skill-dev-std `
    --pattern "*agent-skill-dev-std-0.0.1*" `
    --dir "C:\Downloads\agent-skill-release"
```

### 4.2 SHA256 校验（必须执行，不可跳过）

```powershell
cd C:\Downloads\agent-skill-release

# 方式 A: 使用本项目的 verify_release.ps1
#   (需要已克隆本模板仓库，能找到该脚本)
& "D:\Projects\Agent-Skill-Dev-Std\scripts\verify_release.ps1" `
  -ZipPath ".\agent-skill-dev-std-0.0.1.zip"

# 方式 B: 纯 PowerShell 手动校验（推荐作为方案 B）
$expected = (Get-Content ".\agent-skill-dev-std-0.0.1.zip.sha256").Trim()
$actual   = (Get-FileHash -Algorithm SHA256 -Path ".\agent-skill-dev-std-0.0.1.zip").Hash.ToLower()
if ($expected -eq $actual) {
  Write-Host "OK: SHA256 verified" -ForegroundColor Green
} else {
  Write-Host "FAIL: SHA256 mismatch. Expected=$expected Actual=$actual" -ForegroundColor Red
  throw "ZIP 校验失败，禁止部署。请重新从 Release 下载。"
}
```

⚠️ **校验失败时，必须立即执行 [operations-runbook.md → 4.3 Release 端回滚](../docs/operations-runbook.md)，禁止继续部署。**

### 4.3 WorkBuddy 部署

#### 4.3.0 首选方式：deploy_to_workbuddy.ps1 一键部署（8 层自动探测）

**Step 1（强烈推荐）：先 Dry-Run 仅探测，确认目录指向正确（不写文件）：**
```powershell
.\scripts\deploy_to_workbuddy.ps1 -RepoSlug agent-skill-dev-std -DryRun
```
标注：不写文件，仅探测真实 WorkBuddy 根目录，用于排查"到底装在哪"。
预期输出 auto-detect 真实探测结果，如：`D:\Users\YS\.workbuddy\skills`（deploy_to_workbuddy.ps1 8 层自动探测）。

**Step 2：真实写入部署：**
```powershell
.\scripts\deploy_to_workbuddy.ps1 -RepoSlug agent-skill-dev-std -Version 0.0.1
```
标注：首选方式：自动探测本机真实 WorkBuddy 运行环境；未安装 WorkBuddy 时 Exit Code 2 给出修复步骤并退出，不写任何文件。

**npm 快捷命令（等价于上述两步）：**
```powershell
npm run deploy:workbuddy:dryrun   # DryRun 仅探测
npm run deploy:workbuddy          # 真实部署
```

**Step 3：部署后验证**
```
打开 WorkBuddy → 技能列表 → 确认「Agent Skill Dev Standard」出现，状态: 已启用
```

#### 4.3.1 标准导入流程（UI）—— 备选方式（不推荐，当自动探测失败时使用）

```
Step 1: 打开 WorkBuddy
Step 2: 左侧菜单 → 「技能管理」 / Skills Management
Step 3: 右上按钮 → 「导入 ZIP」 / Import ZIP
Step 4: 文件选择器 → 选择 agent-skill-dev-std-0.0.1.zip
Step 5: 确认导入路径（变量化公式，禁止硬编码盘符）：
         WORKBUDDY_RUNTIME_ROOT\skills\{REPO_SLUG}\
         真实示例：D:\Users\YS\.workbuddy\skills\agent-skill-dev-std\（deploy_to_workbuddy.ps1 8 层自动探测）
         （旧方式，不推荐：D:\WorkBuddy\skills\agent-skill-dev-std\ —— 单一硬编码在其他机器上 100% 失败）
Step 6: 等待导入完成（通常 5-30 秒，视 ZIP 大小）
Step 7: 技能列表 → 确认「Agent Skill Dev Standard」出现在列表中，状态: 已启用
```

#### 4.3.2 备用方案（不推荐，当 8 层探测失败且您已知绝对 skills 目录时使用）

```powershell
# Step 1: 确保标准目录存在（使用 auto-detect 真实路径示例，deploy_to_workbuddy.ps1 8 层自动探测）
$installRoot = "D:\Users\YS\.workbuddy\skills"  # auto-detect 示例路径，请替换为您的真实路径
# （旧方式，不推荐：$installRoot = "D:\WorkBuddy\skills" —— 单一硬编码在其他机器上 100% 失败）
$installPath = Join-Path $installRoot "agent-skill-dev-std"
New-Item -ItemType Directory -Path $installRoot -Force | Out-Null

# Step 2: 卸载旧版本（若存在）
if (Test-Path $installPath) {
  Write-Warning "检测到旧版本，将删除后安装新版本..."
  Remove-Item -Recurse -Force $installPath
}

# Step 3: 解压 ZIP 到标准目录
Expand-Archive -Path "C:\Downloads\agent-skill-release\agent-skill-dev-std-0.0.1.zip" `
  -DestinationPath $installPath -Force

# Step 4: 验证安装层级（SKILL.md 必须直接在 slug 目录下）
if (-not (Test-Path (Join-Path $installPath "SKILL.md"))) {
  throw "安装失败：SKILL.md 未在标准目录找到。请检查 ZIP 层级。"
}

# Step 5: 复制 .env（如需要）
$envExample = Join-Path $installPath ".env.example"
$envTarget   = Join-Path $installPath ".env"
if ((Test-Path $envExample) -and -not (Test-Path $envTarget)) {
  Copy-Item $envExample $envTarget
  Write-Host "已复制 .env.example → .env，请按需填写私有参数" -ForegroundColor Yellow
}

# Step 6: 运行自检
Push-Location $installPath
try {
  .\check_env.ps1
} finally {
  Pop-Location
}

Write-Host "✅ 手动解压安装完成。请在 WorkBuddy 中刷新技能列表。" -ForegroundColor Green
```

#### 4.3.3 Git Clone 部署（适合开发环境、内网 Git 可达时）

```powershell
# 使用 auto-detect 真实路径示例（deploy_to_workbuddy.ps1 8 层自动探测）：
cd D:\Users\YS\.workbuddy\skills  # auto-detect 示例路径
# （旧方式，不推荐：cd D:\WorkBuddy\skills —— 单一硬编码在其他机器上 100% 失败）
git clone https://github.com/Xiangson/agent-skill-dev-std.git
cd agent-skill-dev-std
git checkout "skill/agent-skill-dev-std/v0.0.1"  # 切到发布 Tag
Copy-Item .env.example .env
.\check_env.ps1
# WorkBuddy 刷新技能列表即可
```

---

## 5. 阶段四：验收（P4 Step 5）

### 5.1 WorkBuddy 端验收

| 序号 | 验收项 | 执行方法 | 期望结果 |
|------|--------|---------|---------|
| A1 | 技能可见 | WorkBuddy 技能列表搜索「Agent Skill Dev Standard」 | 存在且状态正常 |
| A2 | SKILL.md 可解析 | WorkBuddy → 技能详情 → 规范预览 | 无解析错误 |
| A3 | 基本命令可用（若 WorkBuddy 支持命令面板） | 触发技能的 Hello World / 示例能力 | 正常返回 |
| A4 | 本地自检 | 在安装目录下执行 `.\check_env.ps1` | 12/12 PASS |

### 5.2 VS Code 扩展端验收（Trae / Codex / WorkBuddy-IDE）

| 序号 | 验收项 | 执行方法 | 期望结果 |
|------|--------|---------|---------|
| B1 | 扩展安装 | .vsix 安装后，扩展列表可见 | 版本号 0.0.1、作者 YSir |
| B2 | 命令可见 | Ctrl+Shift+P → 输入「Agent Skill Std」 | 5 条命令都出现在列表中（新增 deployToWorkBuddy） |
| B3 | Hello World | 执行 Hello World 命令 | 弹窗显示版本号 + 版权 |
| B4 | 自检命令终端 | 执行 Run 发布链自检 | 终端弹出，无脚本路径错误 |
| B5 | 构建命令终端 | 执行 Build 发布包 | 终端弹出，无脚本路径错误 |
| B6 | 一键部署命令 | 执行「一键部署到本机 WorkBuddy（自动探测）」 | 弹出「Real Deploy / Dry-Run」选择框；终端中执行 deploy_to_workbuddy.ps1；对应 npm 快捷命令：`npm run deploy:workbuddy` / `npm run deploy:workbuddy:dryrun` |

---

## 6. 阶段五：回滚预案（Plan B）

详细回滚步骤见 [operations-runbook.md → 4. 三类回滚路径](../docs/operations-runbook.md)，此处给最短可执行摘要：

### 6.1 快速回滚（WorkBuddy 端，≤ 5 分钟）

```
技能管理 → 卸载 agent-skill-dev-std → 导入上一版本 ZIP
```

### 6.2 仓库回滚（Git）

```powershell
git revert <bad_commit_hash>
git push origin main
```

### 6.3 Release 端回滚（下载渠道）

```
GitHub Releases → 编辑 v0.0.1 → 勾选 Pre-release
→ 编辑上一版本 → 取消 Pre-release → 设为 Latest
→ 在 v0.0.1 Release Notes 顶部追加「版本撤回声明」
```

---

## 7. Actual vs Estimate 性能对比矩阵（Runbook 强制项）

| 阶段 | 估算耗时（Estimate） | 实际耗时（Actual，用户填写） | 差距原因（用户填写） |
|------|---------------------|-----------------------------|---------------------|
| 阶段 1 本地构建 | 5 分钟 | | |
| 阶段 2 GitHub 推送 + Release | 10 分钟 | | |
| 阶段 3 下载 + 校验 + 部署 | 5 分钟 | | |
| 阶段 4 验收 | 5 分钟 | | |
| **合计** | **25 分钟** | | |

> 填写说明：完成一次完整发布后，请在此表格填入实际耗时并分析差距。这是组织标准 Runbook 的强制要求。

---

## 8. 故障排查索引（按阶段）

| 阶段 | 常见故障 | 排查跳转 |
|------|---------|---------|
| 阶段 1 本地构建 | self_check 39 项 FAIL（新增 FILE-16 + SCRIPT-05）第 N 项 | [operations-runbook.md → 5.2 Top 10 故障](../docs/operations-runbook.md) |
| 阶段 1 本地构建 | ZIP 构建路径过长 | 同上，故障 2 |
| 阶段 2 Git 推送 | Branch protection 拒绝 | 同上，故障 7 |
| 阶段 3 下载校验 | SHA256 校验失败 | 同上，故障 4 |
| 阶段 3 WorkBuddy 部署 | 导入后不可见 | 同上，故障 3 |
| 阶段 3 WorkBuddy 部署 | deploy_to_workbuddy.ps1 报 "WorkBuddy is NOT detected" | [usage.md → FAQ Q7](../docs/usage.md) / Runbook 故障 11 |
| 阶段 3 WorkBuddy 部署 | 探测出的根目录不是我想要的（多副本并存） | [usage.md → FAQ Q8](../docs/usage.md) / Runbook 故障 12 |
| 阶段 3 WorkBuddy 部署 | 为什么以前写的 D:\WorkBuddy\skills 不再推荐 | [usage.md → FAQ Q9](../docs/usage.md) / Runbook 故障 13 |
| 阶段 4 验收 | 命令面板找不到命令（共 5 条，新增 deployToWorkBuddy） | [usage.md → FAQ Q6](../docs/usage.md) |
| 全阶段 | Python / Node 版本不足 | [usage.md → FAQ Q1/Q2](../docs/usage.md) |
