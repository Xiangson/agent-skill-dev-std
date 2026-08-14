# 使用说明 / Usage Guide

> **作者**: YSir
> **版本**: v0.0.1
> **日期**: 2026-08-14
> **版权**: Copyright (c) 2026 YSir. All rights reserved.
> **许可**: GNU AGPLv3
> **协同文档**: [architecture-and-flow.md](./architecture-and-flow.md) / [diagrams.md](./diagrams.md) / [publish-deploy-handbook.md](./publish-deploy-handbook.md)

---

## 1. 文档目标

本文件面向**最终使用者**与** Skill 维护者**，提供：
- 命令行（CLI）完整用法
- 常见场景的可复制示例
- FAQ 与故障排除索引
- 参数速查表

---

## 2. CLI 命令速查

所有 PowerShell 脚本均支持 `-?` 获取帮助。

| 命令 | 脚本路径 | 作用域 | 典型场景 |
|------|----------|--------|----------|
| `.\check_env.ps1` | 仓库根 | 开发/发布前 | 首次 clone 后跑一次；环境变更后复跑 |
| `.\scripts\self_check.ps1` | scripts/ | 发布门禁 | 发布前必须通过；Strict 要求 39/39 PASS（新增 FILE-16 + SCRIPT-05） |
| `.\scripts\build_release.ps1` | scripts/ | 打包 | 构建 ZIP + SHA256 到 `dist/` |
| `.\scripts\deploy_to_workbuddy.ps1` | scripts/ | 部署到 WorkBuddy | 8 层自动探测真实根目录；-DryRun 仅探测不写文件 |
| `.\scripts\verify_release.ps1` | scripts/ | 部署前校验 | 下载 ZIP 后、导入 WorkBuddy 前 |
| `python scripts/generate_skill_public.py` | scripts/ | 对外交付 | GitHub Release 前生成公开版 SKILL |
| `npm run compile` | package.json | 扩展开发 | TypeScript 编译到 `out/` |
| `npm run check:self` | package.json | 快捷方式 | = `.\check_env.ps1` |
| `npm run check:full` | package.json | 快捷方式 | = `.\scripts\self_check.ps1` |
| `npm run build:release` | package.json | 快捷方式 | = `build_release.ps1`（含 slug+version 参数） |
| `npm run deploy:workbuddy` | package.json | 快捷方式 | = `deploy_to_workbuddy.ps1`（自动探测，真实写入） |
| `npm run deploy:workbuddy:dryrun` | package.json | 快捷方式 | = `deploy_to_workbuddy.ps1 -DryRun`（仅探测，不写文件） |

---

## 3. 场景示例

### 场景 A: 首次搭建开发环境（从零开始）

```powershell
# A1. 克隆仓库
git clone https://github.com/Xiangson/agent-skill-dev-std.git
cd agent-skill-dev-std

# A2. 初始化环境变量
Copy-Item .env.example .env
# 用编辑器修改 .env 中的 GITHUB_TOKEN 等私有值

# A3. 环境自检（预期: 全部 PASS，缺什么装什么）
.\check_env.ps1

# A4. 安装 Node 依赖（VS Code 扩展编译用）
npm install

# A5. TypeScript 编译（预期: 无 Error，生成 out/ 目录）
npm run compile

# A6. 启动扩展开发宿主（F5 等价）
# 在 Trae / VS Code 中: F5 → 弹出新窗口 → Ctrl+Shift+P → 输入 Agent Skill Std: Hello World
```

### 场景 B: 派生新 Skill 项目（基于本模板）

```powershell
# B1. 复制本模板项目（或 git clone 后改目录名）
Copy-Item -Recurse .\agent-skill-dev-std .\my-new-skill
cd my-new-skill

# B2. 修改关键标识（必须按顺序）
#     → .env:            REPO_SLUG / PROJECT_VERSION / GITHUB_OWNER
#     → SKILL.md frontmatter: name / description / version / repo_slug / github_owner
#     → package.json:    name / displayName / description / version / repository.url

# B3. 重新运行自检（确保标识符替换完整）
.\scripts\self_check.ps1

# B4. 编写业务逻辑
#     → src/extension.ts:   追加命令实现
#     → SKILL.md:           追加输入输出与调用说明
#     → docs/usage.md:      追加使用示例
```

