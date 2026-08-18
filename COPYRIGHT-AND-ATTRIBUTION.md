> **作者**: YSir
> **版本**: v0.0.1
> **日期**: 2026-08-18
> **版权**: Copyright (c) 2026 YSir. All rights reserved.
> **许可**: GNU AGPLv3
# 版权与署名归属说明（COPYRIGHT AND ATTRIBUTION）

> **本文件与 SKILL.md / LICENSE.md / LICENSE.zh-CN.md 共同构成完整的版权声明**

---

## 一、版权归属（Copyright Ownership）

### 1.1 原始版权持有人（永久固定，不得变更）

```
Copyright (c) 2026 YSir. All rights reserved.
```

以下字段在本项目的**任何版本、任何派生、任何分发**中**严禁修改、删除或被他人替换**：

| 字段名 | 值 | 固定级别 |
|--------|-----|---------|
| 版权持有人（Copyright Holder） | YSir | ⭐⭐⭐⭐⭐ 永久固定 |
| 作者（Author） | YSir | ⭐⭐⭐⭐⭐ 永久固定 |
| 固化人（Frozen By） | YSir（如适用） | ⭐⭐⭐⭐ 按版本 |

### 1.2 GitHub Owner 与版权的区别

- `package.json` / `.env` 中的 **GitHub Owner**（例如 `Xiangson`）仅用于标识**代码托管仓库的账户或组织**，用于：
  - 计算仓库 URL（`https://github.com/Xiangson/agent-skill-dev-std`）
  - gh CLI 或自动化发布脚本的认证上下文
- **GitHub Owner 不等于版权持有人**。不得将 GitHub Owner 的值写进任何版权声明、作者声明或署名字段以替代「YSir」。

### 1.3 派生或再封装的署名要求

如果你基于本项目创建派生 Skill / Agent 模板（例如：`my-awesome-skill` 由本模板 `agent-skill-dev-std` 派生），则必须：

1. 在派生项目的 `COPYRIGHT-AND-ATTRIBUTION.md` 中追加一段**引用声明**（模板如下）：

```
## 派生声明

本项目 `{你的新项目 SLUG}` 派生自：

  * 原项目: Agent Skill Dev Standard (agent-skill-dev-std)
  * 原作者: YSir
  * 原版本: v0.0.1
  * 原日期: 2026-08-14
  * 原版权: Copyright (c) 2026 YSir. All rights reserved.
  * 原许可证: GNU AGPLv3 (https://www.gnu.org/licenses/agpl-3.0.html)

本派生项目遵循同一许可证（AGPLv3），并在上述原始版权之上叠加当前版本的版权声明（如有）。

当前维护者: YSir (Xiangson)
当前版本: v0.0.1
当前日期: 2026-08-18
```

> **模板提示**：派生项目请把以上三行替换为「{你的名字或团队名} / {你的版本号} / {YYYY-MM-DD}」；原作者、原版本、原日期四行保留不变，严禁删除。

2. 在派生项目的 `SKILL.md` 顶部 YAML frontmatter 中**保留**原作者信息，并可追加「维护者」字段（例如：`maintainer: XXX`）。但原 `author: YSir` 不得删除或改写。

3. 派生项目的许可证必须同样采用 AGPLv3（除非获得 YSir 的书面商业授权）。

---

## 二、元信息分层治理（Meta-Info Layered Governance）

遵循 **wb-skill-release-kit v1.2.5** 的组织标准，元信息按「交付可见性」分为五层治理，**严禁一刀切在所有代码文件重复粘贴**：

### 2.1 强制元信息层（公开/交付材料，必须显式携带）

必须在以下材料头部显式携带统一元信息（至少：作者 / 版本 / 日期 / 版权）：

- `SKILL.md` 顶部 YAML frontmatter（`author` / `version` / `date` / `copyright` 字段）
- `README.md` 顶部
- `CHANGELOG.md` 顶部
- `docs/*.md`（usage / architecture / ops / release / deploy / diagrams）的每一份文档头部
- `LICENSE.md` / `LICENSE.zh-CN.md` / `COPYRIGHT-AND-ATTRIBUTION.md` / `INTERNAL-USE-NOTICE.zh-CN.md`
- GitHub Release Notes 正文

### 2.2 入口脚本元信息层（Strict 必须具备）

以下入口 PowerShell 脚本必须在文件头部保留最小元信息块（作者 / 版本 / 日期 / 版权声明 / 脚本用途 / Purpose）：

- `check_env.ps1`（仓库根）
- `scripts/self_check.ps1`
- `scripts/build_release.ps1`
- `scripts/verify_release.ps1`
- （如存在）`scripts/run_*.ps1`、`scripts/publish*.ps1`

### 2.3 关键 Python 脚本层

以下 Python 生成器或维护脚本，应在文件顶部使用行注释保留轻量元信息头（作者 / 版本 / 日期 / 版权 / Purpose）：

- `scripts/generate_skill_public.py`
- （如存在）`scripts/clean_dist_stage.py` 等

