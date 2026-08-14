# 运维 Runbook / Operations Runbook

> **作者**: YSir
> **版本**: v0.0.1
> **日期**: 2026-08-14
> **版权**: Copyright (c) 2026 YSir. All rights reserved.
> **许可**: GNU AGPLv3
> **适用人群**: Skill 维护者、发布负责人、WorkBuddy 系统管理员
> **协同文档**: [release.md](./release.md) / [publish-deploy-handbook.md](./publish-deploy-handbook.md)

---

## 1. 文档目标

本文件是**运维操作手册（Runbook）**，提供：
- 日常维护检查清单（Daily / Weekly）
- 发布前复核顺序（发布 Checklist）
- 三类回滚路径（WorkBuddy / 仓库 / GitHub Release）
- 常见故障与处理动作
- 当前运维边界（哪些能力不存在，不得误操作）

---

## 2. 日常维护检查

### 2.1 日常检查（Daily - 开发时每次 commit 前）

| 序号 | 检查项 | 命令 / 动作 | 判定标准 | 责任方 |
|------|--------|------------|----------|--------|
| D1 | 本地编译无 Error | `npm run compile` | 退出码 0，无 TS Error | 开发者 |
| D2 | check_env 通过 | `.\check_env.ps1` | 全部 PASS | 开发者 |
| D3 | 无未提交敏感文件 | `git status` + 手动检查 | `.env` / `*.key` 不在 commit 列表 | 开发者 |
| D4 | CHANGELOG 已更新 | 打开 `CHANGELOG.md` | Unreleased 或当前版本条目已追加本次变更 | 开发者 |
| D5 | 元信息一致性 | 人工抽检 SKILL.md / package.json / .env | 版本号、slug、owner 一致 | 开发者 |

### 2.2 周级检查（Weekly - 每周一/发布周）

| 序号 | 检查项 | 命令 / 动作 | 判定标准 | 责任方 |
|------|--------|------------|----------|--------|
| W1 | 全链路自检通过 | `.\scripts\self_check.ps1` | 39/39 PASS（新增 FILE-16 + SCRIPT-05） | 发布负责人 |
| W2 | 构建产物校验 | `.\scripts\build_release.ps1` + `verify_release.ps1` | ZIP 生成 + SHA256 PASS | 发布负责人 |
| W3 | 文档导航可达性 | 人工点击 README 中全部链接 | 8 份 docs + SKILL 均可跳转 | 文档维护者 |
| W4 | 发布白名单复核 | 打开 `scripts/release-file-policy.psd1` | 无多余私密文件、无缺失关键文件 | 发布负责人 |
| W5 | 依赖安全扫描 | `npm audit` + `pip-audit`（如有 py 依赖） | 无 Critical 级别漏洞 | 开发者 |

### 2.3 月度检查（Monthly）

| 序号 | 检查项 | 命令 / 动作 | 判定标准 | 责任方 |
|------|--------|------------|----------|--------|
| M1 | Git 历史瘦身（如需要） | Orphan 分支法 + `git gc --aggressive` | 仓库体积缩减 > 50%（如有大文件历史） | Git 管理员 |
| M2 | 固化锁定完整性 | 人工审核 SKILL.md / package.json `__frozen` / extension.ts `FROZEN_META` | 未出现未授权修改 | 固化负责人 |
| M3 | 许可证合规 | 检查第三方依赖 LICENSE | 与 GNU AGPLv3 兼容 | 法务/架构 |

---

## 3. 发布前复核顺序（Pre-Release Checklist）

**严格按序号执行，前项未过后项禁止开始。**

