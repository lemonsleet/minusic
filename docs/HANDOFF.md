---
id: DOC-HANDOFF
title: 项目跨会话交接
status: current
owner: 项目维护者
version: 12.0.0
updated: 2026-12-25
supersedes: 11.x
tags: [handoff, flutter, task-6, settings-backup, independent-review, task-7-next]
---

# 项目跨会话交接

## 1. 当前状态

- **Task 6「精简设置与本地备份恢复」已完成实现、独立复核修复与自动验证闭环**，最终只读复核结论 **Ready to merge: Yes**（无未修复 Critical/Important）。
- 分支 `feat/task-6-settings-backup`（已推送 origin）；最终代码提交 `08cb66fb4f4633b81cc97bbf6cc43febe0bb1871`（`08cb66f`），起点 BASE `04e073a`。
- 代码 HEAD 的 GitHub Actions run `51628096774` 首次即全部通过（生成、格式、analyze、Flutter 测试、原生单测、debug APK）。
- Drift `schemaVersion` 保持 7，Task 6 未做数据库结构迁移。
- **下一唯一任务：Task 7「全量验收与发布候选」**。按项目规则需维护者确认后再进入；Task 6 未合并到主分支（是否合并/PR 由维护者决定）。

## 2. Task 6 架构、契约与关键决策

### 页面与设置边界
- 设置页只有 `外观 → 本地备份与恢复 → 关于与第三方许可`；Mine 页右上角齿轮进入；`/mine/settings` 与 `/library/settings` 下均挂 `backup`、`restore`、`about` 子路由。
- 严禁出现来源扫描、30 秒过滤、后台播放、减少动态、深色模式开关；全应用无 Toast/Snackbar，反馈统一用 `InlineFeedbackBanner`（内嵌、`Semantics(liveRegion: true)`）。

### 备份格式与写入口
- 格式：`format=minusic-backup`、`version=1`、`appSchemaVersion=7`。文件名 `minusic-YYYYMMDD-HHmmss[.safety].json`。
- 包含：favorites、playlists/items（保留重复项与 position 顺序）、genre_overrides（唯一 `(trackId, genreId)`）、play_history（含原 `id`，查询按 `played_at DESC, id DESC` 保证同时间戳稳定）、用户设置（含 `schemaVersion`，解码缺省回退 1，允许空字符串 value）。
- 不包含：音源、系统授权、`sources/files/tracks/artists` 索引、音频文件、封面/数据库缓存、播放队列与 `playback_snapshots`（测试验证既有快照行原样保留）、设备权限请求标记（`audio_permission_requested`、`notification_permission_requested` 在导出、解码、替换删除/插入双侧排除）。
- 写入口：跨集合批量恢复唯一入口是 `BackupService.replaceAll`（`features/backup/domain/backup_service.dart`）→ `DriftBackupRepository.replaceUserData`。增量收藏/歌单/分类/历史仍走各自 Repository（`FavoriteRepository`/`PlaylistRepository`/`ClassificationService` 等），不存在第二写入口。

