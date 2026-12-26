---
id: DOC-ENG-SDK-UPGRADE-350
title: Flutter 3.50.4 / Dart 3.14.4 SDK 升级方案与验证记录
status: completed
owner: 项目维护者
version: 1.0.0
updated: 2026-12-25
---

# Flutter 3.50.4 / Dart 3.14.4 升级方案

## 1. 范围与隔离
- 执行环境：独立 worktree `E:/deepseek-harness/work-workspace/lmp-sdk-upgrade`，分支 `feat/flutter-sdk-upgrade`（基线 `52d1d66`）。不碰主工作副本 `local-music-player`。
- 新 SDK：`.tools/flutter-3.50.4`（SHA-256 与官方 manifest 校验一致 `e0a7cf…3bece2`）；旧 SDK `.tools/flutter`（3.35.7）原样保留，回退即切回原入口。
- 升级范围：Flutter SDK、Dart SDK、受兼容约束影响的 Dart 依赖与 analyzer 插件链、必要的 Android Gradle/AGP 配置；功能行为保持不变，不改 UI/交互/业务逻辑（除编译适配必须外）。

## 2. 关键依赖约束事实（2026-12-25 pub.dev API 实查）
- `custom_lint 0.8.1` 停更于 analyzer ^8.0.0，与 `riverpod_lint 3.2.0`（analyzer >=13 <15）冲突；改用 `analysis_options.yaml` 顶层 `plugins`（analysis_server_plugin 原生机制）注册 `riverpod_lint`，移除 `custom_lint`。
- `flutter_riverpod` ^3.5.0、`drift` ^2.36.0 + `drift_dev` ^2.36.0 + `drift_flutter` ^0.3.1、`go_router` ^18.2.1、`permission_handler` ^13.1.1、`build_runner` ^2.17.2、`flutter_lints` ^6.0.0、`path_provider` ^2.1.7。
- 音频链：测试 `just_audio` ^0.10.6 与 `just_audio_background 0.0.1-beta.17` 共存；若解析或测试失败，回退 `just_audio` 原版本隔离变量，并如实记录。

## 3. 已执行验证与证据（2026-12-25，实际命令与退出码）

### 通过
- SDK 下载：中国镜像 `storage.flutter-io.cn`，1,874,685,287 bytes，SHA-256 `e0a7cffff696d6ecb906d4d67b1366a2b35889927f833c47aa994266693bece2` 与 Google 官方发布清单一致。
- SDK 版本：`Flutter 3.50.4 / Dart 3.14.4 / DevTools 2.61.0`（`flutter --version` exit 0）。
- `pub get`：exit 0；`just_audio 0.10.6` 与 `just_audio_background 0.0.1-beta.17` 共存解算成功。`riverpod_lint 3.2.0` 改用 `analysis_options.yaml` 顶层 `plugins` 原生插件机制，移除 `custom_lint`（analyzer ^8 与新版不兼容）。
- `build_runner build`：exit 0，83s，276 个输出；`gen-l10n` exit 0。
- `dart format --output=none --set-exit-if-changed .`：141 files, 0 changed（exit 0）。
- `flutter analyze --no-pub`：0 issues（exit 0）。保留 `package:flutter/material.dart` 并加行级 `ignore`（`material_ui` 为独立组件库，SDK 的 `flutter_localizations` 仍绑定 `flutter/material.dart`，贸然全量切换会破坏中文本地化；留待设计重做模块统一决策）。
- `flutter test --no-pub`：**287/287 passed**（exit 0）。3 处适配：语义 `flags.isChecked` 改 `CheckedState.isFalse`（`dart:ui`）；`ReorderableListView.onReorder` → `onReorderItem` 并移除手动 `newIndex -= 1`；`container.exists(p)` → `container.read(p.exists)`；`sources_page.dispose` 缓存 repository 避免 Riverpod 3.5 的 `avoid_ref_inside_state_dispose` warning；`canLoadMore` getter → 方法。
- Android Gradle 配置阶段：Gradle **9.5.0** + AGP **9.3.1** + KGP **2.4.20** + `compileSdk 37`（需安装 `platforms;android-37.0`），Java 17 通过；`compileOptions`/`kotlinOptions` 迁移到 `kotlin.compilerOptions`；`app/build.gradle.kts` 的 release 签名门禁原样保留；`build.gradle.kts` 的子项目 build 目录重定向限定在仓库内模块以避免跨盘路径错误。

