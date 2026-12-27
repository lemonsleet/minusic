# Changelog
格式 Keep-a-Changelog；版本 SemVer。
## [Unreleased]
### Added
- 弹窗系统设计 v1.12.0（仅设计包与原型，Flutter 未编码）：确认重要 Toast 顶部悬浮与消息 Toast 底部悬浮双通道（亮白暗深、零文档流占位），Dialog 明暗四套模板与焦点/键盘/异步失败契约；同步 `DESIGN.md`、`PAGES.md`、`MOTION.md`、`A11Y.md`、PRD/REQUIREMENTS 与 `validate_design.py`。原 2026-12-23 零 Toast 条款在设计层废止。
- 合并与工具链：M1 Task 1–7、M1.1、设计 v1.10.0 文档与 Flutter 3.50.4 / Dart 3.14.4 升级（Gradle 9.5.0 / AGP 9.3.1 / JDK 21、compileSdk 37）已全部合入 `main`；本地仅保留 `main`，远端历史分支未删。tag 与正式发布仍冻结。
- 项目级 Skills 治理：22 个 Flutter/Dart skill 收敛至 `.dsh/skills/`（18 个自全局迁入、4 个联网精选下载：flutter-improving-accessibility、flutter-animating-apps、flutter-performance、run-migration）；11 个不适用/冲突 skill 移出全局并归档（含需 Dart 3.13+ 的 dart-use-primary-constructors）；附 README 使用约定与 LICENSES 许可归属。
- M1.1 体验救火：非破坏扫描与缺失文件完成后对账、resume 不再自动全库重扫、在途扫描请求合并、点歌等待播放引擎并严格按当前列表顺序入队；首屏移除流派胶囊平铺，扫描/来源提示降噪。已构建 `0.2.0+4` 真机 dogfood 包，287 Flutter 测试与 33 原生单测通过。
- Task 6 精简设置与本地备份恢复：设置仅保留外观→本地备份与恢复→关于；SAF 导出/导入（32 MiB 上限、后台 I/O、单飞行选择器、宽松 MIME 过滤 + 严格格式校验）；恢复前一致快照安全备份、并发写比对与单事务回滚，缺失 trackId 拦截，权限请求标记与播放快照不随备份迁移；恢复后刷新用户数据 Provider 并在设置页一次性内嵌展示安全备份位置与待授权来源。经多轮独立复核修复全部 Critical/Important，255 Flutter 测试、原生单测、debug APK 与 CI 通过（真机矩阵留 Task 7）。
- Task 5 独立代码/设计复核：13 组 Important 已修复，包括重复歌单播放、来源对账安全、历史计时、分类/撤销竞态、稳定排序、多选返回、Provider 生命周期、长列表分页与批量反馈；205 Flutter 测试、analyze、原生单测及 debug APK 通过。
- Task 5 浏览、收藏、最近播放、完整歌单与来源恢复：歌手/分类/搜索、多值及手动分类、队列基本操作、scoped undo、失联引用保留；Drift v7 play_history/genre_overrides/genre_aliases 与迁移。180 Flutter 测试及 Android 15 collections 集成通过。
- Task 4 AppShell、固定三槽与播放页：208×62dp 底座、56dp 中央锚点、48dp 切歌、单模式循环、收藏撤销、加入歌单/歌曲信息、内嵌反馈、减少动态、360/390/480 与 2.0× 适配；独立复核 Critical/Important 已修复。
- Drift v5 favorites、v6 playlists/playlist_items 与逐步迁移；StartupController 统一权限启动与分支路由。
- Task 3 播放引擎、四态队列、后台媒体服务、通知/断连、Drift v4 快照恢复与真机测试入口；独立复核问题已修复。
- Task 3 真机验收（Android 15）全部通过：播放/切歌/恢复、坏源恢复、Home 后台、系统媒体控制、8 种格式、蓝牙耳机断连自动暂停与手动恢复；修复 BUG-005（just_audio_background 单实例，改为单播放器+失败恢复旧曲）。Task 3 完成。
- Task 2 权限四态、MediaStore/SAF、内容身份、元数据、Drift v3 曲库、keyset 分页及自动验证；真机门禁待 USB 安装授权。
- Task 2 完成：真实 SAF 导入、跨来源去重与冷启动通过；修复 SAF 恢复误取消（BUG-004）。
- 文档体系重组为 product/adr/design/arch/eng/qa/release。
- 设计系统深化稿（待审批）。
### Decided
- M0：Android 单平台/Flutter/签名APK/自动扫歌/时长过滤/浮动胶囊导航。

## [0.2.0] - 2026-12-25（发布候选）
### Added
- 本地完整媒体库播放体验（M1 Task 1–6）：MediaStore 扫描与 SAF 补充、跨来源去重、多值流派分类与手动分类、收藏/最近/歌单（支持重复项与撤销）、四态队列播放、后台与系统媒体控制、输出断连防外放、AppShell 固定三槽与播放页、浏览/搜索/分页、精简设置与本地备份安全恢复。
- 关于页通过 `AppVersionRepository`（MethodChannel `PackageInfo`）实时读取真实 `versionName+versionCode`，兼容 API 26 起并在异常时回退内置版本。
- 独立 release 签名配置与 fail-closed 构建门禁（禁止 release 回退 debug 签名）。

### Fixed
- 修复独立终审 Critical（`MainActivity.kt` 在 API 26–27 调用 `longVersionCode` 的 `NoSuchMethodError` 风险）与签名门禁字段/文件/任务覆盖 Important，以及 `TrackTile` 菜单按钮触控尺寸（48×48dp）、尾部文本溢出、`undo` 防重入、LIKE 通配符转义断言等。

### Verified
- 版本 `0.2.0+3` 作为发布候选：`0.2.0+2 → 0.2.0+3` 同证书覆盖升级数据保留与降级拒绝（`INSTALL_FAILED_VERSION_DOWNGRADE`）在 Xiaomi 2201122C（Android 15）通过；269 Flutter 测试、33 原生 XML 单测、lintDebug/lintRelease、release 构建与两轮独立复核（最终 Ready to release: Yes）通过。

## [0.1.0] - M0 探针
### Added
- 可行性探针：扫描/播放/后台/覆盖更新真机验证。