### 安全恢复与刷新不变量
1. 重新校验备份引用，缺失 `trackId` 抛 `UnresolvedReferences`，预览页不渲染确认按钮。
2. `readCurrentPayload()` 在单个 Drift 读事务中读取并全部确定性 `ORDER BY`，得到一致快照 `current`。
3. 写出安全备份：用户取消抛 `SafetyBackupCancelled`（内嵌“已取消安全备份，未修改任何数据”），失败抛 `SafetyBackupFailed(reason, cause: ...)`（保留底层 `BackupDocumentFailure` code，UI 拼“具体原因；当前数据未改动”）；两者 `replaceCalls == 0`。
4. 提交前读取待授权来源（`sources.status = 'revoked'`）；`replaceUserData(payload, expectedCurrent: current)` 在写事务内任何 DELETE 之前重读并 `_payloadsEqual` 比对，不一致抛 `RestoreConcurrentModification`；通过后在单事务内整包替换非内部设置与用户数据，失败全部回滚。
5. `replaceAll` 提交后无任何 `await`；UI 的 `try/catch` 只包 `replaceAll`。提交后在 `await` 前捕获的 `ProviderContainer` 上调用 `invalidateUserDataProviders(container)` 并 `lastRestoreResultProvider.notifier.show(result)`，再经 `mounted` 守卫执行 `router.go('$prefix/settings')`。即使恢复期间页面被移除，也能完成刷新与结果记录而不抛 `StateError`。
6. Provider 失效范围：只失效派生/流/查询 Provider 与 `playerUiControllerProvider`（重建当前曲目 UI 元数据，不改播放队列/引擎），并 `undoControllerProvider.notifier.clear()`；**不失效** Repository 实例 Provider、`appDatabaseProvider`、`playbackEngineProvider`（避免取消在途扫描或打断播放）。
7. 成功横幅一次性：`SettingsPage` 将新结果接管到本地 `_bannerResult` 并在首帧后 `consume` 全局 provider（仅在 `identical` 时清空），非当前路由不展示并在已展示离开后清理本地引用；BackButton、系统返回、底部导航离开、子路由覆盖再返回均不会在后续访问复现旧横幅。

### Android SAF 桥
- `MainActivity` 使用 `PickerSession`（纯 Kotlin 单飞行状态机，requestCode 4101–4104，`picker_active` 防重入，启动异常 `picker_start_failed` 并清理会话，`onDestroy` 结算挂起结果）与 `BackupPickerRules`（纯 Kotlin MIME 与 flags 规则）。
- 创建备份：`ACTION_CREATE_DOCUMENT` + `application/json` + `EXTRA_TITLE`。打开备份：`ACTION_OPEN_DOCUMENT` + `*/*` + `EXTRA_MIME_TYPES`（`application/json`、`text/plain`、`application/octet-stream`），内容安全由 `BackupCodec` 严格校验保证。
- 持久权限尽力而为：`takePersistableUriPermission` 用结果 Intent flags 与读/写掩码交集，独立 `try/catch`，失败绝不阻断临时授权下的读写。
- I/O 与编解码均在 `backupIoExecutor`（单线程池）执行，经主 Looper `Handler` 回调 `MethodChannel.Result`；`BackupDocumentOps` 在读取和 `encode` 双侧强制 32 MiB 上限（超限 `backup_too_large`）。

### 与 Task 6 计划初稿的校准（已同步回计划文档）
- 打开备份 MIME 由单一 `application/json` 放宽为 `*/*` + `EXTRA_MIME_TYPES`，原因是部分 DocumentsProvider 将 `.json` 上报为 `text/plain` 或 `application/octet-stream`。
- 恢复后失效派生/查询 Provider 而非销毁 Repository 实例 Provider，避免中断在途扫描。
- `settings` 中两个权限请求标记属于系统授权状态而非用户偏好，不随备份迁移。

## 3. 独立复核轮次

- 整分支复核 `04e073a..6ff648e`（`task6-review`）：2 Critical + 6 Important + 2 Minor → `85fe48c` 修复。
- 第二轮验证（`task6-verify-review`、`task6-final-check`）：确认主体闭环，指出 N1–N6、I4/I6 残余及 m1–m5 → `484e091` 修复（`task6-final-check` 的 B1 与 N1 同源）。
- 第三轮验证（`task6-r2-verify`）：仅剩 N2 系统返回/底部导航绕过清理 → `08cb66f` 修复。
- 最终复核（`task6-n2-check`）：N2 Closed，无新 Critical/Important，Ready to merge: Yes。
- 详细映射、测试清单与命令证据见 `docs/qa/reports/2026-12-24-flutter-task6-settings-backup.md`；缺陷台账见 `docs/qa/BUGS.md` BUG-017 至 BUG-024。

## 4. 验证证据（本会话实际执行）