**校验约束**：`scripts/self_check.ps1` 必须校验入口脚本与关键 Python 脚本的头部存在；若缺失、字段缺失或值漂移，直接判定自检**失败**。

### 2.4 模板脚本继承层

- （如存在）`templates/*.template.ps1` / `templates/*.template.py`：头部使用 `{AUTHOR}` / `{VERSION}` / `{DATE}` / `{COPYRIGHT_HOLDER}` 占位符表达，不硬编码当前仓库值。
- 当模板被复制或生成入口脚本时，占位符必须被替换为实际的元信息值。

### 2.5 内部实现层（不强制逐个重复）

- 普通内部模块、辅助函数、一次性实验脚本、纯私有实现文件**不强制**重复完整元信息头。
- 其版本与归属必须能通过 `SKILL.md`、根文档、发布产物或 Git 历史被**追溯**到 YSir（除非该模块显式注明独立的原作者）。

---

## 三、固化锁定声明与修改授权（Frozen Lock）

### 3.1 固化锁定的内容

本项目根据用户明确指令，对以下内容实施**固化锁定**：

1. `SKILL.md`：全文（含 frontmatter 所有字段 + 正文章节结构 + 固化锁定声明段落）；
2. `package.json`：`__frozen` 子对象；`activationEvents`、`contributes`、`engines`、`author`、`publisher` 字段；
3. `src/extension.ts`：`FROZEN_META` 常量对象；`activate` / `deactivate` 函数签名；头部元信息与固化声明；
4. `tsconfig.json`：`__frozen` 子对象；`compilerOptions.target` / `module` / `strict` / `outDir`；
5. `.gitignore`：`node_modules/`、`dist/`、`.env` 关键排除条目；
6. `.vscodeignore`：`.vscode/**`、`node_modules/**`、`dist/**` 关键排除条目；
7. `check_env.ps1`、`scripts/self_check.ps1`、`scripts/build_release.ps1`、`scripts/verify_release.ps1`：退出码约定 + 校验项数量/顺序 + 头部元信息；
8. `docs/diagrams.md`：DiagramProfile 档位（Standard）= 7 张最低图数要求；
9. 本文件 `COPYRIGHT-AND-ATTRIBUTION.md`：章节 1（版权归属）、章节 3（固化锁定）全文。

### 3.2 修改授权流程

**任何对固化锁定内容的修改（增删改）必须遵循以下授权流程：**

```
Step 1: 修改申请人 → 向 YSir 发送显式修改请求
          · 需要说明: 修改原因、影响范围、替代方案评估

Step 2: YSir 书面授权
          · 口头/聊天消息不算；必须有可追溯的书面（邮件/工单/文档签字）

Step 3: 修改人执行修改
          · 在 CHANGELOG.md 追加: 「经 YSir 授权修改 <锁定项>，授权单号 #XXX」

Step 4: self_check / check_env 复核通过
          · 若修改破坏校验脚本逻辑，需同步修改脚本（也需要授权）
```

**未获得书面授权而擅自修改固化项，视为违反本协议；版权保留追究违约与撤销使用权的权利。**

---

## 四、第三方代码与资源归属（Third Party Credits）

| 资源 | 类型 | 原作者 / 来源 | 许可证 | 在本项目中的位置 |
|------|------|--------------|--------|-----------------|
| AGPLv3 许可证文本 | 许可证 | Free Software Foundation, Inc. | GNU AGPLv3 原文 | LICENSE.md 中链接 |
| Node.js / TypeScript | 工具链 | OpenJS Foundation / Microsoft | MIT / Apache 2.0 | devDependencies，不随产物分发 |
| VS Code API 类型 | 类型定义 | Microsoft | MIT | package.json devDependencies |
| PowerShell 7 | 脚本引擎 | Microsoft | MIT | 运行时环境，不打包 |
| Keep a Changelog 格式规范 | 文档规范 | Olivier Lacan | CC BY 4.0 | CHANGELOG.md 结构参考 |
| Semantic Versioning 2.0.0 | 版本规范 | Tom Preston-Werner | CC BY 3.0 | 版本号命名规则 |
| Mermaid 图表语法 | 可视化语法 | Knut Sveidqvist | MIT | docs/diagrams.md 使用 |

本项目**不含**需要随本项目分发的第三方二进制代码资源。所有第三方资源均为工具链、依赖或规范引用，其版权归各自作者所有。

---

## 五、联系方式（For Authorization）

如需申请：
- 商业授权（免除 AGPLv3 Copyleft / 网络服务开源义务）
- 固化锁定内容修改授权
- 署名例外或特殊授权
- 报告版权侵犯或违规使用

请以**书面形式**联系版权持有人：

| 字段 | 值 |
|------|-----|
| 版权持有人 / 作者 | YSir |
| 主项目仓库 | https://github.com/Xiangson/agent-skill-dev-std |
| 报告 Issue | https://github.com/Xiangson/agent-skill-dev-std/issues |

（在联系邮件/工单中请注明：项目名、版本号、用途说明、贵司/主体名。）
