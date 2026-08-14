# 内部使用注意事项（Internal Use Notice）

> **作者**: YSir
> **版本**: 0.0.1
> **日期**: 2026-08-14
> **版权**: Copyright (c) 2026 YSir. All rights reserved.
> **适用范围**: 本团队 / 本组织 内部使用本项目或其派生 Skill 时的强制注意事项
> **外部文件协同**: [LICENSE.zh-CN.md](./LICENSE.zh-CN.md) / [COPYRIGHT-AND-ATTRIBUTION.md](./COPYRIGHT-AND-ATTRIBUTION.md)

---

## 0. 文档适用范围

本文档是**内部使用操作指南**，不修改 LICENSE 的法律效力，但规定「在组织内部如何合规使用 AGPLv3 项目」的具体执行动作。任何在组织内使用、部署、派生 Agent Skill Dev Standard 或其派生 Skill 的开发者、运维、发布负责人，均必须遵守。

---

## 1. AGPL 触发边界（内部使用的安全边界）

AGPLv3 的「网络服务开源义务」**不适用于组织内部纯自用**（网络访问范围仅组织内部员工/成员，不对外部公众开放）。但以下情况属于**会触发 AGPL 义务的边界外场景**，需要团队领导与法务提前评估：

| 场景 | 是否触发 AGPL 网络开源义务？ | 说明 |
|------|---------------------------|------|
| 仅组织内网部署，员工使用（VPN 访问也算内部） | ❌ **不触发** | AGPL 仅要求对「通过网络访问该服务的用户」公开源码，内部用户是授权使用者，可事后提供 |
| 对外部客户开放 SaaS 服务（如：部署到公网，客户账号登录使用） | ✅ **强烈触发** | 必须向所有外部客户公开完整对应源代码，包含你所有的修改 |
| 作为 Trae / Codex IDE 插件，安装在员工本地电脑使用 | ❌ **不触发** | 单机安装不是网络服务，按普通 GPL 场景处理 |
| 作为 WorkBuddy 技能，组织内部群机器人调用 | ⚠️ **按群成员范围判定**：群内全是内部员工 → 不触发；群中有外部客户或合作伙伴 → 触发 |
| 将修改后的 Skill 作为 GitHub Actions / 远程 CI 服务运行 | ⚠️ **触发**：若对外部 PR 运行并提供服务，需要公开源码 | 若仅组织内部仓库 CI → 不触发 |

### 1.1 边界内（不触发）场景仍需遵守的规则

即使不触发「网络开源义务」，仍必须遵守 AGPL 的 Copyleft 基本要求：

1. **不得删除署名**：所有 Skill 必须保留 YSir 作者、版本、日期、版权四字段。
2. **内部再分发必须保留许可**：若你把 Skill 发给另一个同事或另一个部门，必须附带 LICENSE.md / COPYRIGHT 文件。
3. **修改记录保留**：内部修改也建议在 CHANGELOG.md 中记录（便于合规追溯）。

---

## 2. 发布前合规 Checklist（Mandatory Before Release）

**任何本项目或其派生 Skill，在发布（包括内部版发布和外部发布）之前，发布负责人必须逐项打勾并留痕（例如写在发布工单中）：**

- [ ] **署名检查**：`SKILL.md` / `README.md` / `docs/*.md` 的头部元信息字段都包含正确的：
  - 作者 = YSir（原始项目部分）
  - 版本 = 本次发布版本号
  - 日期 = 实际发布当日 YYYY-MM-DD
  - 版权 = Copyright (c) YYYY YSir
