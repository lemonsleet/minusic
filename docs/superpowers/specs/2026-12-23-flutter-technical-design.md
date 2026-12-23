---
id: DOC-FLUTTER-TECHNICAL-DESIGN
title: Android 本地音乐播放器 Flutter 技术设计
status: approved
owner: 项目维护者
version: 1.0.0
updated: 2026-12-23
supersedes: null
tags: [flutter, architecture, riverpod, drift, go-router, android]
---

# Android 本地音乐播放器 Flutter 技术设计

> 状态：维护者已批准技术方向与开工；按实施计划逐任务验收。

## 已确认技术方向

- 新建正式 Flutter 产品工程，不把 `m0-android-probe` 直接扩成产品；探针只提供已验证经验和平台实现参考。
- 使用 feature-first：`features/<feature>/{data,domain?,ui}`；复杂逻辑才设置 domain。
- 使用 Riverpod 管理异步状态，go_router 管理声明式路由，Drift 管理 SQLite 持久化与响应式查询。
- 继续使用自写 Kotlin MediaStore 桥、permission_handler、just_audio、just_audio_background、audio_session；不重新引入已证明构建不兼容的 on_audio_query。
- `JustAudioBackground.init()` 在 runApp 前执行，MainActivity 继承 AudioServiceActivity。
- 首版只做当前 P0；歌词、暗色、多语言、专辑页面等保持后置，但语义 Tokens 和 ARB 从工程骨架开始准备。

## 核心结构

- `core/`：DI、主题、ARB、本地化、共享 AppDatabase、通用错误与工具。
- `shared/`：跨功能模型、固定底部控制、封面、内嵌反馈等共享 UI。
- `features/onboarding|library|player|collections|settings|backup/`：各自包含 data/ui，library/player/backup 另设 domain。
- UI → 可选 use case → Repository → Service/DAO；UI 不直接访问插件、MethodChannel 或数据库。

## 关键模块

- LibraryRepository：扫描、分页查询、搜索、失败重试、曲库 Stream。
- QueueEngine：纯 Dart 的来源段/手动段、四态模式、上一首规则和过期操作序号。
- PlaybackController：统一 PlaybackSnapshot 与播放命令；跨页面单实例。
- ClassificationEngine：原始标签、别名映射、多类归属、手动覆盖。
- BackupService：导出、恢复预览、安全备份、整包替换与失败回滚。
- AppShell/FloatingNavBar：跨路由保持中央按钮锚点，按路由切换左右槽位。

## 实施顺序与门禁

1. 工程骨架：Tokens、ARB、Riverpod、go_router、Drift、测试基础设施。
2. 核心竖切：权限→扫描→Drift 曲库→音乐列表→播放/后台→固定三槽播放页。
3. 曲库管理：歌手/分类/搜索、收藏/最近/歌单、来源恢复。
4. 设置与备份：精简设置、恢复预览、安全备份、整包替换与回滚。
5. 体验交付：动效、无障碍、大字体、性能、格式/断连/覆盖升级和签名 APK。

每阶段先写失败测试，再实现；静态分析、单元/DAO/Notifier/Widget 测试通过后才能进入下一阶段。真机权限、后台、格式、断连和升级保留不得由模拟器或 HTML 证据替代。