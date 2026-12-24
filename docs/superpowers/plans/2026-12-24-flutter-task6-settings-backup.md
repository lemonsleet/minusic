---
id: DOC-PLAN-TASK6
title: Task 6 实施方案：精简设置与本地备份恢复
status: completed
owner: 项目维护者
version: 1.1.0
updated: 2026-12-25
supersedes: null
tags: [flutter, task-6, settings, backup, restore, saf]
---

# Task 6 精简设置与本地备份恢复 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 交付设置→本地备份与恢复→关于，以及可校验、可预览、失败不丢数据的 SAF 本地备份恢复。

**Architecture:** feature-first。settings 只负责页面和外观/关于；backup/domain 负责格式、差异、恢复编排；backup/data 负责 Drift 事务与 Android SAF 适配。恢复只替换 favorites、playlists/items、genre_overrides、play_history、settings，不改曲库索引、音源、播放队列或快照。

**Tech Stack:** Flutter/Dart、Riverpod、go_router、Drift、Kotlin/Android SAF、flutter_test/integration_test。

**Spec:** `docs/superpowers/specs/2026-12-23-flutter-technical-design.md`；同时遵循 `docs/arch/{ARCHITECTURE.md,DATA.md,API.yaml,SECURITY.md}`、`docs/design/{PAGES.md,FLOWS.md,A11Y.md}`。

## Global Constraints

- 设置仅外观→本地备份与恢复→关于与第三方许可；不出现来源、扫描、30 秒过滤、后台或减少动态入口。
- 备份格式 `format=minusic-backup`、`version=1`、`appSchemaVersion=7`，JSON UTF-8；不新增第三方依赖，不改 Drift schemaVersion。
- 备份不含 sources/files/tracks/artists、音源、封面缓存、播放队列/快照、系统授权或绝对路径可移植承诺。
- 所有引用必须先对当前曲库校验；缺失 trackId 在预览中列出并要求先扫描/重连，禁止写入悬空引用。该规则不承诺跨设备曲库自动匹配。
- 恢复前必须成功写出当前数据安全备份；失败不得开始替换。替换在同一 Drift 事务内完成，异常自动回滚，原无效备份不删不改。
- 全应用无 Toast/Snackbar；360–480dp、2.0×、48dp、键盘/读屏和内嵌反馈是验收项。
- 两版 APK 覆盖升级、真实 SAF/TalkBack/生命周期矩阵留 Task 7，不以内存测试冒充真机通过。

## Review Focus

- 非 JSON、错误 format/version、截断 JSON、重复 ID、空 playlist itemId：读取当前用户数据前拒绝，见 Task 1。
- 当前曲库缺失被引用 trackId：预览显示待恢复引用并阻止替换，见 Task 1/2。
- 安全备份 SAF 写入失败：数据库逐字节不变，见 Task 2。
- 事务中途外键/写入失败： favorites、歌单、分类、历史、设置全部回滚，见 Task 2。
- SAF 取消、并发 picker、URI 读取/写入失败：返回具体内嵌错误，不崩溃、不伪装成功，见 Task 3/5。

---

### Task 1: 备份模型、编解码与恢复预览

**Files:**
- Create: `app/lib/features/backup/domain/backup_models.dart`
- Create: `app/lib/features/backup/domain/backup_codec.dart`
- Create: `app/lib/features/backup/data/backup_repository.dart`
- Create: `app/lib/features/backup/data/backup_file_gateway.dart`
- Test: `app/test/features/backup/domain/backup_codec_test.dart`
- Test: `app/test/features/backup/data/backup_repository_test.dart`

**Interfaces:**
- `BackupArtifact(content, suggestedFilename, createdAt, counts)`
- `BackupCounts(favorites, playlists, playlistItems, genreOverrides, playHistory, settings)`
- `RestorePreview(artifact, backupCounts, currentCounts, unresolvedTrackIds, pendingSourceNames, earliestPlayedAt, latestPlayedAt)`
- `BackupRepository.exportBackup(requestId): Future<BackupArtifact>`
- `BackupRepository.inspectBackup(requestId, uri): Future<RestorePreview>`
- `BackupFileGateway.createDocument(fileName, contents): Future<String?>`（null=用户取消）
- `BackupFileGateway.readDocument(uri): Future<String>`

- [x] **RED:** 写往返导出测试，固定收藏/重复歌单项/手动分类/历史/设置字段及时间戳；写非 JSON、错误版本、重复 ID、缺失 trackId 测试。
- [x] **验证 RED：**运行 `flutter test test/features/backup/`，预期因模型/Repository 不存在失败。
- [x] **GREEN:** 实现严格编解码和 `DriftBackupRepository` 导出/预览；preview 先校验结构再读当前计数，缺失引用不写库。
- [x] **验证 GREEN：**重跑上述测试，预期全部通过。

### Task 2: 安全备份、整包事务替换与回滚

**Files:**
- Modify: `app/lib/features/backup/data/backup_repository.dart`
- Create: `app/lib/features/backup/domain/backup_service.dart`
- Test: `app/test/features/backup/domain/backup_service_test.dart`

**Interfaces:**
- `BackupService.createSafetyBackup(requestId): Future<BackupArtifact>`
- `BackupService.replaceAll(requestId, artifact): Future<RestoreResult>`
- `RestoreResult(safetyBackupUri, pendingSourceNames)`

