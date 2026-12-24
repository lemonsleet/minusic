# Task 3 播放引擎、后台与恢复验证

日期：2026-12-24；分支：`feat/task-3-playback-engine`；BASE：`e1df96f53536cdb5b642ec9ca3fd0281538d3a50`；实现 HEAD：`3307c4c`。

## 实现范围

- 四态模式、来源段+手动段、稳定 entryId、只洗牌未播尾段、上一首超过 3 秒回开头。
- requestId/queueVersion 防旧命令与事件；加载期间手动编辑 rebase；候选 AudioPlayer 成功加载后才替换，交接竞态可恢复旧播放。
- 播放/暂停/定位、自然坏曲每轮每项最多尝试一次、通知权限并发去重、焦点与输出断连处理。
- Drift v4 单行快照、逐步迁移、只接受最新版本、5 秒进度保存与 dispose flush；重启默认暂停。
- JustAudioBackground 先于 runApp、AudioServiceActivity、mediaPlayback 前台服务及真机 integration_test。

## 自动验证

- `flutter analyze`：No issues found。
- `flutter test`：**87/87 通过**；其中 `test/features/player` **39/39 通过**。
- `./gradlew.bat :app:testDebugUnitTest --rerun-tasks`：BUILD SUCCESSFUL，JUnit **10/10 通过**。
- `./gradlew.bat :app:lintDebug`：BUILD SUCCESSFUL。全模块 `lintDebug` 另会在第三方 audio_session 0.1.25 源码报告 19 个既有 lint 错误；未修改 Pub Cache。
- `dart run build_runner build --delete-conflicting-outputs` 与 `dart run drift_dev make-migrations` 成功；v1–v4 组合迁移和 v3→v4 设置保留通过。
- 独立复核发现 1 Critical + 3 Important + 4 Minor，均完成一轮 RED→GREEN 修复：交接 await 竞态、队列编辑覆盖、未播段随机、自然坏曲推进、保存 flush、焦点释放、通知并发和证据措辞。
- 首版实现提交 `ff6dd52` 的 GitHub Actions run `51511615204` 全部通过；复核修复提交 `3307c4c` 对应 run `51514241339` 同样全部通过。

## 产物

- `app/build/app/outputs/flutter-apk/app-debug.apk`
- 大小：152,320,683 bytes；SHA-256：`88EB5CEAB603BB877165CFAEBBAA6ECA3AF33BCD63C8C36CCD466CED57389437`。
- 构建环境：Flutter 3.35.7、Dart 3.9.2、Java 17、minSdk26、compile/targetSdk35。

## 真机状态与阻塞

设备：Xiaomi 2201122C，Android 15/API 35，adb `ae7b51b1`。

1. 首次运行安装成功，但 MIUI 通知权限弹窗未返回，测试 12 分钟超时，未进入播放断言。随后已通过 adb 授予 `POST_NOTIFICATIONS` 和 `READ_MEDIA_AUDIO`。
2. 修复版 APK 构建成功，但 Flutter 安装与单独 `adb install -r` 均返回 `INSTALL_FAILED_USER_RESTRICTED: Install canceled by user`。已请求维护者开启“USB 安装/通过 USB 安装应用”。
3. 因此真实音频格式、Home 后台、系统媒体控制、输出断连均**未验收**；最近任务续播未测且仅为可选项。`integration_test/playback_test.dart` 是可复测入口，不是通过证据。

## 下一步

维护者开启 USB 安装后，重跑 `flutter test integration_test/playback_test.dart -d ae7b51b1`，再以 `--dart-define=DEVICE_MEDIA_STEPS=true` 运行并按日志执行 Home/媒体键；断连需真实耳机或蓝牙环境。完成后本报告才能标记 Task 3 真机通过。