### 场景 C: 发布到 GitHub Release

```powershell
# C1. 全链路门禁（不通过禁止进入下一步）
.\scripts\self_check.ps1
# 预期输出: OK: SELF_CHECK (39/39 PASS)

# C2. 生成公开版 SKILL
python scripts/generate_skill_public.py
# 生成: SKILL_PUBLIC.md

# C3. 构建发布包
.\scripts\build_release.ps1 -RepoSlug agent-skill-dev-std -Version 0.0.1
# 生成: dist/agent-skill-dev-std-0.0.1.zip
#       dist/agent-skill-dev-std-0.0.1.zip.sha256

# C4. Git 提交并推送 main
git add -A
git commit -m "release: v0.0.1 (Strict 39/39 PASS)"
git push origin main

# C5. 打主发布 Tag 并推送
git tag -a "skill/agent-skill-dev-std/v0.0.1" -m "Release v0.0.1 | Strict 39/39 PASS"
git push origin "skill/agent-skill-dev-std/v0.0.1"

# C6. 在 GitHub 创建 Release（或用 gh 命令）
#     → 绑定 Tag: skill/agent-skill-dev-std/v0.0.1
#     → 上传 Assets: zip + sha256
#     → Release Notes: 使用 docs/release.md 中的模板
```

### 场景 D: WorkBuddy 离线部署

**D0（首选）: 一键自动探测部署**
```powershell
# 首选方式：自动探测本机真实 WorkBuddy 运行环境；未安装 WorkBuddy 时 Exit Code 2 给出修复步骤并退出，不写任何文件。
.\scripts\deploy_to_workbuddy.ps1 -RepoSlug agent-skill-dev-std -Version 0.0.1
```

**Dry-Run 仅探测（不写文件，用于排查"到底装在哪"）：**
```powershell
.\scripts\deploy_to_workbuddy.ps1 -RepoSlug agent-skill-dev-std -DryRun
# 预期输出 auto-detect 真实探测结果，如：D:\Users\YS\.workbuddy\skills（deploy_to_workbuddy.ps1 8层自动探测）
```

**备用方式（不推荐，当 8 层探测失败且您已知绝对 skills 目录时使用）：**
```powershell
# D1. 从 GitHub Release 下载 2 个文件到本地
#     agent-skill-dev-std-0.0.1.zip
#     agent-skill-dev-std-0.0.1.zip.sha256

# D2. 校验 SHA256（必须通过，否则禁止导入）
.\scripts\verify_release.ps1 `
  -ZipPath ".\agent-skill-dev-std-0.0.1.zip" `
  -ExpectedSHA256 (Get-Content ".\agent-skill-dev-std-0.0.1.zip.sha256").Trim()
# 预期: OK: SHA256 verified

# D3. WorkBuddy 中导入（旧方式，不推荐）
#     打开 WorkBuddy → 技能管理 → 导入 ZIP
#     → 选择 agent-skill-dev-std-0.0.1.zip
#     → 安装路径（旧方式，不推荐：单一硬编码绝对路径在其他机器上 100% 失败）:
#       D:\WorkBuddy\skills\agent-skill-dev-std\（旧方式，不推荐）
#     → 真实推荐路径：auto-detect（如 D:\Users\YS\.workbuddy\skills，deploy_to_workbuddy.ps1 8层自动探测）

# D4. 导入后验证（路径为 auto-detect 真实探测结果示例：D:\Users\YS\.workbuddy\skills\agent-skill-dev-std，deploy_to_workbuddy.ps1 8层自动探测）
cd D:\Users\YS\.workbuddy\skills\agent-skill-dev-std  # auto-detect 示例路径，deploy_to_workbuddy.ps1 8层自动探测
.\check_env.ps1
```

