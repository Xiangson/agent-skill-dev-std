# 可视化图集 / Diagrams Atlas

> **作者**: YSir
> **版本**: v0.0.1
> **日期**: 2026-08-14
> **版权**: Copyright (c) 2026 YSir. All rights reserved.
> **许可**: GNU AGPLv3
> **DiagramProfile**: `Standard`（标准配）
> **协同文档**: [architecture-and-flow.md](./architecture-and-flow.md)（图文一一对应）

---

## 文档说明

### 图集档位说明

| DiagramProfile | 中文别名 | 本仓库适配 | 最少图数要求 |
|----------------|---------|-----------|-------------|
| `Minimal` | 最低配 | 不适用（本项目是标准模板） | 架构图 + 主流程图（2 张） |
| `Standard` | **标准配** | ✅ **本仓库当前档位** | 架构图 + 主流程图 + 业务泳道图 + 时序图 + 阶段图/甘特图 + **至少 2 张业务模板图**（合计 ≥ 7 张） |
| `Advanced` | 高复杂度配 | 可在后续复杂业务 Skill 派生时升级 | Standard + 状态机/决策图 + ≥4 张业务模板图（含可信度矩阵/升级路径） |

### Trae Mermaid 兼容基线

本文件所有图表严格遵循 Trae 渲染保守语法：
- ✅ 优先使用 `graph TB`、`sequenceDiagram`
- ❌ 不使用 `%%{init: ...}%%` 动态配置
- ❌ 不使用 `classDef` / `class` 自定义样式类
- ❌ 不使用复杂边标签与尖括号占位符 `<...>`
- ❌ 不依赖 `stateDiagram-v2`（用 `graph TB` 替代状态表达）

---

## 图 1：交付物结构图（仓库总览）

```mermaid
graph TB
    ROOT["agent-skill-dev-std/<br/>项目根"]

    SK["SKILL.md<br/>[固化] Skill 权威规范"]
    SKP["SKILL_PUBLIC.md<br/>[生成] 对外公开版"]
    RD["README.md<br/>[固化] 薄入口 + 导航"]
    CL["CHANGELOG.md<br/>[固化结构] 变更记录"]

    DOCS["docs/<br/>八件套文档（6 份）"]
    USAGE["usage.md<br/>使用说明 + FAQ"]
    ARCH["architecture-and-flow.md<br/>架构与流程（本文协同）"]
    OPS["operations-runbook.md<br/>运维 Runbook"]
    REL["release.md<br/>发布基线"]
    PUB["publish-deploy-handbook.md<br/>端到端部署手册"]
    DIA["diagrams.md<br/>本文件（可视化图集）"]

    SCR["scripts/<br/>发布链脚本"]
    SC1["self_check.ps1<br/>39 项门禁（新增 FILE-16 + SCRIPT-05）"]
    SC2["build_release.ps1<br/>ZIP + SHA256"]
    SC3["verify_release.ps1<br/>SHA256 校验"]
    SC4["generate_skill_public.py<br/>公开版生成器"]
    SC5["release-file-policy.psd1<br/>白名单单一源"]

    SRC["src/<br/>VS Code 扩展源码"]
    EXT["extension.ts<br/>[固化入口] activate/deactivate"]

    PKG["package.json<br/>[固化] 扩展清单"]
    TS["tsconfig.json<br/>[固化] TS 编译配置"]

    DIST["dist/<br/>发布产物"]
    ZIP["{slug}-{ver}.zip<br/>离线部署包"]
    SHA["{slug}-{ver}.zip.sha256<br/>哈希校验"]

    LIC["LICENSE* + COPYRIGHT*<br/>[固化] 版权文件 x4"]
    ENV[".env.example / .gitignore / .vscodeignore<br/>[固化结构]"]
    CE["check_env.ps1<br/>[固化] 环境自检"]

    ROOT --> SK
    ROOT --> SKP
    ROOT --> RD
    ROOT --> CL
    ROOT --> DOCS
    ROOT --> SCR
    ROOT --> SRC
    ROOT --> PKG
    ROOT --> TS
    ROOT --> DIST
    ROOT --> LIC
    ROOT --> ENV
    ROOT --> CE

    DOCS --> USAGE
    DOCS --> ARCH
    DOCS --> OPS
    DOCS --> REL
    DOCS --> PUB
    DOCS --> DIA

    SCR --> SC1
    SCR --> SC2
    SCR --> SC3
    SCR --> SC4
    SCR --> SC5

    SRC --> EXT

    DIST --> ZIP
    DIST --> SHA
```

---

## 图 2：交付链路总览图（Strict 端到端）

