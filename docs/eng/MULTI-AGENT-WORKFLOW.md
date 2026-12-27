---
id: DOC-ENG-MULTI-AGENT-WORKFLOW
title: 多 Agent 并行开发协作规范
status: review
owner: 项目维护者
version: 1.0.0
updated: 2026-12-25
supersedes: null
tags: [agent, parallel, worktree, ownership, integration, workflow]
---

# 多 Agent 并行开发协作规范

> 本文是 [AGENT-WORKFLOW.md](AGENT-WORKFLOW.md) §7 预留的并行扩展：同一项目同时运行多个会写入文件的 Agent 时生效。单人顺序会话仍按 AGENT-WORKFLOW.md 执行。**状态 review：维护者批准前，不据此派发实现任务。**

## 1. 并行安全模型（先读这节）

- 多个实现者写同一工作副本会互相覆盖，且没有冲突检测；subagent-driven-development 实践明确禁止共享状态下的并行实现者。本文不推翻该结论，而是给出满足隔离前提的并行方式。
- 并行三前提，缺一即退回串行：
  1. **物理隔离**：每个实现者一个独立 git worktree + 独立分支，构建产物互不干扰。
  2. **所有权不相交**：每个任务包有明确的文件白名单与禁改区（§3.2），任意两包的白名单交集为空。
  3. **唯一集成者**：只有控制者做合并、接线与共享文件修改；实现者之间不互相合并、不直接改对方文件。
- 跨切面地基（主题 Tokens、多语言框架、数据库 schema、原生桥、依赖清单）必须先行串行完成并冻结接口，再开并行波次；否则并行包会在地基上返工。

## 2. 角色与职责

| 角色 | 数量 | 职责 | 禁止 |
|---|---|---|---|
| 维护者 | 1 | 批准范围/设计/合并/发布；真机 dogfood 反馈；裁决升级问题 | — |
| 控制者（lead 会话） | 1 | 拆包、写 brief、派发、答疑、共享文件与接线、集成、台账、文档同步、CI | 不替实现者写业务代码；修复回原实现者 |
| 实现者 | 每包 1 | 在自己的 worktree 内 RED→GREEN、保存证据、写报告 | 不派子 Agent；不越所有权；不合并 main；不改共享文件 |
| 复核者 | 每包 1，独立 | 对 diff 给出 spec 符合性 + 代码质量双结论 | 不改代码；不由该包实现者兼任 |

- 控制者会话自身的开始/收尾仍按 AGENT-WORKFLOW.md §3、§5。
- 实现者不得再派发子 Agent（含复核者）；复核由控制者统一派发，避免重复复核席位。

## 3. 隔离、所有权与接口

### 3.1 worktree 与分支

- 基线分支：当前为 `feat/task-7-release-candidate`（M1.1 待 dogfood 验收）；维护者批准合并 main 后改用 `main`。基线变化由控制者在台账记录并通知各包。
- 每包创建：`git worktree add ..\lmp-w<包号> -b feat/w<包号>-<slug> <基线分支>`。worktree 放在仓库外（`E:\deepseek-harness\work-workspace\lmp-w*`），`.dart_tool`、`build` 各自独立，避免 Flutter/Gradle 构建互踩。
- 分支命名 `feat/w0-theme-l10n`、`feat/w1-lyrics` 等；commit 沿用 M1 规范（`feat/fix/docs(<包号>): …`）。
- 提交与推送按维护者全局授权由 Agent 自行判断，提交即 push；**合并 main、打 tag、正式发布、改写历史仍需维护者当次批准**（当前冻结，见 STATUS.md）。

### 3.2 文件所有权矩阵（app/ 下，白名单之外即禁改）

| 区域 | 归属 | 规则 |
|---|---|---|
| `core/database/**`（schema、迁移、生成文件） | 控制者独占 | 实现者提接口需求，控制者串行实施并跑迁移测试 |
| `core/di/providers.dart`、`core/router/**` | 控制者独占 | Provider/路由注册由控制者统一接线 |
| `core/theme/**`、`l10n/**` | W0 包独占，交付后冻结 | 后续 API 变更走控制者 |
| `shared/**` | 共享只读 | 确需修改时向控制者申请，由控制者串行修改 |
| `features/<本包功能>/**` | 该包实现者 | 白名单写入；跨 feature 只读消费接口 |
| `android/**`、`pubspec.yaml`、`*.g.dart` 等生成文件 | 控制者独占 | 原生桥、依赖、代码生成串行执行 |
| `docs/qa/reports/<本包报告>` | 该包实现者 | INDEX/STATUS/HANDOFF/CHANGES 只由控制者更新 |

- **越界即停**：实现者发现必须修改禁改区才能完成时，报告 `NEEDS_CONTEXT` 并说明所需接口，由控制者裁决；不顺手改。
- 原生桥/数据库变更是天然的串行插槽：控制者先统一实施（或安排排他窗口），再让依赖它的包并行。