```
阶段 A: 代码与文档冻结（T-24h）
│
├─ R1. 变更冻结：除 Bugfix 外不接受新功能 PR
├─ R2. CHANGELOG 最终定稿（新增 Added/Changed/Fixed/Docs/Release 五大段）
├─ R3. 生成最终 SKILL_PUBLIC.md：`python scripts/generate_skill_public.py`
└─ R4. 文档导航全量人工复核

阶段 B: 发布链门禁（T-4h）
│
├─ R5. 全新 clone 仓库到干净目录（消除本地缓存影响）
├─ R6. 复制 .env.example → .env，填入最小配置
├─ R7. `.\check_env.ps1` → 12/12 PASS
├─ R8. `npm install` → 无错误
├─ R9. `npm run compile` → 无 TS Error
├─ R10. `.\scripts\self_check.ps1` → 39/39 PASS
├─ R11. `.\scripts\build_release.ps1 -RepoSlug agent-skill-dev-std -Version 0.0.1`
├─ R12. `.\scripts\verify_release.ps1 -ZipPath dist\agent-skill-dev-std-0.0.1.zip -ExpectedSHA256 (cat dist\*.sha256)`
└─ R13. 人工解压 ZIP 检查：目录层级正确（SKILL.md 在根）

阶段 C: 推送与发布（T-0h）
│
├─ R14. `git add -A && git commit -m "release: v0.0.1 (Strict 39/39 PASS)"`
├─ R15. `git push origin main`
├─ R16. 打主 Tag：`git tag -a "skill/agent-skill-dev-std/v0.0.1" -m "Release v0.0.1"`
├─ R17. `git push origin "skill/agent-skill-dev-std/v0.0.1"`
├─ R18. GitHub Web UI 创建 Release：
│        ├─ Tag: skill/agent-skill-dev-std/v0.0.1
│        ├─ Release Title: v0.0.1 | Strict 39/39 PASS
│        ├─ Body: 使用 templates/release-notes.delivery.template.md 模板
│        └─ Assets: 上传 zip + sha256
└─ R19. 最终验收：从 GitHub 下载 → 校验 SHA256 → WorkBuddy 导入

阶段 D: 发布后确认（T+1h）
│
├─ R20. 发布公告 / 邮件通知维护者
├─ R21. CHANGELOG 追加 Release Tag 与 Assets 信息
├─ R22. 打 Patch 开发分支（如需要 v0.0.2-dev）
└─ R23. 关闭本次发布 Milestone
```

---

## 4. 三类回滚路径

### 4.1 WorkBuddy 端回滚（最快，用户影响最小）

适用场景：新版本导入后 WorkBuddy 报错、技能不可用。

**首选方式（自动探测 + 一键回滚，推荐）：**
```powershell
# 先 DryRun 确认探测路径正确
.\scripts\deploy_to_workbuddy.ps1 -RepoSlug agent-skill-dev-std -DryRun
# 不写文件，仅探测真实 WorkBuddy 根目录，用于排查"到底装在哪"

# 再用回滚版本号真实部署（把 0.0.1 换成 0.0.0 即为回滚）
.\scripts\deploy_to_workbuddy.ps1 -RepoSlug agent-skill-dev-std -Version 0.0.0
# 首选方式：自动探测本机真实 WorkBuddy 运行环境；未安装 WorkBuddy 时 Exit Code 2 给出修复步骤并退出，不写任何文件。
```

**备用方式（不推荐，当 8 层探测失败且您已知绝对 skills 目录时使用）：**
```powershell
# 步骤 1: 卸载当前版本
# WorkBuddy UI → 技能管理 → agent-skill-dev-std → 卸载

# 步骤 2: 导入上一版本 ZIP（旧方式，不推荐：单一硬编码路径在其他机器上 100% 失败）
# WorkBuddy UI → 技能管理 → 导入 ZIP
#   → 选择 agent-skill-dev-std-0.0.0.zip（上一版本）
#   → 安装路径（旧方式，不推荐）: D:\WorkBuddy\skills\agent-skill-dev-std\（旧方式，不推荐）
#   → 真实推荐路径: auto-detect（如 D:\Users\YS\.workbuddy\skills\agent-skill-dev-std\，deploy_to_workbuddy.ps1 8层自动探测）

# 步骤 3: 回滚后验证（路径为 auto-detect 示例）
cd D:\Users\YS\.workbuddy\skills\agent-skill-dev-std  # auto-detect 示例路径，deploy_to_workbuddy.ps1 8层自动探测
.\check_env.ps1
# 预期: 全部 PASS，版本号显示为 0.0.0
```