```mermaid
graph TB
    S[("<b>阶段 P0-P1</b><br/>源代码仓库<br/>Agent/Skill 代码 + 文档")]

    C("<b>阶段 P1 门禁</b><br/>check_env.ps1<br/>12/12 PASS")
    D("<b>阶段 P2</b><br/>docs 分层收敛<br/>八件套 + SKILL_PUBLIC")
    B("<b>阶段 P3 构建</b><br/>build_release.ps1<br/>ZIP + SHA256")
    T("<b>阶段 P4-1</b><br/>git push main<br/>+ 打主发布 Tag")
    R("<b>阶段 P4-2</b><br/>GitHub Release<br/>上传 Assets")
    DL("<b>阶段 P4-3</b><br/>下载 ZIP + SHA256<br/>（用户侧）")
    V("<b>阶段 P4-4 校验</b><br/>verify_release.ps1<br/>OK: SHA256")
    WB("<b>阶段 P4-5 部署</b><br/>首选: deploy_to_workbuddy.ps1（8 层自动探测）<br/>WORKBUDDY_RUNTIME_ROOT/skills/{slug}")
    U("<b>验收</b><br/>按 SKILL.md 使用<br/>运行知识加工与交付")

    S --> C
    C -- PASS --> D
    C -- FAIL --> X1((终止: 修复环境))
    D --> B
    B --> T
    T --> R
    R --> DL
    DL --> V
    V -- OK --> WB
    V -- FAIL --> X2((终止: 重下或撤回 Release))
    WB --> U
```

---

## 图 3：业务泳道图（四泳道 - 组织标准）

**泳道名称（固化，不得删除）**：维护者 / 执行环境 / GitHub / WorkBuddy

```mermaid
graph TB
    subgraph LANE1["泳道 1：维护者（Developer / Maintainer）"]
        A1["1. 需求/变更触发<br/>（Issue / 新功能）"]
        A2["2. 编写代码 + 文档<br/>SKILL.md + docs/"]
        A3["3. 本地运行门禁<br/>self_check.ps1<br/>（39/39 PASS 为通过）"]
        A4["8. 下载 Release Assets<br/>（手动或 gh CLI）"]
        A9["10. 验收 & 冒烟测试<br/>（check_env + 基本命令）"]
    end

    subgraph LANE2["泳道 2：执行环境（本地 PowerShell / Node）"]
        B1["4. 执行 check_env<br/>→ 构建 ZIP + SHA256"]
        B2["5. 校验产物<br/>verify_release.ps1"]
        B5["9. SHA256 二次校验<br/>（用户侧，部署前）"]
    end

    subgraph LANE3["泳道 3：GitHub（远程仓库 + Release）"]
        C1["6. git push origin main<br/>+ tag skill/{slug}/v{ver}"]
        C2["7. 创建 Release<br/>上传 2 个 Assets<br/>(ZIP + SHA256)"]
        C3["Release Page 可见<br/>latest 标记"]
    end

    subgraph LANE4["泳道 4：WorkBuddy（目标运行平台）"]
        D1["11. 导入 ZIP<br/>（技能管理 → 导入）"]
        D2["12. 解压到标准目录（变量化公式）<br/>WORKBUDDY_RUNTIME_ROOT/skills/{slug}/<br/>示例: D:/Users/YS/.workbuddy/skills/{slug}/（8 层自动探测）"]
        D3["13. 技能注册成功<br/>→ 可被用户调用"]
    end

    A1 --> A2
    A2 --> A3
    A3 -- PASS --> B1
    B1 --> B2
    B2 -- OK --> C1
    C1 --> C2
    C2 --> C3
    C3 --> A4
    A4 --> B5
    B5 -- OK --> D1
    D1 --> D2
    D2 --> D3
    D3 --> A9
```

---

## 图 4：VS Code 扩展激活动时序图

```mermaid
sequenceDiagram
    participant User as 用户
    participant IDE as IDE<br/>（Trae / Codex / VS Code）
    participant Pkg as package.json
    participant Ext as src/extension.ts<br/>activate()
    participant Terminal as 集成终端
    participant PS as PowerShell 脚本<br/>check_env / build_release

    User->>IDE: 启动 IDE
    IDE->>Pkg: 加载 contributes.commands<br/>（注册 5 条命令到面板，含 deployToWorkBuddy）
    IDE-->>User: 等待用户触发命令

    User->>IDE: Ctrl+Shift+P<br/>执行「Run 发布链自检」
    IDE->>Pkg: 匹配 activationEvents<br/>onCommand:*.runSelfCheck
    Pkg->>Ext: 首次触发 → 懒激活 activate()

    activate Ext
    Ext->>Ext: 输出固化日志（3 行，禁止删除）<br/>[agent-skill-dev-std] v0.0.1 activated
    Ext->>Ext: registerCommand × 5<br/>（helloWorld/createSkill/runSelfCheck/buildRelease/**deployToWorkBuddy**）
    Ext->>Terminal: createTerminal<br/>name=AgentSkillStd: 发布链自检
    Ext->>PS: 运行 check_env.ps1
    PS-->>Terminal: 输出 12 项 PASS/FAIL
    Terminal-->>User: 实时日志展示
    deactivate Ext

    User->>IDE: 执行「构建发布包」
    IDE->>Ext: 已激活 → 直接调用 handler
    activate Ext
    Ext->>Terminal: createTerminal
    Ext->>PS: build_release.ps1<br/>-RepoSlug xxx -Version yyy
    PS-->>Terminal: dist/*.zip + *.sha256 生成成功
    deactivate Ext
```

