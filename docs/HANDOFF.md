---
id: DOC-HANDOFF
title: 项目跨会话交接
status: current
owner: 项目维护者
version: 7.0.0
updated: 2026-12-24
supersedes: 6.x
tags: [handoff, flutter, task-3, playback, device]
---

# 项目跨会话交接

## 1. 当前状态

- Task 3 代码、复核、自动验证与大部分真机验收已完成，分支 `feat/task-3-playback-engine`，BASE `e1df96f`，HEAD `382ba06`，已推送。
- 唯一剩余项：输出断连真机验证（需物理拔耳机/断蓝牙）。完成后才可进入 Task 4。

## 2. Task 3 交付

- 四态队列、未播尾段随机、手动段、requestId/queueVersion、加载中队列 rebase、自然坏曲一轮推进。
- **单播放器**适配器（BUG-005）：just_audio_background 只允许一个 AudioPlayer；失败切歌用旧曲目+位置恢复并保持原播放/暂停状态，恢复后事件携带当前 requestId。
- `initializePlaybackBackground()` 由 main 与 integration_test 共用；通知权限并发去重、焦点/断连、Drift v4 快照、串行保存与 dispose flush。

## 3. 验证

- Flutter 90/90、播放专项 42/42、原生 10/10；analyze、`:app:lintDebug`、设计校验、debug APK 通过。
- CI：51511615204、51514241339 通过；51524882441（382ba06）见 Actions。
- 真机 Android 15（Xiaomi 2201122C）通过：播放/切歌/定位/暂停/快照恢复；坏源恢复旧曲；Home 后台（36 秒仍 PLAYING）与系统媒体暂停/播放；格式 AAC/ALAC/M4A/OGG/OPUS/WAV/FLAC/MP3。
- 报告：`docs/qa/reports/2026-12-24-flutter-task3-playback-engine.md`。

## 4. 未覆盖与下一步

- 输出断连：`am broadcast AUDIO_BECOMING_NOISY` 被 SecurityException 拒绝（受保护广播），无法用 ADB 模拟。需插入有线耳机或连接蓝牙耳机播放后物理断开，运行 `flutter test integration_test/playback_test.dart -d ae7b51b1 --plain-name 'output disconnect pauses and explicit resume works'`，在 TASK3_DISCONNECT_READY 后断开输出。
- 最近任务续播为可选项，未测；API 32 与真实大曲库性能未覆盖。
- MIUI 会间歇性拒绝安装（INSTALL_FAILED_USER_RESTRICTED）并清空重装后的运行时权限：重试 `adb install -r`，再 `pm grant READ_MEDIA_AUDIO` / `POST_NOTIFICATIONS`。
