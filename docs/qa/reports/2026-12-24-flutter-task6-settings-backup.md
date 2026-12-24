---
id: QA-2026-12-24-TASK6
title: Task 6 精简设置与本地备份恢复验证报告
status: automatic-verified-review-fixes-complete-device-matrix-pending
owner: 项目维护者
version: 2.0.0
updated: 2026-12-25
tags: [task-6, settings, backup, restore, saf, independent-review, verification]
---

# Task 6 精简设置与本地备份恢复验证报告

## 1. 交付范围与提交

- 分支：`feat/task-6-settings-backup`；起点 BASE `04e073a`；最终代码提交 `08cb66fb4f4633b81cc97bbf6cc43febe0bb1871`（`08cb66f`）。
- 实现提交：`ebe4952`（编解码/Repository/BackupService）、`951982f`（SAF MethodChannel 与原生桥）、`6ce4ad7`（设置/关于/Mine 入口/路由）、`6ff648e`（导出/恢复页、Provider 装配、integration_test 入口）。
- 独立复核修复提交：`85fe48c`（第一轮 2 Critical + 6 Important + 2 Minor）、`484e091`（第二轮 N1–N6、I4/I6 残余与数据一致性 Minor）、`08cb66f`（第三轮遗留 N2 一次性成功横幅）。
- 设置 P0 边界：仅 `外观 → 本地备份与恢复 → 关于与第三方许可`，从 Mine 齿轮进入；`/mine/settings` 与 `/library/settings` 双分支均注册 `backup`/`restore`/`about`。无来源扫描、30 秒过滤、后台播放、减少动态或深色模式开关；全链路无 Toast/Snackbar，统一用带 `Semantics(liveRegion: true)` 的内嵌反馈。
- 备份契约：`format=minusic-backup`、`version=1`、`appSchemaVersion=7`，Drift `schemaVersion` 保持 7 不升库。包含 favorites、playlists/items（保留重复项与顺序）、genre_overrides、play_history（保留 `id` 以稳定同时间戳顺序）、用户设置（保留 `schemaVersion`，兼容缺省回退 1）。
- 明确不进入备份：音源与授权、`sources/files/tracks/artists` 索引、原音频、缓存、播放队列与 `playback_snapshot`、系统权限状态，以及设备本地权限请求标记 `audio_permission_requested`、`notification_permission_requested`（恢复时也不删除/覆盖这两个键，避免新机被误判为已弹过系统权限框）。

## 2. 架构与安全不变量

- 单一批量恢复写入口：UI → `BackupService.replaceAll` → `DriftBackupRepository.replaceUserData`；增量收藏/歌单/分类/历史写入仍走各自 Repository，未引入第二写入口。
- 恢复顺序：重新校验引用（当前曲库缺失 `trackId` 抛 `UnresolvedReferences` 阻止替换）→ 单读事务获取一致快照 `current` → 写出安全备份（用户取消抛 `SafetyBackupCancelled`，写入异常抛携带 `cause` 的 `SafetyBackupFailed`，均不开始替换）→ 提交前读取待授权来源（`sources.status='revoked'`）→ `replaceUserData` 在写事务内先重读并与 `expectedCurrent` 比对，不一致抛 `RestoreConcurrentModification` 中止，否则单事务整包替换（失败整体回滚）。
- 提交后零误报：`replaceAll` 在提交后不 `await` 任何可失败异步操作；UI 的 `try/catch` 只包提交段。提交后的 Provider 失效与结果写入通过 `await` 前捕获的 `ProviderContainer` 完成（不依赖已卸载页面的 `WidgetRef`），导航由 `mounted` 守卫。
- Provider 刷新：失效派生/流/查询 Provider（`hasTracks`、`favoriteCount`、`favoriteIds`、`favorites`、`recent`、`recentGroups`、`playlists`、`playlistItems`、`pagedTracks`、`artists`、`trackDetail`、`browseGenres`、`sources`、`scanFailures`、`tracks`、`playerUiControllerProvider`）并清空 `undoControllerProvider`；不失效 Repository 实例、`AppDatabase` 或 `playbackEngineProvider`，避免中断在途扫描或改变播放队列。
- 成功结果展示：写入 `lastRestoreResultProvider` 后 `router.go('$prefix/settings')`，`SettingsPage` 用一次性内嵌横幅展示安全备份 URI 与待授权来源；首帧后消费全局暂存，离开或被覆盖后清理本地横幅，后续重进设置页绝不复现旧成功结果。
- SAF 原生桥：`PickerSession` 单飞行状态机（requestCode 4101–4104，重入返回 `picker_active`）；`ACTION_CREATE_DOCUMENT` 使用 `application/json` 与 `EXTRA_TITLE`；`ACTION_OPEN_DOCUMENT` 使用 `*/*` + `EXTRA_MIME_TYPES`（`application/json`/`text/plain`/`application/octet-stream`），避免部分 DocumentsProvider 把 `.json` 报成 `text/plain`/`octet-stream` 导致选不到文件，内容仍由 `BackupCodec` 严格校验。持久化权限按结果 Intent flags 尽力申请且不阻断临时授权 I/O；读写与 UTF-8 编解码在单线程 `backupIoExecutor` 执行，结果经主 Looper `Handler` 回调；读写均强制 32 MiB 上限；`onDestroy` 结算未完成 picker 并关闭执行器。