---

## 图 5：里程碑阶段甘特图（P0 → P4）

```mermaid
graph TB
    subgraph P0["<b>P0 · 环境就绪</b><br/>预计 30 分钟"]
        P01["安装 Python 3.9+<br/>安装 Node.js 16+<br/>安装 PowerShell 5.1+"]
        P02["git clone 仓库<br/>npm install<br/>Copy-Item .env.example .env"]
        P03["运行 check_env.ps1<br/>（12/12 PASS）"]
    end

    subgraph P1["<b>P1 · 代码就绪</b><br/>预计 几小时 ~ 几天（因 Skill 复杂度）"]
        P11["编写 SKILL.md 规范<br/>+ package.json 扩展注册"]
        P12["实现 src/extension.ts<br/>业务命令与逻辑"]
        P13["TypeScript 编译（无 Error）<br/>npm run compile"]
    end

    subgraph P2["<b>P2 · 文档八件套</b><br/>预计 2-4 小时"]
        P21["README + CHANGELOG 定稿<br/>薄入口 + 变更记录"]
        P22["docs/usage.md + FAQ<br/>docs/architecture-and-flow.md"]
        P23["docs/operations-runbook.md<br/>docs/release.md 基线"]
        P24["docs/publish-deploy-handbook.md<br/>docs/diagrams.md（本文件 7 张图）"]
        P25["运行 generate_skill_public.py<br/>生成 SKILL_PUBLIC.md"]
    end

    subgraph P3["<b>P3 · 发布链闭环</b><br/>预计 10 分钟"]
        P31["运行 self_check.ps1<br/>（39/39 PASS = 门禁通过，新增 FILE-16 + SCRIPT-05）"]
        P32["build_release.ps1 → ZIP<br/>+ SHA256（dist/ 输出）"]
        P33["verify_release.ps1 二次校验"]
        P34["人工解压 ZIP 检查目录层级<br/>（SKILL.md 在第一层）"]
    end

    subgraph P4["<b>P4 · 发布与部署验收</b><br/>预计 15 分钟"]
        P41["git commit + push main<br/>+ 打主发布 Tag 并 push"]
        P42["GitHub Web UI 创建 Release<br/>上传 2 个 Assets"]
        P43["用户侧: 下载 + 校验 SHA256"]
        P44["WorkBuddy 导入 ZIP → 验收<br/>（按阶段五清单）"]
    end

    P0 --> P1
    P1 --> P2
    P2 --> P3
    P3 --> P4
```

---

## 图 6：业务模板图 1 - 发布文件命名规范与目录映射

```mermaid
graph TB
    subgraph NAMING["<b>左：文件命名规范</b>"]
        RULE1["<b>主发布 Tag 公式</b><br/>skill/{REPO_SLUG}/v{VERSION}<br/>示例：skill/agent-skill-dev-std/v0.0.1"]
        RULE2["<b>ZIP 命名公式</b><br/>{REPO_SLUG}-{VERSION}.zip<br/>示例：agent-skill-dev-std-0.0.1.zip"]
        RULE3["<b>SHA256 命名公式</b><br/>{REPO_SLUG}-{VERSION}.zip.sha256<br/>示例：agent-skill-dev-std-0.0.1.zip.sha256"]
        RULE4["<b>WorkBuddy 安装路径公式</b><br/>WORKBUDDY_RUNTIME_ROOT\skills\{REPO_SLUG}\（变量化，不再硬编码盘符）<br/>具体示例：D:\Users\YS\.workbuddy\skills\agent-skill-dev-std\（示例，实际路径由 8 层自动探测决定）"]
    end

    subgraph MAPPING["<b>右：ZIP 内部结构 ↔ 安装目录映射</b>"]
        ZIP_ROOT["ZIP 内部第一层<br/>（无嵌套）"]
        FILE1["SKILL.md"]
        FILE2["README.md"]
        FILE3["docs/"]
        FILE4["scripts/"]
        FILE5["src/extension.ts"]
        FILE6["check_env.ps1"]
        FILE7["package.json"]
        FILE8["LICENSE.md 等版权文件"]

        INSTALL["WorkBuddy 安装目录<br/>公式: WORKBUDDY_RUNTIME_ROOT\skills\{REPO_SLUG}\<br/>示例: D:\Users\YS\.workbuddy\skills\agent-skill-dev-std\（示例，实际路径由 8 层自动探测决定）"]
        I1["SKILL.md（必须在此层）"]
        I2["README.md"]
        I3["docs/"]
        I4["scripts/"]
        I5["src/extension.ts"]
        I6["check_env.ps1"]
        I7["package.json"]
        I8["LICENSE* / COPYRIGHT*"]
    end

    RULE2 --> ZIP_ROOT
    RULE4 --> INSTALL

    ZIP_ROOT --> FILE1
    ZIP_ROOT --> FILE2
    ZIP_ROOT --> FILE3
    ZIP_ROOT --> FILE4
    ZIP_ROOT --> FILE5
    ZIP_ROOT --> FILE6
    ZIP_ROOT --> FILE7
    ZIP_ROOT --> FILE8

    FILE1 == 1:1 解压 ==> I1
    FILE2 == 1:1 解压 ==> I2
    FILE3 == 1:1 解压 ==> I3
    FILE4 == 1:1 解压 ==> I4
    FILE5 == 1:1 解压 ==> I5
    FILE6 == 1:1 解压 ==> I6
    FILE7 == 1:1 解压 ==> I7
    FILE8 == 1:1 解压 ==> I8
```