### 场景 E: 回滚到上一版本

```powershell
# E1. WorkBuddy 端回滚（最快）
#     技能管理 → 卸载 v0.0.1 → 导入上一版本的 zip

# E2. 仓库端回滚（Git）
git revert <当前版本 commit>
git push origin main

# E3. Release 端回滚（标记 Pre-release）
#     GitHub Releases → 编辑 v0.0.1 → 勾选「This is a pre-release」
#     → 把上一版本解除 Pre-release 标记
```

---

## 4. FAQ

### Q1. `check_env.ps1` 提示 Python 未找到怎么办？

**A**: 安装 Python 3.9+，并确保在 PowerShell 中运行 `python --version` 输出 >= 3.9。
如多版本并存，可在 `.env` 中显式指定 `PYTHON_PATH`。

### Q2. `npm install` 卡在 idealTree 怎么办？

**A**: 设置国内镜像并清缓存：
```powershell
npm cache clean --force
npm config set registry https://registry.npmmirror.com
npm install
```

### Q3. Strict 自检有几项 FAIL，如何定位？

**A**: 运行 `.\scripts\self_check.ps1 -Verbose` 查看每项详细输出。
常见原因：
- 文档头部元信息缺失 → 补齐作者/版本/日期/版权
- 关键脚本头部缺失元信息块 → 按 [SKILL.md → 章节 6.4](../SKILL.md) 补齐
- `dist/` 存在历史 staging 残留 → 手动删除 `dist/_stage_*`

### Q4. 修改了 SKILL.md，需要同步更新哪些文件？

**A**: 至少检查并同步：
1. `package.json` 中的 version / description
2. `CHANGELOG.md` 追加新版本条目
3. `docs/release.md` 更新版本基线
4. 运行 `python scripts/generate_skill_public.py` 重新生成公开版
5. 运行 `self_check.ps1` 验证

### Q5. 能否去掉固化锁定声明？

**A**: 非经 YSir 显式授权，严禁去除或改写任何固化锁定声明、版权元信息。
如需二次开发派生项目，必须：
1. 在 `COPYRIGHT-AND-ATTRIBUTION.md` 中标注「派生自 v0.0.1」
2. 保留全部原始作者、版本、日期、版权字段
3. 不得修改本模板原始 `SKILL.md` 中的锁定声明（但可在派生 SKILL.md 中追加新的锁定）

### Q6. 如何打包为 .vsix 安装到 Trae？

**A**:
```powershell
# 安装 vsce（如未安装）
npm install -g @vscode/vsce

# 打包
cd agent-skill-dev-std
vsce package
# 生成: agent-skill-dev-std-0.0.1.vsix

# 安装
# Trae → 扩展 → ... → 从 VSIX 安装 → 选择该文件
```

### Q7. deploy_to_workbuddy.ps1 报 "WorkBuddy is NOT detected" 怎么办？

**A**: 3 种处置方式（按推荐顺序）：
1. **先装 WorkBuddy**：到官方渠道下载安装 WorkBuddy，安装完成后重跑脚本即可
2. **临时 env 覆盖**：当前终端临时指定（仅本次会话生效）：
   ```powershell
   $env:WORKBUDDY_SKILL_ROOT = "D:\您的真实路径\skills"
   .\scripts\deploy_to_workbuddy.ps1 -RepoSlug agent-skill-dev-std -Version 0.0.1
   ```
3. **写 $PROFILE 永久生效**：把 env 写入 PowerShell 用户配置文件，所有新终端自动加载：
   ```powershell
   Add-Content $PROFILE '$env:WORKBUDDY_SKILL_ROOT = "D:\您的真实路径\skills"'
   # 重启终端后生效
   ```

### Q8. 探测出的根目录不是我想要的（多副本并存）怎么办？