## 3. 独立复核与闭环记录

共经历 1 轮整分支复核与 3 轮只读验证复核（复核代理只读静态审查，不代跑测试；测试证据见第 4 节本会话实际执行结果）：

| 轮次 | 对象 | 发现 | 处置与结论 |
|---|---|---|---|
| 整分支复核（`task6-review`） | `04e073a..6ff648e` | 2 Critical（安全备份非一致快照/并发写被覆盖、已提交恢复误报失败）+ 6 Important（Provider 陈旧、旧预览误确认、预览/结果缺契约信息、错误泛化、核心回滚/快照测试不足、UI/无障碍/原生测试缺口）+ 2 Minor（重复覆盖对、历史 ID/同时间戳顺序） | `85fe48c` 全部修复并补非空回归测试 |
| 第二轮验证复核（`task6-verify-review`、`task6-final-check`） | `85fe48c` | C1/C2 等主体确认闭环；新增 N1（提交后用已卸载 `ref` 抛 `StateError`）、N2（旧成功横幅复现）、N3（权限请求标记被备份覆盖）、N4（`application/json` 过滤选不到备份）、N5（持久权限失败阻断临时授权读写）、N6（主线程大文件 SAF I/O），及 I4 安全备份取消误报失败/I6 真实路由与恢复页矩阵缺口、m1–m5 | `484e091` 修复 N1–N6、I4 残余、m1–m5 并补齐生产 `createAppRouter` 双分支与 RestorePage 矩阵测试；`task6-final-check` 独立指出的 B1 与 N1 同源，一并闭环 |
| 第三轮验证复核（`task6-r2-verify`） | `484e091` | N1、N3–N6、I4、I6 判 Closed；N2 残余：系统返回或底部导航离开设置页可绕过仅挂在 BackButton 上的清理，重进设置页复现旧横幅；无新 Critical/Important | `08cb66f` 改为一次性横幅本地接管与消费，补底部导航离开后经 Mine 齿轮重进测试 |
| 最终复核（`task6-n2-check`） | `484e091..08cb66f` | N2 判 Closed，生命周期（不在 build/dispose 改 Provider、`listenManual` 随 unmount 关闭、postFrame 检查 `mounted`）核验通过，新增 Critical/Important：None | **Ready to merge: Yes** |

