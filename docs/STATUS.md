# 状态板

> 更新时间：2026-12-25。当前以 M1.1 真机 dogfood 反馈为最高优先级；Task 7 的合并与发布仍冻结。

| 项 | 状态 | 下一步 |
|---|---|---|
| M0 / 设计深化 / Flutter 技术方案 | 已批准 | 无方案变更先走维护者确认 |
| Flutter M1 Task 1–7 | 实现与发布候选验证已完成；**尚未合并 `main`** | 保留为安全基线，不因 M1.1 单独合并 Task 6/7 |
| M1.1 体验救火 | 已按批准方案完成 4 项修改：`scanAll` 不再预先全库 offline、resume 不自动全扫、在途重复扫描合并、点歌等待引擎并按当前列表入队、首屏移除流派平铺并降噪 | **等待维护者用 3 分钟 dogfood 清单反馈；有卡点继续小步修复，不顺再合并** |
| 自动验证 | Flutter **287/287**、原生 XML **33/33**、analyze、lintDebug/lintRelease、release 构建均通过 | 维护者反馈后独立复核与 CI |
| 真机 dogfood 包 | `0.2.0+4` 已覆盖安装到 Xiaomi 2201122C（Android 15），未清库；已验证首屏无胶囊、第一首可播、下一首为列表第二首、切回不重扫 | 包：`.tools/minusic-m11-0.2.0+4.apk`（SHA-256 `BD612ACA1B2BC28732AF75859A06E4BC3C1B5224287D23C8EA357C300A3968C6`） |
| GitHub | 分支 `feat/task-7-release-candidate`，M1.1 提交 `77fcdbb` 已推送；CI `51768233604` **success 全绿** | 不合并 `main`、不打 tag、不正式分发，直到维护者确认 |
| 多 Agent 并行开发 | 协作规范与 M2 波次计划已交付（review，待批准） | 维护者批准范围后按 MULTI-AGENT-WORKFLOW 启动；main 合并仍冻结 |

权威报告：`docs/qa/reports/2026-12-25-m11-ux-firefighting.md`；交接：`docs/HANDOFF.md`；证据：`docs/qa/evidence/MANIFEST.md`。

验证边界：本轮未重新跑千级曲库、SAF 全链路、TalkBack、蓝牙断连、API 26–34 实体机；这些保留 Task 7 的边界，不新增通过声明。
