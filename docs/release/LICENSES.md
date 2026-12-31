---
id: DOC-LICENSES
title: 第三方许可说明
status: current
owner: 项目维护者
version: 2.1.0
updated: 2026-12-31
---

# 第三方许可说明

## 1. 项目许可证

minusic 采用 MIT License，完整文本见仓库根目录 [LICENSE](../../LICENSE)。

## 2. 应用内可查看的许可

App 内 `我的 → 设置 → 关于 → 第三方许可` 通过 Flutter 内置 `LicensePage`（`showLicensePage`）展示引擎与 Flutter/Dart 依赖的许可文本（数据来自构建期打包的 `LicenseRegistry`）。已核验按钮可正常打开 `LicensePage` 且无异常（Widget 测试与 `about_page_test.dart` 覆盖）。

## 3. 主要第三方依赖（许可证类别）

### Flutter / Dart 包（`app/pubspec.yaml`）
- 框架与基础：Flutter SDK、Dart SDK（BSD 3-Clause）
- 状态与路由：`flutter_riverpod` 3.0.3、`riverpod` 3.0.3、`go_router` 17.2.3（MIT）
- 数据库：`drift` 2.29.0、`drift_flutter` 0.2.7、`sqlite3` / `sqlite3_flutter_libs` 0.5.42（MIT；底层 SQLite 为 Public Domain）
- 播放与音频会话：`just_audio` 0.9.46、`just_audio_background` 0.0.1-beta.17、`audio_session` 0.1.25、`audio_service` 0.18.19（直接依赖，用于自定义系统媒体控制会话）（MIT）
- 平台与工具：`permission_handler` 11.3.1、`intl` 0.20.2、`cupertino_icons` 1.0.8（MIT）
- 路径与插件平台接口：`path_provider`（实测解析 2.1.7）与 `plugin_platform_interface`（实测解析 2.1.8）均为 **BSD-3-Clause**（`Copyright 2013 The Flutter Authors`，已核对 pub cache 内 LICENSE 原文；此前本节把 `path_provider` 一并归入 MIT 括号有误，本次更正；`app/pubspec.lock` 中两者的版本此前已存在，非本次升级）。
- 光学玻璃环与免麦克风离线节拍律动：`holographic_ring` **0.1.0**（本地 path 依赖 `../../holographic_ring`，MIT License，`Copyright (c) 2026 lemonsleet`），传递使用 `path_provider`（BSD-3-Clause）与 `plugin_platform_interface`（BSD-3-Clause）。
  - **`just_waveform` MIT 署名义务说明**：App 与包均**不依赖、不打包** `just_waveform` 运行时库；但 `holographic_ring` 的 `RhythmDecoder.kt` 中 `MediaExtractor`/`MediaCodec` 解码循环结构借鉴自 `just_waveform`（MIT License，`Copyright (c) 2021 Ryan Heise and the project contributors`）。该版权与 MIT 许可全文已保留在 `holographic_ring` 包根 `NOTICE`、`RhythmDecoder.kt` 文件头注释与包 `README.md` 中；minusic 通过源码依赖 `holographic_ring` 分发时，包根 `NOTICE` 随包源码保留。Flutter 的 `LicenseRegistry` 会自动收集包 `LICENSE`（MIT）及 `path_provider`/`plugin_platform_interface`（BSD-3-Clause）文本供 `LicensePage` 展示；若后续希望 `LicensePage` 额外展示 `just_waveform` NOTICE 全文，可在 minusic 的 `LicenseRegistry` 中显式 `addLicense` 补充（当前未改 `main.dart`/关于页代码，列为可选后续项）。

### Android 原生库（Gradle 合并依赖）
- **AndroidX Media3**（`androidx.media3:media3-common:1.4.1`、`androidx.media3:media3-exoplayer:1.4.1` 等，ExoPlayer 内核，供 `just_audio` 解码播放）：Apache License 2.0。
- **AndroidX 组件**（`androidx.core`、`androidx.media`、`androidx.window:window:1.2.0` 等）：Apache License 2.0。
- **Kotlin 标准库 / Kotlinx Coroutines**：Apache License 2.0（由 Kotlin/Android Gradle 插件及 Media3/Riverpod 等引入）。
- **JNI / Native 辅助**（`jni`、`sqlite3_flutter_libs` 内置原生库）：MIT / 各库对应开源许可（`sqlite3` 为 Public Domain）。

许可全文在线参考（Apache License 2.0）：https://www.apache.org/licenses/LICENSE-2.0 ；MIT License：https://opensource.org/licenses/MIT ；BSD-3-Clause：https://opensource.org/licenses/BSD-3-Clause 。

## 4. FFmpeg 边界说明

**App 本身不打包、不分发 FFmpeg 二进制或编解码库。** 音频解码完全由 Android 系统 MediaCodec / ExoPlayer（Media3）完成。
FFmpeg 仅在开发/测试阶段于 PC 宿主机命令行运行，用于生成自动化测试音频样本与合成千级性能测试样本，不随应用分发；因此应用分发不受 FFmpeg LGPL/GPL 构建配置义务的约束。若未来版本改为在 App 内打包 FFmpeg，必须先重新审查构建选项、专利与 LGPL/GPL 许可义务。


## 5. Lucide 矢量路径（`app/lib/ui/icons.dart` 内 MinusicIcons）

部分矢量图标路径移植自 Lucide 图标集（24×24 viewBox，stroke 线稿），通过项目自建 `MinusicIcons` CustomPainter 直接绘制，未打包任何第三方字体或图标运行时依赖。图标映射快照见 `scripts/lucide-icon-map.json`。

Lucide 采用 ISC License：

```
ISC License

Copyright (c) for portions of Lucide are held by Cole Bemis 2013-2022 as part of Feather (MIT).
All other copyright (c) for Lucide are held by Lucide Contributors 2022.

Permission to use, copy, modify, and/or distribute this software for any
purpose with or without fee is hereby granted, provided that the above
copyright notice and this permission notice appear in all copies.

THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES
WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF
MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR
ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES
WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN
ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF
OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.
```

来源：https://lucide.dev/license ；Feather（部分图标源）MIT License：https://github.com/feathericons/feather/blob/main/LICENSE 。