与计划初稿的三处实现细节校准（均在不改变 PAGES.md/DATA.md 契约前提下完成，已同步回 Task 6 计划文档）：
1. 打开备份的 SAF MIME 过滤从单一 `application/json` 放宽为 `*/*` + 三种候选 `EXTRA_MIME_TYPES`，安全性由格式校验保证。
2. 恢复后 Provider 失效针对派生/流/查询 Provider，而非销毁 Repository 实例 Provider（后者只是共享 `AppDatabase` 的无状态包装，销毁反而可能取消在途扫描订阅）。
3. `settings` 表中的两个系统权限请求标记属于设备授权状态而非用户偏好，导出与替换双侧排除，以落实“备份不含系统授权”。

## 4. 实际执行的自动验证（在 `08cb66f` 工作区执行）

环境：Flutter 3.35.7、Dart 3.9.2。因 PowerShell 直接调 `flutter.bat` 会卡锁自旋，本会话使用 Flutter SDK snapshot 入口（等价 `flutter` 子命令）：
`dart.exe --packages=<flutter_tools>/package_config.json <flutter_tools.snapshot> <args>`。

| 命令（工作目录） | 实际输出摘要 | 退出码 |
|---|---|---|
| `dart format .` → `dart format --output=none --set-exit-if-changed .`（`app/`） | 135 文件，0 changed | 0 |
| `... flutter_tools.snapshot gen-l10n`（`app/`） | 成功生成 `app_localizations*.dart` | 0 |
| `... flutter_tools.snapshot analyze`（`app/`） | `No issues found!` | 0 |
| `... flutter_tools.snapshot test`（`app/`） | **`00:17 +255: All tests passed!`（255/255）** | 0 |
| `./gradlew.bat testDebugUnitTest --rerun-tasks`（`app/android/`，强制不走增量缓存） | `BUILD SUCCESSFUL in 21s`；XML 汇总 33 项测试、0 failures、0 errors、0 skipped（其中 `:app` 自身 20 项，其余为 `integration_test`/`sqflite_android` 模块单测） | 0 |
| `... flutter_tools.snapshot build apk --debug`（`app/`） | `√ Built build\app\outputs\flutter-apk\app-debug.apk` | 0 |
| `python scripts/validate_design.py`（仓库根） | `DESIGN VALIDATION PASSED: tokens, pages, flows, prototype and links are consistent` | 0 |
| `git diff --check`（仓库根） | 无空白错误 | 0 |

APK 证据：`app/build/app/outputs/flutter-apk/app-debug.apk`；189,808,550 bytes；SHA-256 `2375C797BA6B92CB7C6CE65977DF5CDC63198B23B2338A93DA3FFF36D13870DD`。

### GitHub Actions（远端 CI）

| Run ID | 提交 | 结果 | 说明 |
|---|---|---|---|
| `51613802649` | `85fe48c` | success | https://github.com/lemonsleet/minusic/actions/runs/51613802649 |
| `51624641508` | `484e091` | success（重跑后） | 首次运行在 `./gradlew testDebugUnitTest` 解析 `kotlin-stdlib:2.0.21` 等插件依赖时遇 Maven Central HTTP `429 Too Many Requests` 失败（该次 Flutter 测试步骤已通过）；经 `gh run rerun 51624641508 --failed` 重跑后全绿：https://github.com/lemonsleet/minusic/actions/runs/51624641508 |
| `51628096774` | `08cb66f` | **success（首次即绿）** | 生成、格式、analyze、Flutter 测试、原生单测、debug APK 全部 success：https://github.com/lemonsleet/minusic/actions/runs/51628096774 |

## 5. 关键测试覆盖