- [x] **RED:** 写安全备份文档创建返回取消/写入失败时替换调用次数为 0；写第五类数据注入失败时前五类数据全部保持；写恢复成功后重复歌单顺序、手动分类、历史、设置保留及不含播放快照测试。
- [x] **验证 RED：**运行 `flutter test test/features/backup/domain/backup_service_test.dart`，预期失败。
- [x] **GREEN:** `replaceAll` 内先重新校验引用，再创建并写出安全备份，最后单事务删除/插入五类数据；成功结果返回 safety URI 和当前失联来源名。
- [x] **验证 GREEN：**重跑服务测试及 Task 1 全部备份测试，预期通过。

### Task 3: Android SAF 文档读写桥

**Files:**
- Create: `app/lib/features/backup/data/method_channel_backup_file_gateway.dart`
- Modify: `app/android/app/src/main/kotlin/com/lemonsleet/minusic/MainActivity.kt`
- Test: `app/test/features/backup/data/method_channel_backup_file_gateway_test.dart`
- Create: `app/android/app/src/test/java/com/lemonsleet/minusic/BackupDocumentBridgeTest.kt`

**Interfaces:**
- MethodChannel `local_music/library`：`createBackupDocument {fileName, contents}`、`readBackupDocument {uri}`。
- 创建用 `application/json`、文件名 `minusic-YYYYMMDD-HHmmss[.safety].json`；打开用 `*/*` + `EXTRA_MIME_TYPES`（`application/json`/`text/plain`/`application/octet-stream`）兼容各 DocumentsProvider 的 `.json` MIME 上报，内容由 `BackupCodec` 严格校验；读写均限 32 MiB，超限 typed failure。

- [x] **RED:** Dart MethodChannel 测试覆盖参数、取消 null、创建 URI、读取文本及 I/O 错误；原生测试覆盖请求分发/取消结果（按现有测试模式）。
- [x] **验证 RED：**运行对应 Dart/原生测试，预期缺少方法失败。
- [x] **GREEN:** 扩展 ACTION_CREATE_DOCUMENT/ACTION_OPEN_DOCUMENT，持久化所需读写权限；单个 picker 防重入，取消不抛未处理异常，写入关闭失败视为失败。
- [x] **验证 GREEN：**重跑对应测试，预期通过；真实 SAF 留 Task 7。

### Task 4: 精简设置与路由

**Files:**
- Create: `app/lib/features/settings/ui/settings_page.dart`
- Create: `app/lib/features/settings/ui/about_page.dart`
- Modify: `app/lib/features/collections/ui/mine_page.dart`
- Modify: `app/lib/core/router/app_router.dart`
- Modify: `app/lib/l10n/app_zh.arb` 及生成本地化
- Test: `app/test/features/settings/ui/settings_page_test.dart`

**Interfaces:**
- `/mine/settings`、`/library/settings`；设置子路由 `backup`、`restore`、`about`。
- 设置项只含外观说明、备份恢复、关于与第三方许可；关于使用真实应用名/版本和 `showLicensePage`。

- [x] **RED:** Widget 测试设置入口、三项顺序、四个禁止入口不存在、路由到达、2.0× 可滚动及语义标签。
- [x] **验证 RED：**运行 `flutter test test/features/settings/`，预期缺少页面/路由失败。
- [x] **GREEN:** 实现页面与双分支路由；不加入暗色、来源或扫描开关。
- [x] **验证 GREEN：**重跑设置测试，预期通过。

### Task 5: 导出、恢复预览与全量验收

**Files:**
- Create: `app/lib/features/backup/ui/backup_page.dart`
- Create: `app/lib/features/backup/ui/restore_page.dart`
- Create: `app/lib/features/backup/ui/backup_providers.dart`
- Modify: `app/lib/features/settings/ui/settings_page.dart`
- Create: `app/integration_test/backup_test.dart`
- Create: `docs/qa/reports/2026-12-24-flutter-task6-settings-backup.md`
- Test: `app/test/features/backup/ui/backup_pages_test.dart`

**Interfaces:**
- 导出：`exportBackup → createDocument`；恢复：`readDocument → inspectBackup → replaceAll`。
- 成功替换后失效 favorite/history/playlist/library/sources/classification 等派生/流/查询 Provider 与 `playerUiControllerProvider` 并清空撤销（保留 Repository 实例与 `AppDatabase`/播放引擎，避免中断在途扫描或播放），经 `lastRestoreResultProvider` 一次性内嵌横幅在 SETTINGS 展示 safety URI 与待重授权来源。

- [x] **RED:** Widget 覆盖导出成功/取消/失败、无效包、缺失引用、差异预览、安全备份失败、替换回滚和成功反馈；集成测试覆盖内存数据库端到端恢复。
- [x] **验证 RED：**运行 `flutter test test/features/backup/ui/ integration_test/backup_test.dart`，预期缺少 UI 失败。
- [x] **GREEN:** 实现导出/恢复页面和 controller；确认前可取消，替换中禁止重复提交，结果含 safety URI 与待重授权来源。
- [x] **验证 GREEN：**重跑备份全部测试与既有完整测试。
- [x] **收尾验证：**依次运行 `flutter gen-l10n`、`dart format .`、`dart format --output=none --set-exit-if-changed .`、`flutter analyze`、`flutter test`、`./gradlew testDebugUnitTest`、`flutter build apk --debug`、`python scripts/validate_design.py`；全部退出 0。
- [x] **收尾：**独立代码/设计复核并修复 Critical/Important；同步 BUGS、STATUS、HANDOFF、INDEX、CHANGELOG、报告和 APK 哈希。Task 7 真机项明确标未测。

## 完成定义

- 五类用户数据可导出、预览、恢复；安全备份失败或替换失败均不丢当前数据。
- 无第二写入口、无悬空 trackId、无音源/缓存/播放快照进入备份、无无效成功反馈。
- 自动验证与独立复核完成，文档可跨会话接续；未执行的 Android 真机项不被冒充通过。