- [ ] **固化项检查**：本次发布未修改 COPYRIGHT-AND-ATTRIBUTION.md 章节 1 和章节 3；若修改，已获得 YSir 书面授权并在 CHANGELOG 记录授权单号。
- [ ] **派生声明检查**：若是派生 Skill，`COPYRIGHT-AND-ATTRIBUTION.md` 中已追加本声明模板章节 1.3 的派生声明块。
- [ ] **许可证检查**：所有本项目文件 + 你新增的派生文件，都使用 AGPLv3（除非申请到商业授权并提供书面证明）。
- [ ] **外部链接泄露检查**：`.env`、`*.key`、私有 token 未被打包进 ZIP / VSIX / dist 产物（已由 build_release.ps1 的排除模式 + .gitignore 双重保护，但仍需人工抽检）。
- [ ] **SKILL_PUBLIC.md 生成**：若本次发布含对外交付或 GitHub Release，已运行 `scripts/generate_skill_public.py` 生成公开版并确认无敏感信息泄露。
- [ ] **DiagramProfile 匹配**：`SKILL.md` 中 `diagram_profile` 与 `docs/diagrams.md` 实际图数量一致（Standard 档位至少 7 张）。
- [ ] **自检门禁**：`scripts/self_check.ps1` 严格 37/37 PASS；任何 FAIL 已修复，不得带病发布。
- [ ] **AGPL 触发判定**：已根据章节 1 的表格判定本次部署是否触发网络开源义务；如果触发，源码公开方式与位置已规划并在 release notes 中注明。

---

## 3. 标准发布与部署流程（组织内部强制流程）

```
Step 1: 代码冻结（T-24h）
  │
  ├─ 1.1 运行 `.\scripts\self_check.ps1` → 37/37 PASS
  ├─ 1.2 人工走查「合规 Checklist」章节 2
  └─ 1.3 若有派生声明 → PR review COPYRIGHT-AND-ATTRIBUTION.md 新增段
        │
Step 2: 本地构建（T-4h）
  │
  ├─ 2.1 `python scripts\generate_skill_public.py` （仅对外发布）
  ├─ 2.2 `.\scripts\build_release.ps1 -RepoSlug xxx -Version yyy`
  ├─ 2.3 人工解压 ZIP → 验证 SKILL.md 位于第一层根目录
  └─ 2.4 `.\scripts\verify_release.ps1`
        │
Step 3: GitHub 发布（T-0h）
  │
  ├─ 3.1 `git push origin main`
  ├─ 3.2 打主 Tag: `skill/{slug}/v{ver}` 并 push
  ├─ 3.3 Release Assets 上传 ZIP + SHA256（2 个文件）
  └─ 3.4 Release Notes 包含：署名 + Validation + Deploy 段（见 docs/release.md 模板）
        │
Step 4: WorkBuddy 部署（T+1h）
  │
  ├─ 4.1 从 Release 下载 ZIP + SHA256 → 重新运行 verify_release.ps1（再次校验，不可跳过）
  ├─ 4.2 卸载旧版本（如有） → 导入新 ZIP
  ├─ 4.3 在安装目录运行 `.\check_env.ps1`
  └─ 4.4 冒烟测试：至少执行 1 条 Skill 命令验证可用
        │
Step 5: 交付归档（T+1工作日）
  │
  ├─ 5.1 把本次版本的 ZIP + SHA256 + Release Notes 上传到组织内网制品库
  ├─ 5.2 把合规 Checklist 的打勾结果写入交付工单
  └─ 5.3 在团队 wiki 记录版本号 + 部署日期 + 部署负责人
```

---

## 4. 禁止事项（Red Lines）

**组织内部成员，严禁执行以下任何操作。任何违反视为严重合规问题：**

| 编号 | 禁止事项 | 违反后果 |
|------|---------|---------|
| PR-1 | 用组织名、公司名、GitHub Owner 或任何个人姓名**替换**「YSir」作者/版权字段 | 版权违约，所有分发立即停止 |
| PR-2 | 删除 SKILL.md / README / docs 的头部元信息，或在未获授权时修改固化锁定内容 | 自检直接 FAIL，禁止发布 |
| PR-3 | 将本项目以**非 AGPLv3**许可证对外分发（包括卖给客户、与专有代码混合二进制分发） | 违反 AGPL，版权持有人有权要求源代码公开与法律赔偿 |
| PR-4 | 将 `.env` / GITHUB_TOKEN / API 密钥等敏感信息**打进 ZIP / VSIX / 公开 Git** | 立即吊销泄露密钥 + 追责；发布必须撤回 |
| PR-5 | 在未获得商业授权的情况下，将修改版对**外部客户 / 公网**以 SaaS/API 方式提供服务，且**不公开修改版源代码** | AGPL 违约，必须在 72 小时内公开源码或停止服务 |
| PR-6 | 把 v0.0.1 的 Skill 冒充为「自研无开源」向客户或审计汇报 | 合规欺诈；内部审计一旦发现按严重违规处理 |
| PR-7 | 手动修改 `dist/` 中的 ZIP 内容后再分发（不通过 build_release.ps1 重新构建） | 哈希不匹配，部署流程直接拒绝 |