---

## 图 7：业务模板图 2 - 事件升级路径（阈值/硬触发器/冷却）

```mermaid
graph TB
    Start["<b>事件源</b><br/>发布链/部署/运行时出现异常"]

    L1["<b>L1 · 日志观察</b><br/>（1 分钟内）<br/>阈值: 单条 WARNING<br/>冷却: 同一异常 10 分钟内重复 3 次才升级"]
    L1_ACTIONS["<b>L1 动作</b><br/>1. 记录日志 + 控制台输出<br/>2. 不告警，不回滚<br/>3. 等待自然恢复"]
    L1 --> L1_ACTIONS

    L2["<b>L2 · 本地干预</b><br/>（5 分钟内）<br/>硬触发器: self_check 1-6 项 FAIL<br/>冷却: 同一 FAIL 重复 2 次升级 L3"]
    L2_ACTIONS["<b>L2 动作</b><br/>1. 运行 check_env.ps1 定位<br/>2. 修复环境（重装 Python/Node）<br/>3. 清缓存：rm node_modules out dist<br/>4. 重跑 self_check"]
    L1_ACTIONS --> L2
    L2 --> L2_ACTIONS

    L3["<b>L3 · 回滚 WorkBuddy</b><br/>（15 分钟 SLA）<br/>硬触发器: P1/P0 级故障<br/>· WorkBuddy 导入后崩溃<br/>· SHA256 校验失败<br/>冷却: 无，必须立即执行"]
    L3_ACTIONS["<b>L3 动作</b><br/>1. WorkBuddy 卸载 v0.0.1<br/>2. 导入上一版本 ZIP（若无则暂用「无 Skill」）<br/>3. 同步邮件/群通知用户"]
    L2_ACTIONS --> L3
    L3 --> L3_ACTIONS

    L4["<b>L4 · 回滚 Release + 仓库</b><br/>（30 分钟 SLA）<br/>硬触发器: Release Assets 损坏<br/>或 主分支编译 100% 失败<br/>冷却: 无"]
    L4_ACTIONS["<b>L4 动作</b><br/>1. GitHub Release → 标记 Pre-release<br/>2. 上一版本 → 取消 Pre-release（设 Latest）<br/>3. git revert 坏提交<br/>4. 发布公告 + 在 Release Notes 顶部追加「版本撤回声明」"]
    L3_ACTIONS --> L4
    L4 --> L4_ACTIONS

    END["<b>事件结束</b><br/>修复验证通过<br/>或 新版本发布<br/>→ 回到 L1 观察态"]
    L4_ACTIONS --> END
```

---

## 附录：图集覆盖矩阵（Standard 档位验证）

| Standard 档位要求 | 对应图编号 | 是否覆盖 |
|------------------|-----------|---------|
| 架构图 | 图 1（交付物结构图） | ✅ |
| 主流程图 | 图 2（交付链路总览） | ✅ |
| 业务泳道图（四泳道固定） | 图 3（维护者/执行环境/GitHub/WorkBuddy） | ✅ |
| 时序图 | 图 4（扩展激活动时序） | ✅ |
| 阶段图或甘特图 | 图 5（P0-P4 里程碑阶段图） | ✅ |
| 业务模板图（命名规范/目录映射/可信度矩阵/升级路径等至少 2 张） | 图 6（命名规范 + 目录映射）<br/>图 7（升级路径：阈值/硬触发器/冷却） | ✅ × 2 |

**合计**：架构 + 流程 + 泳道 + 时序 + 阶段 + 2 模板 = **7 张** ✅ Standard 档位最低要求满足。
