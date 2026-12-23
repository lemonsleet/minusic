# Android 本地音乐播放器 M1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 在正式 Flutter 工程交付 Android P0：权限、扫描、曲库、播放后台、收藏歌单、精简设置与备份恢复。

**Architecture:** feature-first，UI → 可选 domain → Repository → Drift/平台适配。Riverpod 管状态，go_router 管页面，Drift 管持久化。

**Tech Stack:** Flutter/Dart、Riverpod、go_router、Drift、Kotlin MediaStore、permission_handler、just_audio、just_audio_background、audio_session、flutter_test/integration_test。

**Spec:** `docs/superpowers/specs/2026-12-23-flutter-technical-design.md`；同步阅读 `docs/arch/{ARCHITECTURE.md,DATA.md,API.yaml}`。

## Global Constraints

- 本文与视觉基线确认后才编码；不实现 iOS/桌面/账号/云/歌词/暗色/英文/专辑页面等后置功能。
- 不把探针直接改成产品；只复用 MediaStore、后台初始化与播放经验。
- UI 不直接访问插件、MethodChannel 或 Drift；Repository 是各领域唯一写入口。
- 全部音频入库，无 30 秒过滤；无全局 Toast/Snackbar；单浅色中文，但 ARB 与语义 Tokens 从骨架准备。
- 每任务 RED→GREEN，运行 format/analyze/相关测试；生成失败、迁移缺失或测试未执行均阻断。
- 当前无 Git 基线；是否初始化 Git 与分支策略另行批准，不自行 commit/push。

## Review Focus

- 权限四态不得重复请求或误扫描：Task 2。
- 快速切歌与并发扫描不得让旧回调覆盖新状态：Task 3/4。
- 大字体、空槽和中央锚点不得遮挡或重复：Task 4。
- 覆盖升级与恢复失败不得丢用户数据：Task 6。
- 后台、断连与格式不得以模拟器/HTML 代替真机：Task 7。

---

### Task 1: 工程骨架与质量基础设施

**Files:** `pubspec.yaml`、`analysis_options.yaml`、`l10n.yaml`、`lib/main.dart`、`lib/core/`、`test/core/`

**Interfaces:** ProviderScope、AppDatabase、AppTheme、AppLocalizations、Repository providers。

- [ ] 先写启动、主题与数据库 smoke 测试并确认失败。
- [ ] 先由维护者确定 minSdk/targetSdk，再新建正式 Flutter 工程，配置 Riverpod/go_router/Drift/localizations/lints 与生成流程。
- [ ] 实现语义 ThemeExtension、中文 ARB、Drift 空库与 ProviderScope，不实现产品页面。
- [ ] 运行 `dart run build_runner build`、`dart format .`、`flutter analyze`、`flutter test`，全部通过。

### Task 2: 权限、MediaStore 扫描与 Drift 曲库

**Files:** `lib/features/onboarding/`、`lib/features/library/`、Kotlin MediaStore 桥及对应测试。

**Interfaces:** PermissionSnapshot、LibraryRepository.scanAll/watchTracks、ScanProgress、稳定 Track/File/Source ID。

- [ ] 先写权限四态、扫描去重、坏文件不阻断、增量显示与 DAO 失败测试。
- [ ] 实现 PermissionGate、MediaStore MethodChannel/EventChannel、MetadataReader（MediaMetadataRetriever + ID3/Vorbis 多值标签与封面读取）、分批入库与分页 Stream；内嵌标签优先、MediaStore 降级。
- [ ] 实现启动即请求、拒绝首次使用页、SAF 补充与失败摘要；全部音频入库。
- [ ] 跑领域/DAO/Notifier/Widget 测试及 Android 真机授权扫描验证。

### Task 3: 播放引擎、后台与恢复

**Files:** `lib/features/player/{data,domain}/`、启动初始化、AudioServiceActivity 配置及测试。

**Interfaces:** QueueEngine、PlaybackController、PlaybackSnapshot、requestId/queueVersion。

- [ ] 先写四态模式、队列、上一首、过期回调、快照恢复、通知权限与断连失败测试。
- [ ] 实现 just_audio/just_audio_background/audio_session 与 QueueEngine；初始化在 runApp 前，并配置 POST_NOTIFICATIONS、FOREGROUND_SERVICE、foregroundServiceType=mediaPlayback，首次播放前按系统版本请求通知权限。
- [ ] 实现播放/暂停、定位、模式、后台通知与快照；新曲成功才替换旧曲。
- [ ] 真机验证格式、Home 后台、媒体控制和断连；最近任务续播只记可选结果。

### Task 4: AppShell、固定三槽与播放页

**Files:** `lib/core/router.dart`、`lib/shared/widgets/`、`lib/features/player/ui/` 及 Widget 测试。

**Interfaces:** AppShell、FloatingNavBar、路由槽位、播放页内嵌反馈。

- [ ] 先写三页面槽位、48/56dp、中央锚点、进度间距、模式/收藏/更多、撤销与减少动态测试。
- [ ] 实现根 ShellRoute、分支状态保持、固定三槽与播放页过渡/旋转；中央按钮不做 Hero。
- [ ] 实现纯图标切歌、单播放模式、进度控制、更多菜单和无 Toast 内嵌反馈。
- [ ] 验证 360/390/480、2×、键盘/读屏、动画中断与快速点击。

### Task 5: 浏览、收藏、最近、歌单与来源恢复

**Files:** `lib/features/collections/`、library 搜索/分类/来源恢复扩展及测试。

**Interfaces:** Favorites/History/Playlist/Sources repositories、scoped undo。

- [ ] 先写多分类、重复歌单项、计数、失联保留、只撤销最后操作和重连匹配测试。
- [ ] 实现歌手/分类/搜索、收藏/最近/歌单与多类归属；写操作由 Repository 提交。
- [ ] 实现失败摘要和歌曲信息到 PAGE-SOURCES 的恢复路径，设置页不出现来源入口。
- [ ] 跑 DAO/Notifier/Widget/集成交互与覆盖升级数据保留测试。

### Task 6: 精简设置与本地备份恢复

**Files:** `lib/features/settings/`、`lib/features/backup/`、Drift 迁移与备份测试。

**Interfaces:** BackupService、BackupArtifact、RestorePreview、RestoreResult。

- [ ] 先写无效备份、差异预览、安全备份失败、替换失败回滚与迁移保留测试。
- [ ] 实现设置仅外观→备份→关于，以及 SAF 导出、恢复预览、安全备份和事务替换。
- [ ] 接入恢复后来源待授权与全 Provider 刷新，不包含音源/缓存。
- [ ] 运行全部单元/DAO/集成测试与两版 APK 覆盖升级验证。

### Task 7: 全量验收与发布候选

**Files:** `integration_test/`、`docs/qa/reports/`、`docs/release/`。

**Interfaces:** 可复测集成路径、真机证据、签名 APK。

- [ ] 运行 format/analyze/build_runner/全部测试与 release 构建，记录实际输出。
- [ ] 验证权限→扫描→播放→收藏/歌单→备份恢复；覆盖尺寸、2×、TalkBack、减少动态。
- [ ] 完成格式矩阵、长曲库性能、断连、覆盖升级、签名与回滚说明。
- [ ] 独立代码/设计审查并修复 Critical/Important；维护者批准后才交付发布候选。

## 完成定义

- 当前 P0 每项需求均有实现与可复测证据，无静态演示冒充真实功能。
- 设计、架构、数据、API、变更、测试与交接文档同步到实际实现。
- 没有未解释 analyzer 错误、未跑测试、缺失迁移、全局 Toast、越权访问或备份不可逆风险。