回滚时间目标：**≤ 5 分钟**

### 4.2 仓库端回滚（Git 级，影响代码基线）

适用场景：错误代码已合入 main，需要撤销提交。

```powershell
# 方案 A: git revert（保留历史，推荐）
git log --oneline -n 5          # 找到要回滚的 commit_hash
git revert <commit_hash>        # 生成反向提交
git push origin main

# 方案 B: git reset --hard（丢失历史，仅用于彻底丢弃错误提交）
#   WARNING: 必须确认所有开发者都已知晓
git reset --hard <good_commit_hash>
git push origin main --force-with-lease
```

### 4.3 GitHub Release 端回滚（发布级，影响下载渠道）

适用场景：发布的 ZIP 有重大 Bug，需要从下载渠道撤销。

```
步骤:
  1. 登录 GitHub → Releases → 进入 v0.0.1
  2. 勾选「This is a pre-release」（降级为预览版，用户默认下载列表不展示）
  3. 进入上一版本 v0.0.0 → 取消「This is a pre-release」勾选（恢复为正式版）
  4. 如有必要，在 Release Notes 最上方追加：
     ⚠️ 版本撤回声明
     本版本存在严重 Bug，已撤回。请使用 v0.0.0。
     影响: xxx
     修复时间: 预计 2026-xx-xx
  5. 通知 WorkBuddy 用户不要下载 v0.0.1
```

---

## 5. 常见故障与处理动作

### 5.1 故障等级定义

| 等级 | 定义 | 响应 SLA | 回滚要求 |
|------|------|----------|----------|
| P0 Critical | WorkBuddy 导入后 IDE 崩溃 / 数据丢失风险 | 15 分钟响应 | 立即触发 4.1 回滚 |
| P1 High | 核心功能不可用（命令报错、自检全挂） | 1 小时响应 | 30 分钟内未修复则回滚 |
| P2 Medium | 非核心功能异常 / 文档链接失效 | 4 小时响应 | 无需紧急回滚，下版本修复 |
| P3 Low | UI 瑕疵 / 文案错别字 | 下版本修复 | 无需回滚 |

### 5.2 Top 10 常见故障速查