- 编解码/模型：往返一致、外域/版本错误/截断 JSON/重复 ID 拒绝、重复 `(trackId, genreId)` 拒绝、重复历史 `id` 拒绝、设置空字符串值自洽、`schemaVersion` 保留与旧 v1 缺省回退 1、权限请求标记过滤。
- 服务与事务（真实 Drift SQLite 内存库 + Spy）：安全备份取消/失败时 `replaceCalls == 0` 且六组数据逐行不变；最后 settings 主键冲突注入失败时前五类已插入数据全部回滚；预置 `playbackSnapshots` 行在导出与恢复后完全未动且 JSON 不含队列；同时间戳历史恢复原 `id` 与顺序；`pendingSourceNames` 提交前失败中止；安全备份写出后并发写入触发 `RestoreConcurrentModification` 且保留新写入；幽灵 `trackId` 拒绝；权限请求标记不被导出也不被覆盖；`schemaVersion` 保留。
- UI/路由/无障碍：导出成功/取消/typed SAF 错误；六类计数/历史范围/待授权/未解析 ID 预览；A 有效→坏 B/取消清空旧预览；安全备份取消、typed SAF 失败、并发写中止的各自内嵌文案；恢复成功回 Settings 显示安全 URI 与待授权并刷新预热过的 `favoriteCountProvider`；提交完成后页面已卸载仍完成刷新和结果展示且无异常；失败后或底部导航离开重进均不复现旧成功横幅；`SettingsPage` 360/390/480 × 1.0×/2.0×、48dp、滚动与语义、双分支路由、Tab+Enter；`RestorePage` 360/390/480 × 1.0×/2.0×、选择/确认按钮 48dp、Tab+Enter；生产 `MinusicApp` + `createAppRouter` 下 Mine 齿轮→设置→备份→恢复→设置→Mine 与 `/library` 分支保 Shell 全链路。
- 原生 JVM 单测：`PickerSessionTest`（5 项：单飞行重入、无关 requestCode、各 kind 取消路由、RESULT_OK 无 URI、`cancelActive` 后迟到结果忽略）；`BackupDocumentBridgeTest`（3 项：UTF-8 往返、读超 32 MiB 拒绝、写编码超 32 MiB 拒绝）；`BackupPickerRulesTest`（2 项：MIME 白名单与持久化 flags 交集）。
- `app/integration_test/backup_test.dart` 已编写并通过 `analyze` 静态检查，但本会话未在 Android 设备/模拟器上执行（见第 6 节）。

## 6. 未执行与门禁说明（诚实边界）

- **本任务未做任何 Android 真机/模拟器验收**：环境 PATH 及常见 SDK 路径未找到 `adb`。以下全部留 Task 7，未宣称通过：
  - 真实 SAF DocumentsProvider（本地/网盘/OEM 文件管理器）的 `ACTION_CREATE_DOCUMENT`/`ACTION_OPEN_DOCUMENT` 实际文件名（含部分 provider 可能追加 `.json` 扩展名）、MIME 上报、临时/持久授权 flags 行为与撤权重授权流程；
  - 设备集成测试 `integration_test/backup_test.dart` 的真机运行，以及权限弹窗（音频/通知）在恢复前后的真实系统行为；
  - TalkBack 读屏遍历、系统实体键盘手感、真实 2.0× 字体排版、系统返回手势手感、减少动态；
  - 生命周期矩阵（picker 打开期间旋转/“不保留活动”/后台回收/进程死亡恢复）——虽然 `onDestroy` 已结算挂起 Future，但进程死亡后 Dart 侧状态重建仍需真机验证；
  - 两版同签名、递增 `versionCode` APK 的覆盖升级与数据保留、长曲库下安全备份/导出/替换性能与 ANR 实测、release 签名构建与回滚说明。
- 既有构建警告保持未改：项目 `compileSdk = 35`，而 `integration_test`/`sqflite_android` 提示建议 compileSdk 36；未擅自升级 SDK。
- Flutter 测试日志中存在既有 Drift 测试装置多实例警告（`AppDatabase` 在测试中被多次创建），不影响断言与退出码，未做全局静默。
- Task 5 复核遗留的 6 项非阻断 Minor（歌单名并发唯一约束、收藏撤销保留 `addedAt`、歌手搜索 LIKE 转义、排序 radio 语义、重复歌单提示 live region、未分类说明展示范围）未在 Task 6 处理，是否纳入 Task 7 前清理待维护者决定。