---

## 5. 员工与承包商告知（Onboarding Notice）

所有新加入本团队、需要使用或修改本 Skill 系列项目的成员，必须在入职/接入项目首周：

1. 阅读并理解：
   - [LICENSE.md](./LICENSE.md)（至少阅读 Preamble + Commercial Licensing 两段）
   - [LICENSE.zh-CN.md](./LICENSE.zh-CN.md)（全文）
   - [COPYRIGHT-AND-ATTRIBUTION.md](./COPYRIGHT-AND-ATTRIBUTION.md)（至少章节 1 + 章节 3）
   - 本文件（INTERNAL-USE-NOTICE.zh-CN.md）全文
2. 签署「开源合规确认回执」（内部工单模板），确认已知晓 AGPL 触发边界、禁止事项与署名规则。
3. 由 Tech Lead 走查 1 次完整发布流程（章节 3）。

---

## 6. 常见合规疑问（FAQ）

**Q1: 我们把这个模板二次开发后「只给公司内部用」，需要公开我们的业务代码吗？**
A: **不需要**。AGPL 只对「让外部公众通过网络访问修改版」的场景触发源码义务。纯内部使用是安全区。但仍需保留署名（PR-1 不得违反）。

**Q2: 我们把修改后的 Skill 发给了客户的 IT 部门，让他们在客户内网部署，这算分发吗？**
A: **算分发**。因此必须确保：
   - 附带完整 LICENSE + COPYRIGHT 文件
   - 告知客户这是 AGPL 项目
   - 如果你给的是你修改后的版本，客户有权向你索取修改版的源码
   - 若客户不希望触发自己的 AGPL 义务（即客户不想公开他们在你基础上的再次修改），客户需要和 YSir 谈商业授权（你可以协助引荐）

**Q3: 员工离职了，他写的业务代码版权归公司还是 YSir？**
A: 两个层面分开：
   - **原始模板**部分：版权永远是 YSir（章节 1.1）
   - **员工在受雇期间新增的业务代码**：按公司劳动合同和职务作品规则归属公司（通常是公司）；但整个组合作品在分发时整体仍受 AGPLv3 约束，不得单独剥离 YSir 的署名。

**Q4: 我想把某个已固化的发布链脚本改成用 Python 重写，可以吗？**
A: **若未获授权：不可以**。固化脚本属于 COPYRIGHT-AND-ATTRIBUTION.md 章节 3.1 第 7 项锁定内容。按 3.2 流程向 YSir 申请书面授权后再改。

**Q5: 合规审核要求我们提供「OSS 使用清单」，这个项目该如何登记？**
A: 按以下格式登记：
| OSS 名称 | 版本 | 许可证 | 版权持有人 | 用途 | 链接 |
|----------|------|--------|-----------|------|------|
| Agent Skill Dev Standard | 0.0.1 | AGPL-3.0 | YSir | Agent/Skill 开发基盘模板 | https://github.com/Xiangson/agent-skill-dev-std |

---

## 7. 固化声明

本文档章节 1（AGPL 触发边界）、章节 2（发布前 Checklist）、章节 4（禁止事项）属于**固化内容**，纳入 wb-skill-release-kit 组织标准的锁定范围。非经 YSir 显式书面授权，严禁修改禁止事项列表或削弱合规 Checklist 的检查项。
