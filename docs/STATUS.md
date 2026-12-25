# 状态板

> 更新时间：2026-12-25。单一进度真相；细节与证据见 `docs/qa/reports/2026-12-25-flutter-task7-release-candidate.md`。

| 项 | 状态 | 下一步 |
|---|---|---|
| M0 决策与真机验证 | 已批准（部分真机验证项在 M1 各任务中继续覆盖） | - |
| 设计深化 | 当前视觉与交互基线已确认并落地 | 仅维护者批准后再改方案 |
| Flutter 技术方案 | 已批准 | Task 1–7 实现已完成 |
| Flutter M1 开发（Task 1–6） | 已完成；Task 6 精简设置与本地备份恢复含多轮复核闭环（255 测试基线） | 随 Task 7 分支一并合入主线（待维护者批准） |
| Flutter Task 7 全量验收与发布候选 | **发布候选验证完成**：终审 1C/2I 及可闭环 Minor 已修复（`d0a76bf`），第二轮独立复核 `Ready to release: Yes`（0C/0I）；269 Flutter 测试、33 原生 XML 单测、lintDebug/lintRelease、双版本签名 release 构建、设计校验全过；Android 15 真机完成 `0.2.0+2 → 0.2.0+3` 升级数据保留与降级拒绝（`INSTALL_FAILED_VERSION_DOWNGRADE`）、千级曲库性能与 360/390/480×1.0/2.0 矩阵验证 | **等待维护者审阅并决定是否合并 `main`、打 tag 与正式分发**；若合并，直接把 `feat/task-7-release-candidate` 合入 `main`（其分支链已包含 Task 6） |
| GitHub | https://github.com/lemonsleet/minusic（PUBLIC，MIT） | 分支 `feat/task-7-release-candidate` 已推送代码提交 `d0a76bf`（CI `51747470659` **success 全绿**）与文档收口提交（纯文档按惯例 `[skip ci]`，代码门禁以 `d0a76bf` 为准） |

**关键边界（未夸大声明）**：本机仅验证 Android 15（API 35）；TalkBack 为开启后服务绑定与语义/焦点冒烟而非全程听读；最终 RC 包未重插蓝牙耳机实测断连（Task 3 已在同设备真实 A2DP 实测通过，Task 7 未改断连代码）；24h 浸泡、万首曲库与 Systrace 帧级 P95 未测；截图已做同时刻 `uiautomator` 文本断言，未用视觉模型逐像素目检。完整清单见验证报告第 7 节。

**证据与报告**：`docs/qa/reports/2026-12-25-flutter-task7-release-candidate.md`、`docs/qa/evidence/MANIFEST.md`（13 张截图均已登记）、`docs/release/RUNBOOK.md`（已修正低 versionCode 不能直接覆盖回滚的说明）。