**A**: 用 `$env:WORKBUDDY_SKILL_ROOT` 强制指定。该环境变量优先级最高，一旦设置会直接跳过 8 层探测逻辑：
```powershell
$env:WORKBUDDY_SKILL_ROOT = "D:\您希望使用的目录\skills"
.\scripts\deploy_to_workbuddy.ps1 -RepoSlug agent-skill-dev-std -DryRun  # 先 DryRun 确认指向正确
.\scripts\deploy_to_workbuddy.ps1 -RepoSlug agent-skill-dev-std -Version 0.0.1  # 再真实部署
```

### Q9. 为什么以前写的 D:\WorkBuddy\skills 不再推荐？

**A**: 3 个核心理由：
1. **不同机器安装位置不同**：WorkBuddy 支持用户目录安装（如 `C:\Users\XXX\.workbuddy`）、AppData 安装、自定义盘符安装、企业管理员批量部署等，单一硬编码路径无法覆盖
2. **硬编码在别的机器上 100% 失败**：把写死 `D:\WorkBuddy\skills` 的脚本发给同事，只要对方 WorkBuddy 不在 D 盘根目录，直接报错找不到路径
3. **8 层探测兼容所有主流场景**：依次探测 `$env:WORKBUDDY_SKILL_ROOT` → 用户目录 `.workbuddy` → `$env:APPDATA` → `$env:LOCALAPPDATA` → 注册表 → 所有盘符根目录 → WorkBuddy CLI 配置 → 常见默认路径，命中率接近 100%，且 DryRun 可验证

---

## 5. 参数速查表

| 参数 | 默认值 | 来源 | 说明 |
|------|--------|------|------|
| `$RepoSlug` | `agent-skill-dev-std` | `build_release.ps1` 入参 / `.env` | 仓库标识，全局命令前缀 |
| `$Version` | `0.0.1` | `build_release.ps1` 入参 / `.env` | 语义化版本号 |
| `$MainTag` | `skill/{slug}/v{ver}` | `docs/release.md` 定义 | 主发布 Tag |
| `$WorkBuddyRoot` | **auto-detect**（如 `D:\Users\YS\.workbuddy\skills`） | deploy_to_workbuddy.ps1 8层自动探测 | WorkBuddy 技能根目录（禁止单一硬编码；也可用 `$env:WORKBUDDY_SKILL_ROOT` 强制覆盖） |
| `$GitHubOwner` | `Xiangson` | `.env` / `SKILL.md` | GitHub 仓库所有者 |
| `$StrictMode` | `$true` | `.env` | 是否启用 Strict 门禁（推荐保留 true） |
| DiagramProfile | `Standard` | `SKILL.md` | 图集档位: Minimal / Standard / Advanced |

---

## 6. 故障排查索引

| 故障 | 排查章节 |
|------|----------|
| 环境自检 FAIL | `check_env.ps1` 输出日志 + [operations-runbook.md → 章节 3](./operations-runbook.md) |
| 自检 39 项不通过（新增 FILE-16 + SCRIPT-05） | `self_check.ps1 -Verbose` + [release.md → 校验矩阵](./release.md) |
| ZIP 构建失败 | `build_release.ps1` 输出 + [operations-runbook.md → 3.2](./operations-runbook.md) |
| SHA256 校验失败 | 重新下载 Release Assets + [publish-deploy-handbook.md → 3.2](./publish-deploy-handbook.md) |
| WorkBuddy 导入不可见 | 检查解压层级（SKILL.md 必须在 slug 目录下） + FAQ Q8 确认目录指向 |
| WorkBuddy 未探测到 / 探测路径错误 | FAQ Q7 / Q8 / Q9 + `-DryRun` 先验证探测结果再真实部署 |
| VS Code 扩展命令找不到 | F5 调试宿主 → 控制台日志 + `package.json` activationEvents（共 5 条命令，含 deployToWorkBuddy） |