- `dart format .` → `dart format --output=none --set-exit-if-changed .`：135 文件，0 changed，退出码 0。
- `gen-l10n`：退出码 0；`analyze`：`No issues found!`，退出码 0。
- Flutter 全量测试：**255/255 passed**（`00:17 +255: All tests passed!`），退出码 0。
- 原生单测 `./gradlew.bat testDebugUnitTest --rerun-tasks`（`app/android`）：`BUILD SUCCESSFUL`，退出码 0；XML 共 33 项测试 0 失败 0 错误 0 跳过（`:app` 20 项 + 插件模块 13 项）。
- `build apk --debug`：成功（退出码 0）；`app/build/app/outputs/flutter-apk/app-debug.apk`，189,808,550 bytes，SHA-256 `2375C797BA6B92CB7C6CE65977DF5CDC63198B23B2338A93DA3FFF36D13870DD`。
- `python scripts/validate_design.py` 与 `git diff --check`：退出码 0。
- 远端 CI：`51613802649`（`85fe48c`）success；`51624641508`（`484e091`）首次因 Maven Central HTTP 429 拉取 Kotlin 插件依赖失败（非代码失败），`gh run rerun --failed` 后 success；`51628096774`（`08cb66f`）首次即 success。
- 本机执行 Flutter 命令请直接调 SDK snapshot（避免 PowerShell 下 `flutter.bat` 卡锁自旋）：
  `E:\deepseek-harness\work-workspace\.tools\flutter\bin\cache\dart-sdk\bin\dart.exe --packages=E:\deepseek-harness\work-workspace\.tools\flutter\packages\flutter_tools\.dart_tool\package_config.json E:\deepseek-harness\work-workspace\.tools\flutter\bin\cache\flutter_tools.snapshot <args>`。
- `dart format` 落盘与检查分开跑（先 `dart format .` 再 `--set-exit-if-changed`）；Gradle 单测带模块前缀 `testDebugUnitTest` 或 `:app:testDebugUnitTest`，避免裸 `--tests` 触发子模块 `No tests found`。

## 5. 未完成、未测与注意事项

- **Task 6 未做任何真机/模拟器验证**（PATH 与常见路径无 `adb`）。`integration_test/backup_test.dart` 仅通过静态 analyze，未在设备运行。
- 全部留 Task 7 验收：真实 SAF provider 读写/文件名/MIME/持久授权与撤权重授权、音频与通知权限弹窗、TalkBack、系统键盘、真实 2× 排版、减少动态、生命周期（含不保留活动/进程回收）、两版同签名递增 `versionCode` APK 覆盖升级与数据保留、长曲库性能/ANR、release 签名与回滚说明。
- 既有警告未改：`compileSdk = 35` 而 `integration_test`/`sqflite_android` 提示建议 36；测试日志有 Drift 测试装置多实例警告。
- Task 5 遗留 6 个非阻断 Minor 尚未处理：歌单名并发唯一约束、收藏撤销保留 `addedAt`、歌手搜索 LIKE 转义、排序 radio 语义、重复歌单提示 live region、未分类说明仅在未分类详情显示。是否纳入 Task 7 前清理由维护者决定。
- `.superpowers/` 在 `.gitignore` 中，SDD 台账 `.superpowers/sdd/2026-12-24-flutter-task6-settings-backup/progress.md` 仅在本机工作区维护。

## 6. 唯一后续任务

**Task 7「全量验收与发布候选」**（依据 `docs/superpowers/plans/2026-12-23-flutter-technical-implementation.md` 与 `docs/eng/TEST-PLAN.md`）：
1. 等维护者确认进入 Task 7（并确认是否先将 Task 6 分支合并/开 PR，以及是否先清理 Task 5 的 6 项 Minor）。
2. 准备同签名、递增 `versionCode` 的两版 APK，验证覆盖升级后收藏、重复/失联歌单项、手动分类、最近、设置与安全恢复数据保留。
3. 在 Android 真机执行权限→扫描→播放→收藏/歌单→备份→恢复全链路，覆盖 SAF 真实 provider、权限撤权重授权、后台/断连/格式矩阵、生命周期、360/390/480dp、2×、TalkBack、系统键盘、减少动态与长曲库性能预算。
4. 完成 release 构建与签名核验、回滚说明、独立代码/设计终审（修复所有 Critical/Important），形成发布候选报告交维护者批准。
