---
id: QA-2026-12-24-TASK6
title: Task 6 精简设置与本地备份恢复验证报告
status: automatic-verified-review-pending
owner: 项目维护者
version: 1.0.0
updated: 2026-12-24
tags: [task-6, settings, backup, restore, saf, verification]
---

# Task 6 验证报告

## 1. 范围

- 分支 `feat/task-6-settings-backup`，起点 `04e073a`，实现提交 ebe4952/951982f/6ce4ad7/6ff648e。
- 精简设置：外观→本地备份与恢复→关于与第三方许可；无来源扫描、30 秒过滤、后台播放、减少动态开关入口。
- 本地备份恢复：favorites/playlists+items/genre_overrides/play_history/settings；format=minusic-backup、version=1、appSchemaVersion=7；不含音源/缓存/播放队列/快照/系统授权。
- 恢复：校验→差异预览→安全备份成功→单事务整包替换→失败回滚；缺失 trackId 阻止替换。

## 2. 实际验证

环境：Flutter 3.35.7、Dart 3.9.2，工作区 SDK snapshot 入口。

| 命令 | 结果 | 退出码 |
|---|---|---|
| dart format . → --set-exit-if-changed . | 134 文件，0 changed | 0 |
| flutter gen-l10n | 成功 | 0 |
| flutter analyze | No issues found | 0 |
| flutter test | **228/228 passed**（Task 6 新增 23 项） | 0 |
| ./gradlew testDebugUnitTest | BUILD SUCCESSFUL | 0 |
| flutter build apk --debug | 成功 | 0 |

关键覆盖：编解码往返/外域/错误版本/截断/重复 ID/非法行；导出五类数据+设置；缺失 trackId 预览阻止替换；安全备份取消/失败不替换；外键失败回滚全部五类；重复歌单项顺序/分类/历史保留且不纳入播放快照；恢复重校验幽灵引用。

- Dart 网关：参数、取消 null、URI 读取、平台错误→typed failure（4/4）。
- 原生 `BackupDocumentBridgeTest`：UTF-8 读写与 32 MiB 上限通过。
- 页面：导出成功/取消/失败内嵌反馈；恢复选择→预览→确认经真实 Drift 栈恢复收藏；设置三项顺序/禁止入口/2.0× 可滚动与语义标签。
- 集成 `integration_test/backup_test.dart`：内存数据库端到端恢复通过（不读真实曲库）。

APK：`app/build/app/outputs/flutter-apk/app-debug.apk`；189,808,550 bytes；SHA-256 `116B5562962258A29341E368EB603E4E258DF82A0E21BEC0A2C5CFA5CBD1D904`。

## 3. 独立复核

进行中（whole-branch 代码/设计复核），结果稍后补入。

## 4. 未完成与门禁说明

- 真实 SAF 读写、TalkBack、系统键盘、生命周期、2× 真机、长曲库性能、两版 APK 覆盖升级与签名发布均留 Task 7，未在本任务宣称通过。
- 构建仍提示 integration_test/sqflite_android 建议 compileSdk 36；项目保持 35，构建成功，未擅自升级。
- 原生 Activity 的 picker 生命周期与持久授权需真机验证；本任务仅验证了 Dart 网关与可 JVM 测试的读写/大小上限逻辑。
