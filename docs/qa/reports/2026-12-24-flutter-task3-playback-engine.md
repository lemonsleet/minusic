# Task 3 播放引擎、后台与恢复验证

日期：2026-12-24；分支：`feat/task-3-playback-engine`；BASE：`e1df96f53536cdb5b642ec9ca3fd0281538d3a50`。实现提交 `ff6dd52` → 独立复核修复 `3307c4c` → 真机缺陷修复 `382ba06`（HEAD）。

## 实现范围

- 四态模式、来源段+手动段、稳定 entryId、只洗牌未播尾段、上一首超过 3 秒回开头。
- requestId/queueVersion 防旧命令与事件；加载期间手动编辑 rebase；自然坏曲每轮每项最多尝试一次。
- 播放/暂停/定位、通知权限并发去重、焦点与输出断连处理、5 秒进度保存与 dispose flush。
- Drift v4 单行快照、逐步迁移、只接受最新版本；重启默认暂停。
- JustAudioBackground 先于 runApp、AudioServiceActivity、mediaPlayback 前台服务。
- **单播放器**：`just_audio_background` 只允许一个 AudioPlayer 实例，适配器常驻一个播放器；切歌加载失败时用旧曲目和已记录位置恢复播放/暂停状态，并把恢复后的事件标记为当前 requestId（BUG-005）。
- `initializePlaybackBackground()` 由 `main.dart` 与真机 integration_test 共用，保证测试走真实后台媒体会话。

## 自动验证

- `flutter analyze`：No issues found。
- `flutter test`：**90/90 通过**；其中 `test/features/player` **42/42 通过**。
- `./gradlew.bat :app:testDebugUnitTest --rerun-tasks`：BUILD SUCCESSFUL，JUnit **10/10 通过**。
- `./gradlew.bat :app:lintDebug`：BUILD SUCCESSFUL。全模块 `lintDebug` 另会在第三方 audio_session 0.1.25 源码报告 19 个既有 lint 错误；未修改 Pub Cache。
- `dart run build_runner build --delete-conflicting-outputs` 与 `dart run drift_dev make-migrations` 成功；v1–v4 组合迁移和 v3→v4 设置保留通过。
- 独立复核发现 1 Critical + 3 Important + 4 Minor，均完成一轮 RED→GREEN 修复：交接 await 竞态、队列编辑覆盖、未播段随机、自然坏曲推进、保存 flush、焦点释放、通知并发和证据措辞。
- GitHub Actions：`51511615204`（ff6dd52）、`51514241339`（3307c4c）、`51524882441`（382ba06，第 2 次运行；首次因 Maven Central 429 限流失败，与代码无关）全部通过；完成记录提交 `87ba2e8` 的 run `51528790274` 同样通过。

## 真机验收（Xiaomi 2201122C，Android 15 / API 35，adb `ae7b51b1`）

| 用例 | 结果 | 证据 |
|---|---|---|
| 播放→切到第二首→定位→暂停→快照恢复 | 通过 | `flutter test integration_test/playback_test.dart -d ae7b51b1 --plain-name 'real audio plays, seeks, pauses and restores paused'`，退出码 0，日志 TASK3_PLAYED→SWITCH_START→SWITCHED→RESTORED |
| 坏音源加载失败后恢复旧曲 | 通过 | `--plain-name 'a bad source restores the previous audio'`，退出码 0，`TASK3_BAD_SOURCE_POSITIONS=16:4986`（恢复后持续产生进度） |
| Home 后台 + 系统媒体控制 | 通过 | `--dart-define=DEVICE_MEDIA_STEPS=true --plain-name 'Home background and system media controls preserve playback state'`，退出码 0。主机 `dumpsys media_session`：播放中 state=PLAYING；发送 KEYCODE_HOME 后焦点为桌面，3 秒与 36 秒后仍 PLAYING；KEYCODE_MEDIA_PAUSE → PAUSED；KEYCODE_MEDIA_PLAY → PLAYING |
| 格式矩阵 | 通过 | `--plain-name 'formats in the device library decode and advance'`，退出码 0，`TASK3_FORMATS S-FMT-AAC=playing:1165 S-FMT-ALAC=playing:1205 S-FMT-M4A=playing:1205 S-FMT-OGG=playing:1204 S-FMT-OPUS=playing:1204 S-FMT-WAV=playing:1205 S-U59=playing:1173 S-TAG-MULTI=playing:1188`（AAC/ALAC/M4A/OGG/OPUS/WAV/FLAC/MP3 均加载、播放、进度前进） |
| 输出断连（蓝牙耳机断开） | 通过 | 设备连接蓝牙 A2DP 耳机（`dumpsys audio` 输出 `bt_a2dp`）播放中由维护者断开耳机。`flutter test integration_test/playback_test.dart -d ae7b51b1 --plain-name 'output disconnect pauses and explicit resume works'`，退出码 0；日志 `TASK3_DISCONNECT_READY` → 约 20 秒后 `TASK3_DISCONNECT_PAUSED` → `TASK3_DISCONNECT_RESUMED`。测试等待 deviceLost 的窗口已由 60 秒放宽为 5 分钟以便人工断开 |

补充：断连测试的等待窗口在最后一次真机运行前由 60 秒放宽为 5 分钟（仅测试代码，无产品逻辑变化）。`flutter test` 在 MIUI 上会先卸载再安装，运行时权限被清空；每次运行前用 `adb install -r` + `pm grant READ_MEDIA_AUDIO/POST_NOTIFICATIONS` 并关闭权限弹窗。MIUI 的 USB 安装限制仍会间歇性拒绝安装（`INSTALL_FAILED_USER_RESTRICTED`），重试可成功。

## 真机发现并修复的缺陷

- **BUG-005（严重，已修复）**：初版用两个 AudioPlayer 做候选交换；`just_audio_background` 只允许一个播放器实例，正式应用第二首起加载失败，系统媒体会话为 NONE、媒体键无效。集成测试当时未初始化后台插件，所以此前“播放通过”只证明出声。
- 修复 `382ba06`：单播放器常驻，失败时恢复旧曲与位置并保持原播放/暂停状态；恢复后进度事件携带当前 requestId，避免被控制器当作过期丢弃。新增适配器契约测试（单播放器、失败恢复位置、过期加载不覆盖、恢复事件标记、焦点释放）。

## 产物

- `app/build/app/outputs/flutter-apk/app-debug.apk`（382ba06 构建，2026-12-24 14:13）
- 大小：152,320,683 bytes；SHA-256：`7D272AC41F9D42D6DC38DA8612E183CADF865F0C2A90515FB24AF95DAAD3E033`。
- 构建环境：Flutter 3.35.7、Dart 3.9.2、Java 17、minSdk26、compile/targetSdk35。

## 未覆盖

- 最近任务划掉后续播：规格为可选项，未测。
- API 32 与真实大曲库性能未覆盖。

## 结论与下一步

- Task 3 五项真机门禁（播放/切歌/恢复、坏源恢复、Home 后台与媒体控制、格式矩阵、输出断连）全部通过；自动验证与 CI 通过。
- Task 3 可标记完成，下一任务为 Task 4：AppShell、固定三槽与播放页。