| 故障现象 | 等级 | 可能原因 | 处理动作 |
|----------|------|----------|----------|
| **1. `self_check.ps1` 第 23 项（元信息一致性） FAIL** | P2 | SKILL.md / package.json / CHANGELOG 版本号不一致 | 打开三者对比，将版本号统一为目标值后重跑 |
| **2. `build_release.ps1` 报错「路径过长」** | P2 | Windows MAX_PATH(260) 限制 | 启用长路径：`reg add HKLM\SYSTEM\CurrentControlSet\Control\FileSystem /v LongPathsEnabled /t REG_DWORD /d 1`，重启后重试 |
| **3. WorkBuddy 导入 ZIP 后 SKILL 不可见** | P1 | ZIP 解压后多嵌套一层目录 / 探测路径不正确 | 检查：先用 `-DryRun` 确认真实根目录，再验证 auto-detect 路径下 `{WORKBUDDY_SKILL_ROOT}\agent-skill-dev-std\SKILL.md` 是否存在（示例：`D:\Users\YS\.workbuddy\skills\agent-skill-dev-std\SKILL.md`，deploy_to_workbuddy.ps1 8层自动探测）。若多嵌套一层，手动移动文件到正确层级；若路径错误，用 `$env:WORKBUDDY_SKILL_ROOT` 强制覆盖 |
| **4. SHA256 校验不通过** | P1 | ZIP 下载损坏 / 与 SHA256 文件不匹配 | 重新从 GitHub 下载 2 个文件；若仍不匹配，立即按 4.3 回滚 Release |
| **5. TypeScript 编译出 100+ error** | P1 | node_modules 损坏 / 版本不匹配 | `rm -r node_modules out` → `npm install` → `npm run compile` |
| **6. check_env 提示 Python 版本不足** | P2 | PATH 中 Python 指向旧版 | 安装 Python 3.9+ → `$env:PATH = "C:\Python39;$env:PATH"` → 重跑 |
| **7. Git push 报错「refusing to allow an integration...」** | P2 | Branch protection 规则 | 走 PR / 检查 GitHub Token 权限 / 联系仓库管理员 |
| **8. generate_skill_public.py 抛出 UnicodeDecodeError** | P3 | SKILL.md 被非 UTF-8 编辑器改写 | 用 VS Code 另存为 UTF-8；或加参：`--encoding gbk`（视实际编码而定） |
| **9. vsce package 报错「Git must be installed」** | P2 | PATH 无 git | 安装 Git for Windows 并确保 `git --version` 在 PowerShell 可用 |
| **10. SKILL_PUBLIC.md 与内部版差异过大（内容缺失）** | P3 | 正则剥离范围过宽 | 联系发布负责人：检查 generate_skill_public.py 的 sanitize 逻辑是否误删重要内容 |
| **11. deploy_to_workbuddy.ps1 报 "WorkBuddy is NOT detected"** | P2 | 未装 WorkBuddy / 注册表无记录 / 非标准安装路径 | 3 种处置：①先装 WorkBuddy ②临时 `$env:WORKBUDDY_SKILL_ROOT` 覆盖 ③写 `$PROFILE` 永久生效。详见 [usage.md → FAQ Q7](../docs/usage.md) |
| **12. 探测出的根目录不是我想要的（多副本并存）** | P2 | 电脑存在多份 WorkBuddy 安装 / 企业管理员统一部署路径非默认 | 用 `$env:WORKBUDDY_SKILL_ROOT` 强制指定，优先级最高直接跳过 8 层探测。详见 [usage.md → FAQ Q8](../docs/usage.md) |
| **13. 为什么以前写的 D:\WorkBuddy\skills 不再推荐** | P3（理解性） | 新同学对接时疑惑路径为什么变了 | 原因：①不同机器安装位置不同 ②硬编码在别的机器上 100% 失败 ③8 层探测兼容用户目录/APPDATA/注册表/所有盘符/CLI，命中率接近 100%。详见 [usage.md → FAQ Q9](../docs/usage.md) |

---

## 6. 运维边界（当前不存在的能力）

⚠️ **以下能力当前版本（v0.0.1）不存在，严禁在故障处理中假设其可用：**

| 不存在的能力 | 请勿执行的动作 | 预计实现版本 |
|-------------|---------------|-------------|
| 自动热更新（免重启 IDE 升级 Skill） | 不要删除用户目录下文件后强制刷新 | v0.1.0 |
| 灰度发布 / 百分比放量 | 不要把新版本标记为 Latest 后再手动撤回 | v0.2.0 |
| 一键回滚脚本 | 不要运行不存在的 `scripts/rollback.ps1` | v0.0.2 |
| 自动发布到 VS Code Marketplace | 不要运行不存在的 `scripts/publish_marketplace.ps1` | v0.3.0 |
| 多租户隔离部署 | 不要为不同用户分别安装到不同目录 | 取决于 WorkBuddy 路线图 |
| 自动化 GitHub Release 创建（gh CLI） | 可以用 gh CLI，但无封装脚本；失败请退回 Web UI | v0.0.2 |
| 数据备份与恢复 | 不要直接拷贝 dist/ 作为备份策略 | v0.1.0 |

---

## 7. 升级护城河原则的运维落地

在运维操作中，三原则的执行方式：

| 原则 | 运维操作中如何保障 |
|------|-------------------|
| **Symbol 纯洁性** | 禁止在 WorkBuddy 中安装同名不同内容的 Skill。目录必须严格等于 `{WORKBUDDY_SKILL_ROOT}\{REPO_SLUG}\` |
| **版本无关性** | 所有运维文档（含本文件）不硬编码版本号，仅写公式。实际操作时通过 `-Version` 入参传入 |
| **配置层薄封装** | `.env` 文件变更必须走变更单。运维不得手动修改 scripts/ 下的 PowerShell 文件来调参数 |