### 阻塞（未通过，未标为完成）
- `gradlew.bat testDebugUnitTest lintDebug` 在 `:app:compileDebugKotlin` 处死锁：Gradle 守护进程 `Daemon worker` 停在 `DefaultBuildControllers.awaitCompletion`（`includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")` 复合构建子构建未返回），CPU 5 秒增量 0.015s，日志无编译错误。
- 已排除：Kotlin 增量缓存损坏（独立 `GRADLE_USER_HOME=E:/deepseek-harness/work-workspace/.tools/gradle-upgrade-home` 后 `audio_session:compileDebugKotlin` 通过）、`--no-daemon`、`-Pkotlin.incremental=false`、`--no-parallel --max-workers=1`、独立家目录。
- 现场另有并行会话的 Java/Kotlin 守护进程（PID 38788/41464），全程未动；`Detected multiple Kotlin daemon sessions` 表明多会话共享 `~/.gradle` 会互相干扰，因此并行实现者必须为每会话配置独立 `GRADLE_USER_HOME`。
- 结论：Dart/Flutter 侧升级已验证完成；Android 原生测试/lint/release 构建在本机当前并行条件下未通过，需在无并行会话、干净 `~/.gradle` 的排他窗口重跑确认。未做真机验证。

### 阻塞解除（2026-12-26 排他窗口复验）
- 并行会话唯一改动 `docs/design/**`（21 文件），与本分支零重叠；清空所有 Java 进程后，复合构建死锁消失。
- 新发现 Java 版本硬要求：AGP 9.3.1 的 lint 检测器调用 `List.removeLast()`（Java 21 API），本机 Java 17 触发 `NoSuchMethodError`。安装便携版 Microsoft OpenJDK 21.0.13.1 于 `.tools/jdk-21`，构建时设 `JAVA_HOME` 指向它；系统 Java 17 不变。
- 第三方 lint 误报：`just_audio 0.10.6` 自身 `minSdk=16` 却调用 API 19 与 Media3 opt-in API，产生 137 个与本项目无关的 lint error；在根 `build.gradle.kts` 中仅对仓库外 Pub 缓存子项目禁用 lint 任务，本项目 `:app:lintDebug` 全检保留。
- 本项目 `local.properties` 在 AGP 9 下触发 `PropertyEscape` 误报（即使按提示写 `C\:\\...` 仍报），在 `app/build.gradle.kts` 中仅禁用这一条并注明理由。
- `GeneratedPluginRegistrant.java` 是 gitignored 生成文件：`flutter pub get`（debug）会写入 dev 依赖 `integration_test` 导致 release 编译失败；须用 `flutter build apk --release`（带 pub）在 release 模式下重写。
- KGP 2.4.20 增量缓存在 Pub 缓存插件源码上偶发 `Could not close incremental caches`，已清理 `audio_session` 缓存并在 `android/gradle.properties` 设 `kotlin.incremental=false` 规避。

### 最终全量证据（2026-12-26）
- `gradlew.bat testDebugUnitTest lintDebug lintRelease`（JDK 21 + 独立 GRADLE_USER_HOME）：exit 0。
- `flutter build apk --release`：exit 0，`app-release.apk` 65,921,508 bytes，SHA-256 `5A0352139D2747FDD43CBF2119FB101E2FF88B4FD75D31C49D2B0FAE72B26175`；`apksigner verify --print-certs` 证书 SHA-256 `8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce`，与项目官方 keystore 一致。
- `dart format` 0 changed、`flutter analyze` No issues found!、`flutter test` **287/287 passed**（复跑两次；其中一次全量并发负载下 `appRouterProvider disposes its router with the container` 偶发失败，单跑与复跑均通过，记为 go_router 18.2.1 并发 flake 风险）。
- 未测：Android 15 真机安装/播放/断连/权限矩阵（本次升级未做真机验证）。

## 4. 原验证门禁（按顺序执行）
1. `pub get` 解算成功，`riverpod_lint` 插件确认实际加载生效。
2. `build_runner` 重新生成（Drift 2.36 生成代码变化需实跑验证）。
3. `dart format`、`analyze`、Flutter 测试全量跑通（失败项逐条记录并区分 SDK 适配与新行为）。
4. 原生 Gradle `testDebugUnitTest` / `lintDebug`、release 构建（若 AGP/Gradle/JDK 门槛需抬高，记录具体改动）。
5. 未在真机实测项明确标“未测”，不以模拟/单测冒认真机通过。
