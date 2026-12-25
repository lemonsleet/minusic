---
id: DOC-HANDOFF
title: 项目跨会话交接
status: current
owner: 项目维护者
version: 14.1.0
updated: 2026-12-25
supersedes: 13.x
tags: [handoff, m11, ux-firefighting, dogfood, scanning, playback]
---

# 项目跨会话交接

## 1. 当前唯一工作状态

- **M1.1 体验救火已实现并装机，等待维护者 dogfood 反馈。**
- 分支：`feat/task-7-release-candidate`；M1.1 已提交并推送 `77fcdbb`（`fix(m11): harden scanning and playback dogfood flow`），GitHub Actions run `51768233604` **success 全绿**（analyze、Flutter 测试、原生单测、debug APK）。
- **不要合并 `main`、不要打 tag、不要正式发布**。Task 6 与 Task 7 也尚未合并 main；该分支包含它们的完整历史。
- Drift `schemaVersion` 保持 7，无迁移；原生扫描/播放桥与备份事务未改。

## 2. 为什么有 M1.1

维护者在 Task 7 RC `0.2.0+3` 真机试用后反馈体验差、bug 多。日志与代码复核发现：resume 自动 `scanAll()`，而 `scanAll()` 开头先把全库设 offline，取消后未扫到文件残留不可播；点歌在引擎未就绪时静默丢弃，部分列表重新查库导致队列顺序不一致；首页平铺流派胶囊和横幅挤压歌曲。

维护者随后批准《M1.1 体验救火冲刺方案》：`docs/superpowers/plans/2026-12-25-m11-ux-firefighting.md`（状态 `completed-dogfood-pending`）。

## 3. 已实施的代码变更

1. `library_repository.dart`：`scanAll()` 不再先 `setSourceAvailability('media-store','offline')`；记录 `${source.id}:${file.externalId}`，只在权威、非取消、完整成功后 `markUnseenFilesOffline`。取消/异常保持原可用状态。
2. `startup_controller.dart`：`refreshAfterResume()` 仅 `refreshFromSystem()`，不再全库重扫。
3. `library_controller.dart`：在途重复 `scanAll` 合并；SAF 导入、目录导入、失败重试仍 `replace: true` 可显式替换。
4. `queue_launcher.dart`：统一兼容 `WidgetRef` / `Ref` 的读取适配；未就绪时显示内嵌「正在准备播放器」并等待 `playbackEngineProvider.future`，不再静默 return；首页/搜索/筛选页把当前可见 `items` 传入 `playTracks`，保持屏幕顺序。
5. `library_page.dart`：去掉首屏流派 `_chipSection`；分类入口保留；扫描进度改轻量行；首页来源横幅只在 `revoked` 显示。
6. `TrackTile`：播放门槛为 `availability != 'revoked'`，但 offline 提示文字仍保留，避免“能点却没提示”。收藏页也仅 revoked 阻止播放。
7. `pubspec.yaml` 与关于页 fallback 升级为 `0.2.0+4`；新增 `playbackPreparing` 中文文案及生成文件。

## 4. 验证证据

- 专项回归 22 项通过；全量 Flutter **287/287 passed**。
- 原生 XML **33/33**（0 failures / 0 errors / 0 skipped）；`:app:testDebugUnitTest`、全模块 `testDebugUnitTest`、`:app:lintDebug`、`:app:lintRelease` 分别 BUILD SUCCESSFUL。
- `analyze`：No issues found；format 0 changed；release 构建成功。
- APK：`E:\deepseek-harness\work-workspace\.tools\minusic-m11-0.2.0+4.apk`，63,953,467 bytes，SHA-256 `BD612ACA1B2BC28732AF75859A06E4BC3C1B5224287D23C8EA357C300A3968C6`；证书 SHA-256 `8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce`。
- 已通过 `adb install -r` 覆盖安装到 Xiaomi `ae7b51b1`（Android 15），`versionCode=4`，未卸载/未清库。
- 真机确认：首屏无流派胶囊；`01.夜曲` 能播放；播放页「下一首」进入可见第二首 `arctsound-arabian-cinematic-trailer-653497`；后台返回无重扫进度；验证后暂停。

详细命令、退出码和不确定尝试的排除说明：`docs/qa/reports/2026-12-25-m11-ux-firefighting.md`。
证据登记：`docs/qa/evidence/MANIFEST.md`；截图 `docs/qa/evidence/m11/home_0.2.0+4.png`，同时刻语义 `home_0.2.0+4_semantics.json`。

## 5. 给维护者的 3 分钟验收清单

1. 冷启动立即点歌，是否马上有播放反馈且确实出声。
2. 第一首按下一首，是否到当前列表第二首。
3. 切微信/桌面再回来，点歌是否仍能播，是否不再整库离线/重扫。
4. 首屏直接见歌是否更顺眼。
如有任何不顺，请用人话指出页面和动作；不要以 CI 替代实际手感。

## 6. 下一步

独立复核已多轮闭环，最终 `m11-final-review` 结论：**Critical/Important/Minor 均无剩余，Ready for dogfood: Yes**。追加修复包括原生失败/空 Cursor 协议、SAF fileId、对账取消回滚与提交后补偿、picker 正反 generation 测试、ProviderContainer 生命周期与搜索反馈。

1. 维护者反馈通过：提交 M1.1、跑独立复核与 CI；仍不顺手：在同一分支继续小步修复，先不合并。
2. 独立复核通过且维护者明确批准后，才讨论将本分支（连同 Task 6/7）合入 main 和打 tag。
3. 不要重跑那些无法模拟的受保护蓝牙断连广播；需要断连复测时用真实耳机。
4. 多 Agent 并行开发：协作规范 `docs/eng/MULTI-AGENT-WORKFLOW.md` 与波次计划 `docs/superpowers/plans/2026-12-25-multi-agent-parallel-waves.md` 已交付（review，待批准）；批准前不派发实现任务，dogfood 反馈仍优先。

## 7. 已知边界

本轮未重新执行千级曲库、SAF 全链路、TalkBack、蓝牙断连和 API 26–34 实体机；不新增这些项的通过声明。任务 7 的自动门禁与基线报告仍在 `docs/qa/reports/2026-12-25-flutter-task7-release-candidate.md`，但其 RC 通过结论已不能替代 M1.1 的实际体验验收。
