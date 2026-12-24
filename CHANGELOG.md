# Changelog
格式 Keep-a-Changelog；版本 SemVer。
## [Unreleased]
### Added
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
## [0.1.0] - M0 探针
### Added
- Task 6 精简设置与本地备份恢复：设置仅保留外观→本地备份与恢复→关于；SAF 导出/导入（32 MiB 上限、后台 I/O、单飞行选择器、宽松 MIME 过滤 + 严格格式校验）；恢复前一致快照安全备份、并发写比对与单事务回滚，缺失 trackId 拦截，权限请求标记与播放快照不随备份迁移；恢复后刷新用户数据 Provider 并在设置页一次性内嵌展示安全备份位置与待授权来源。经多轮独立复核修复全部 Critical/Important，255 Flutter 测试、原生单测、debug APK 与 CI 通过（真机矩阵留 Task 7）。
- 可行性探针：扫描/播放/后台/覆盖更新真机验证。