### 3.3 接口契约

- [API.yaml](../arch/API.yaml) 是模块接口权威。包间接口在 brief 中以 consumes/produces 写死签名；任何变更经控制者同步 API.yaml 后通知受影响包。
- collections 写队列只经 player 的 QueueService、写分类只经 library 的 ClassificationService（docs/arch/ARCHITECTURE.md §4），并行不改变单一写入口规则。
- 业务对象用稳定 ID；新增 Drift 表/列必须有迁移计划与迁移测试（docs/arch/ARCHITECTURE.md §5、docs/arch/DATA.md）。

## 4. 调度循环（控制者执行）

1. **拆包与 brief**：每包一份自包含 brief——目标、文件白名单/禁改区、consumes/produces 接口、失败测试清单、验收命令、报告路径。存 `.superpowers/sdd/<计划名>/<包号>-brief.md`。brief 是该包唯一需求来源，不让实现者读整份计划或会话历史。
2. **派发**：互不依赖的包在**同一消息内**并行派发（DSH `subagent`，并发上限 8）；派发词只含：一句定位 + brief 路径 + 上游已交付接口 + 报告契约。显式指定模型（§6）。
3. **报告**：实现者把完整报告写入 `<包号>-report.md`，回传仅四选一状态 + 提交哈希 + 一行测试摘要 + 顾虑：
   - `DONE`：进入复核；`DONE_WITH_CONCERNS`：控制者先读顾虑再复核；`NEEDS_CONTEXT`：控制者补上下文/裁决后重派；`BLOCKED`：控制者介入，同一阻塞 3 轮未解升级维护者。
4. **复核**：控制者把 `git diff <基线哈希>..<HEAD>` 落成 diff 文件，派独立复核者；输入 = brief + report + diff 文件 + 全局约束。双结论缺一不可：spec 符合性 ✅/❌，质量 Critical/Important/Minor。
5. **修复环**：spec ❌ 或 Critical/Important 回**原实现者**修复，最多 3 轮；每轮以定向复核收尾。超限由控制者裁决并记台账，不带病集成。
6. **集成**：控制者按波次顺序把包分支合入集成分支，跑全量门禁 + CI；冲突由控制者仲裁。集成后抽查跨包接缝（接口调用、路由、主题、l10n）。
7. **台账**：每步写 `.superpowers/sdd/<计划名>/progress.md`：包号/分支/基线哈希/状态/复核结论/遗留与裁决。上下文压缩或换会话后，以台账 + `git log` 为准恢复，不重派已完成包。

## 5. 门禁与证据

- **先方案后编码**：每包的设计与范围未获维护者批准不派发（CONTRIBUTING.md §3.1 与根 AGENTS.md）。
- 每包门禁：`dart format`、`flutter analyze`、必要的 `dart run build_runner build`、相关测试全绿；RED→GREEN 顺序与证据要求见 [TEST-PLAN.md](TEST-PLAN.md)。
- 集成门禁：全量 Flutter 测试 + 原生单测 + lintDebug/lintRelease + release 构建 + CI 全绿；真机矩阵项未测必须标未测。
- 任何通过声明附实际命令输出与退出码；证据与调试数据分离，提交前清理无验收价值的调试文件（TEST-PLAN.md §7）。
- 当前冻结：不合并 main、不打 tag、不正式分发，直到维护者明确批准。

## 6. 模型选择与成本

- 机械实现（1–2 文件、规格完整）用便宜快速模型；多文件集成、仲裁、终审用最强可用模型；复核按 diff 规模与风险选档。
- 派发时用 `list_subagent_models` 查可用路由并**显式指定模型**，避免默认继承会话最贵模型。
- 控制者上下文只保留调度与裁决；大产物（diff、报告、日志）一律走文件路径，不贴进会话。

## 7. 恢复与失败处理

- worktree 损坏/丢失：以台账 + `git log` 恢复已完成包；未提交改动视为丢失，重派该包未完成部分。
- 控制者会话结束：按 [templates/HANDOFF.md](../templates/HANDOFF.md) 交接，台账路径与在途包状态写入 HANDOFF。
- 实现者之间出现接口分歧：停止各自修改，报控制者按 API.yaml 裁决；裁决记台账。

## 8. 与其他文档的关系

- [AGENT-WORKFLOW.md](AGENT-WORKFLOW.md)：控制者单会话流程继续适用；本文是其 §7 条件触发后的扩展。
- subagent-driven-development skill：任务循环、复核、修复环的方法来源；本文把其“禁止并行实现者”细化为“隔离 worktree + 不相交所有权 + 唯一集成者下可并行”。
- 具体波次与任务包：[2026-12-25-multi-agent-parallel-waves.md](../superpowers/plans/2026-12-25-multi-agent-parallel-waves.md)。