---
id: QA-REPORT-2026-12-31-HOLO-RING-PKG
title: 开源插件包 holographic_ring 与 minusic 外部接入实施与验证报告
status: review
owner: 项目维护者
version: 1.2.0
updated: 2027-01-01
supersedes: null
tags: [qa, holographic-ring, open-source-plugin, rhythm, beat-detection, minusic-integration, device-verified]
---

# 开源插件包 `holographic_ring` 与 minusic 外部接入：实施与验证报告

- 任务 / 规格编号：`SPEC-2026-12-31-HOLO-RING-OPENSOURCE-PKG`（`docs/superpowers/specs/2026-12-31-holographic-ring-open-source-package-design.md`）。
- 证据目录索引：`docs/qa/evidence/2026-12-31-holographic-ring-pkg/README.md`（含逐文件字节数与 SHA-256）。
- 独立代码审查记录：`docs/qa/evidence/2026-12-31-holographic-ring-pkg/code_review_and_disposition.md`。
- 审查后（`52d66ca`）真机回归与 git tag `v0.1.0` 门禁精选证据：`docs/qa/evidence/2027-01-01-hr-pkg-postfix-regression/README.md`。

## 0. 一句话结论与重要边界（先读）

> **2027-01-01 状态更新（晚于本节初版快照）**：维护者已于 2026-12-31 晚当次授权 GitHub 建仓/push/tag、minusic 依赖切 git tag `v0.1.0` 与 `.ringdemo` 真机回归。包仓已公开推送 `feat/initial-plugin`（精确 `52d66ca`）与 tag `v0.1.0`；`52d66ca` 隔离包真机回归已补测通过；minusic 已切 git tag `v0.1.0` 并通过全量门禁后推送 `feat/player-holographic-ring-pkg`。下方 §0–§10 保留原实施会话时间快照，最新权威状态以本节提示、§11、`docs/STATUS.md` 与 `docs/HANDOFF.md` 为准。

开源包 `holographic_ring 0.1.0` 已在独立目录完成开发、合规核验、TDD 测试、真机两阶段验证与独立只读代码审查，审查发现的 **1 Critical / 3 Important** 及选定 Minor 已全部按 TDD 修复并本地提交；minusic 已在独立新分支完成外部包接入与全量 PC 门禁、签名/权限核验，并做本地 commit。**两仓均只本地 commit，未 push、未打 tag、未合并 `main`、未建 GitHub 仓、未执行任何 `dart pub publish`（含 `--dry-run`）。**

> **三条必须知悉的边界（不可省略）**：
> 1. **正式包在设备锁释放后被外部 ADB 会话覆盖安装（非本会话所为）**：本会话于 **2026-12-31 19:31:29** 完成设备清理并释放 `.device-zeus.lock` 时，正式包 `com.lemonsleet.minusic` 实测仍为 `versionCode=9`、`lastUpdateTime=2026-12-30 16:54:27`（证据 `device_cleanup_summary.json`）。此后本会话**未再对手机发出任何写命令、安装命令或 force-stop**（20:53 的 release 构建仅在 PC 生成文件）。但 21:08 只读核验发现：正式包 `firstInstallTime=2026-12-31 20:31:47`、`lastUpdateTime=2026-12-31 20:59:20`，机内 `base.apk` 为 **99,448,483 B** 的 **DEBUGGABLE** 构建（SHA-256 `c654e456d39f5ca215b4a8a4122bebca6f2c027b4dc0a382f10b239e2020cf71`），logcat 显示 20:59:17 被 `process:9387` force-stop、20:59:20 走 `AdbInstallActivity` 安装并触发 `installer_clear_app_data_caller`、随后由 `com.android.shell` 拉起 MAIN。机上安装包**不是**本会话的任何一个 release 产物；本次外部安装**伴随应用数据被清除**（`firstInstallTime` 重置为 20:31:47 与 `installer_clear_app_data_caller` 日志）。本会话未擅自回滚或重装正式包，留待维护者核查（证据：`formal_package_external_reinstall_observation.json`）。
> 2. **审查修复提交 `52d66ca` 未重新装机跑真机**：真机测试（§4、§5）全部在审查修复前的包构建上完成（包侧 `a3134af`/`cfb4b49` 代码基线）。审查修复新增了 Pigeon `getAudioFileStat` 通道、把 `fileNameFor`/`uriHash` 改为 32 位算法并把量化改为 `roundToInt()`，这些改动在 PC 单测、Kotlin JVM 单测、Web 编译与 release/profile 编译签名核验全部通过，但**未重装到手机做端到端回归**。
> 3. **手机当前 `.ringdemo` 与 PC 最新构建不同**：手机 `com.lemonsleet.minusic.ringdemo` 仍是 19:06:09 安装的 Demo profile 包（SHA-256 `107F025BC7359A83FAC996C35CCC81F0042E85BDF4F3F206A48E9C8A097B13EA`，审查前构建）。审查后构建的 release 与两个 `.ringdemo` profile 包均未安装。

## 1. 仓库与提交基线

| 仓库 | 路径 | 分支 | 基点 / 提交链 | Git 状态与远端 |
|---|---|---|---|---|
| 开源包 | `E:\deepseek-harness\work-workspace\holographic_ring` | `feat/initial-plugin` | `ba19220`（模板 scaffold）→ `0defd09` → `c210e85` → `aae9645` → `a3134af` → `cfb4b49` → `64187de`（dartdoc）→ **`52d66ca`**（审查修复，`52d66ca3cf6dd56af7361f3ece66621d7dd47bee`） | 工作区干净；**无任何 remote**；未 push、未 tag；模板初始分支 `master` 未动 |
| minusic | `E:\deepseek-harness\work-workspace\local-music-player-hyperos-ring` | `feat/player-holographic-ring-pkg` | 从 `21f04eb`（原分支 `feat/player-hyperos-charging-ring` tip，含 D7 代码基线 `ac7d3bb`）切出，本地新增 1 个提交（哈希以 `git log -1` 为准） | **未 push、未合并 `main`**；原分支 `feat/player-hyperos-charging-ring` 与 `origin/feat/player-hyperos-charging-ring` 均保持 `21f04eb` 不变 |

Git 作者统一为 `lemonsleet <39292981+lemonsleet@users.noreply.github.com>`。

## 2. 交付内容与架构落点

### 2.1 开源包 `holographic_ring`（0.1.0）

- **UI 与光学**：`lib/src/ui/holographic_ring.dart`（`HolographicRing`、`HolographicRingPainter`、`holographicRingKey`、`holographicRingPaintKey`、`HolographicEndBehavior`、`HolographicBackgroundMode`）+ `shaders/holographic_ring.frag`（单 pass GLSL，由包 `pubspec.yaml` 的 `flutter.shaders` 声明；30 FPS `Timer.periodic` 全链路限帧 + `RepaintBoundary`）。中心恒无充电文字。
- **Shader key 双回退**：`_sharedProgram()` 先试 `packages/holographic_ring/shaders/holographic_ring.frag`，失败回退裸 `shaders/holographic_ring.frag`（兼容包自身 `flutter_tester` 直接以包根为 asset 根的场景）；测试断言 `debugHasActiveShader == true` 走真 shader 而非静默 fallback。
- **三层解耦与导出**：
  - 主入口 `package:holographic_ring/holographic_ring.dart` 导出组件、模型、`RhythmAnalyzer`、`RhythmCache`、`RhythmController`、`OfflineRhythmSource` / `TimelineRhythmSource` / `SyntheticRhythmSource`、`RhythmPlatformApi` / `PigeonRhythmPlatformApi` 与 Pigeon 数据类（`BandExtractRequest` / `BandExtractResult` / `AudioFileStat`）。
  - 文件图片解码 `decodeRingImageFromFile` 单独放在 `package:holographic_ring/io_image.dart`。
  - **Web 安全条件导入**（`52d66ca`）：`dart:io`（`Directory`/`File`/`Platform`/`path_provider`）与 `dart:isolate`（`Isolate.run`）下沉到 `cache_store_io.dart` / `rhythm_defaults_io.dart`，通过 `if (dart.library.io)` 条件导入；非 IO 平台走 `cache_store_stub.dart`（读恒 miss、写空操作）与 `rhythm_defaults_stub.dart`（离线源默认不支持、同步分析兜底）。`rhythm_cache.dart` 的 FNV 与二进制编码全部改用 32 位精确运算，无任何 64 位整数字面量。
- **原生桥与解码**：标准 `FlutterPlugin` 自动注册（宿主 `MainActivity` 零改动），Pigeon 输入在 `pigeon/messages.dart`（注意：SPEC §3/§4.2 文本写的是 `pigeons/`，实际目录为单数 `pigeon/`，Dart/Kotlin 生成物路径与 SPEC 一致）。`RhythmDecoder.kt` 用系统 `MediaExtractor` + `MediaCodec` 以 `THREAD_PRIORITY_LOWEST` + 25x 限速解码，`RhythmBandFilter.kt` 做 4 频段 RBJ 二阶带通 + 10ms hop 精确余数累加（100 hop = 1 秒采样率整数倍）+ 全曲 95 分位 `refPower` 幅度压缩量化（`roundToInt()`）。支持 MediaStore 与 SAF `content://`，`file://`/裸路径亦可。
- **控制器、缓存与算法**：
  - `loadOfflineTrack` 同 `trackKey+uri` 幂等；切歌先 `cancelExtract(oldRequestId)`；读缓存、原生解码、后台 isolate 分析与 `_applyCurve` 各阶段均检查 `requestId == _activeRequestId && !_disposed`。`requestId` 带实例级唯一前缀（`hr<inst36>_<rand36>_<seq>`），多实例共用一个插件不会互相误取消。
  - 缓存读取前先调 Pigeon `getAudioFileStat(uri)` 获取真实 `sizeBytes`/`mtimeMs`（Kotlin 逐列独立查询，避免部分 SAF provider 缺列导致整行失败），非零即强校验；`uriHash` 恒强校验；`durationMs` 容差 ±2000ms（MediaStore `DURATION` 与 `MediaExtractor` `KEY_DURATION` 容器舍入差）。stat 失败回退为仅 `uriHash` + duration 校验。
  - 文件名固定为 4 个 32 位 FNV-1a 拼接的 **32 个小写 hex 字符 + `.v1.bin`**（无 `-`、无 `/`、无 `..`）；损坏文件在分配列表前先按剩余字节数校验 `bassLen`/`beatCount`；LRU 上限 300 个；原子写（`.tmp` + rename）。
  - 算法：4 频段对数能量正差分 flux（权重 `2.4/1.2/0.6/0.2`）→ ±0.4s 局部均值扣除 → 自相关（lag 33..92 对应 65..180 BPM，120 BPM σ=0.35 八度软先验）→ **甜区八度修正**（在主峰的 2/4 分频候选中选落在 70..185 BPM 甜区且 `ac[cand] >= 0.5 * peakAc` 的最短 lag；代码注释写甜区偏好 70..160 BPM，实际筛选上限为 185 BPM）→ 抛物线插值 → comb-filter 相位对齐与逐拍峰值挑选。`tempoConfidence < 0.35` 判为弱节奏，flowRate 回退慢波（`0.85 + 0.15*bass`），不硬凑拍点。
  - 时钟：外部 `updatePosition` 锚点 + wall clock 插值；`|incoming - predicted| > 120ms` 判 seek → `waveEpoch++`、重锚 `_lastQueryPosMs`、不补发跳过区间鼓点；暂停不发射、恢复不连发；模拟/时间线源在未收到外部 `updatePosition` 时用内部时钟推进。
  - 律动对 shader 的作用：`smoothTempo` 相位积分变速 + bass 呼吸；`beatWave` 8 槽外扩波纹（局部乘算，不污染基础 `waveAmp` 字段）。
- **许可与合规**：`pubspec.yaml` version `0.1.0`、description 139 字符（在 pub.dev 60–180 区间内）、只声明 `android` 平台，运行时依赖仅 `flutter` / `plugin_platform_interface: ^2.0.2`（BSD-3）/ `path_provider: ^2.1.0`（BSD-3）；dev 依赖含 `pigeon: ^29.0.1`（实际解析 29.2.0）。`android/build.gradle.kts` 仅 `google()` + `mavenCentral()`（无 JitPack），原生依赖仅 `kotlinx-coroutines-android:1.9.0`。插件 `AndroidManifest.xml` **0 `<uses-permission>`**（`RECORD_AUDIO` 在插件与 example 包中均无；example App 声明 `READ_MEDIA_AUDIO` / `READ_EXTERNAL_STORAGE(maxSdk 32)` 仅用于自身读曲库）。无 FFmpeg 二进制、无 GPL、无 `Visualizer`/`AudioRecord`。`LICENSE` 为 MIT（`Copyright (c) 2026 lemonsleet`），`NOTICE` 与 `RhythmDecoder.kt` 文件头均含 `just_waveform` MIT（`Copyright (c) 2021 Ryan Heise and the project contributors`）完整署名。README 引用本地 `doc/demo.gif`（2,349,037 B）且无「全球首个 / world first」字样，含平台矩阵与已知限制说明；公开 API 已补齐英文 `///` dartdoc（远超 SPEC ≥50% 目标）。

### 2.2 minusic 接入（分支 `feat/player-holographic-ring-pkg`）

- `app/pubspec.yaml`：精确加入 `holographic_ring: {path: ../../holographic_ring}`，删除 `flutter.shaders` 下旧 `shaders/holographic_charging_ring.frag` 三行。`app/pubspec.lock` 仅新增 `holographic_ring` path 条目（`path_provider` 2.1.7 与 `plugin_platform_interface` 2.1.8 原本就在 HEAD lock 中，非本次新增）。
- 旧文件迁移保护：原 `app/lib/features/player/ui/holographic_charging_ring.dart` 与 `app/shaders/holographic_charging_ring.frag` 通过 **Move-Item 归档移动**（非永久删除）到仓外 `_archive`（路径、SHA-256 与回退方式见 §7）。
- 6 个既有文件同步：
  - `player_page.dart`：import 换为包 `holographic_ring.dart` 与 `io_image.dart`，组件改 `HolographicRing`，**仅新增 3 个参数** `rhythm: ref.watch(rhythmControllerProvider)`、`rhythmMode: HolographicRhythmMode.smoothTempo`、`rhythmAmount: 1.0`，其余参数、点按切播放/暂停、唱片飞行与小唱片逻辑一行未改。
  - `player_disc_flight.dart`：改 import 与类名。`main_ring_demo.dart`：仅更新注释。
  - `debug/holographic_ring_demo_page.dart`：自持 `RhythmController` synthetic 源（`dispose` 释放），新增「律动：关闭 / 变速呼吸 / 鼓点波纹」三态胶囊与 90 / 120 / 160 BPM 按钮。
  - 3 个测试文件（`app_shell_test.dart`、`holographic_charging_ring_test.dart`、`holographic_charging_ring_render_test.dart`）：只改 import、组件类名/key/painter 类名与包 shader asset key（`packages/holographic_ring/shaders/holographic_ring.frag`），**所有原有 testWidgets 场景与像素/shader 断言强度保留未弱化**。全仓 grep 旧类名/旧 key/旧 import 为 0 残留。
- 新增 `app/lib/features/player/rhythm/playback_rhythm_provider.dart`：非 autoDispose `Provider<RhythmController>`；创建时先 `ref.read(playerUiControllerProvider)` 同步一次当前曲目与位置（覆盖「打开播放页时歌已在播」），再 `ref.listen` 监听；仅当 `track.id` 或 `track.uri` 变化且非 null 时调 `loadOfflineTrack(trackKey: t.id, uri: t.uri, durationMs: t.durationMs ?? next.snapshot.durationMs)`，每次回调调 `updatePosition(Duration(milliseconds: next.snapshot.positionMs), isPlaying: status == PlaybackStatus.playing)`；`ref.onDispose(controller.dispose)`。`RhythmController` 内部吞掉平台/磁盘/解码异常，因此 `app_shell_test.dart` 无需 mock 该 provider 即全量通过。

## 3. 门禁实测汇总（真实命令、退出码与摘要）

### 3.1 阶段一 / 包侧最终门禁（精确 HEAD `52d66ca`，2026-12-31 20:57–21:01，工作区跑前跑后干净）

环境：Flutter `3.50.4` / Dart `3.14.4`、JDK 21（`E:\deepseek-harness\work-workspace\.tools\jdk-21`）、Gradle 专用缓存目录。

| 命令（目录） | 退出码 | 结果摘要 | 证据文件（均在证据目录下） |
|---|---|---|---|
| `dart format lib test example/lib pigeon tool` | 0 | 25 files（格式化写入） | `pkg_gate_format_write.txt` |
| `dart format --output=none --set-exit-if-changed lib test example/lib pigeon tool` | 0 | `Formatted 25 files (0 changed)` | `pkg_gate_format_check.txt` |
| `flutter analyze`（包根） | 0 | `No issues found! (ran in 45.9s)` | `pkg_gate_analyze.txt` |
| `flutter analyze`（`example/`） | 0 | `No issues found! (ran in 3.1s)` | `pkg_gate_analyze_example.txt` |
| `flutter test --concurrency=1`（包根） | 0 | **`00:26 +41: All tests passed!`（41/41）** | `pkg_gate_flutter_test.txt` |
| `gradlew.bat :holographic_ring:testDebugUnitTest`（`example/android`） | 0 | `BUILD SUCCESSFUL`；JUnit XML **8 tests / 0 failures / 0 errors / 0 skipped**（21:00:58） | `pkg_gate_kotlin_test.txt` |
| `flutter build apk --profile`（`example/`，无任何手动插件注册） | 0 | `Built build\app\outputs\flutter-apk\app-profile.apk`（85,856,040 B，SHA-256 `4F1FEFBDF2396D9C4C8552E49C64A2F97C402A2304CBE7F6A9F32BF2C1BF3290`） | `pkg_final_example_profile_build.txt` |
| 独立临时 Web 工程 `flutter pub get` + `flutter build web`（依赖 path 指向 `52d66ca` 包） | 0 / 0 | dart2js 编译通过（含 Wasm dry run succeeded），`Built build\web` | `pkg_web_build_green.txt`、`pkg_gate_exit_codes.txt` |

注：额外自加的 `flutter test --platform chrome`（非 SPEC §10 门禁项）在本机出现 `Iframe JS Execution Stalled` 超时（exit 1），原样记录于 `pkg_web_chrome_smoke_env_stall.txt`，**不计为通过**；Web 结论仅限「主入口 Web 编译通过」。

### 3.2 阶段二 minusic 门禁（包 `52d66ca` + minusic 接入工作树，2026-12-31 20:44–20:56）

| 命令（目录） | 退出码 | 结果摘要 | 证据文件 |
|---|---|---|---|
| `flutter pub get`（`app/`） | 0 | `Got dependencies!` | `stage2_gate_pub_get.txt` |
| `dart format lib test` 与 `--output=none --set-exit-if-changed lib test` | 0 / 0 | `Formatted 214 files (0 changed)` | `stage2_gate_format_write.txt`、`stage2_gate_format_check.txt` |
| `flutter analyze --no-pub`（`app/`） | 0 | `No issues found! (ran in 61.1s)` | `stage2_gate_analyze.txt` |
| `flutter test --concurrency=4 --reporter compact`（`app/`） | 0 | **`03:00 +720: All tests passed!`（720/720）** | `stage2_gate_flutter_test.txt` |
| `gradlew.bat :app:testDebugUnitTest`（`app/android`） | 0 | `BUILD SUCCESSFUL in 51s`；JUnit XML **26 tests / 0 failures / 0 errors / 0 skipped** | `stage2_gate_kotlin_test.txt` |
| `flutter build apk --release --android-project-arg=minusic.keyProperties=E:/deepseek-harness/work-workspace/local-music-player/app/android/key.properties`（`app/`） | 0 | `Built ... app-release.apk (65.1MB)`（精确字节 68,296,499 B，SHA-256 `1AF8576E511F2503193CD8DC2AB4A4B916EB2BE8AE9500287DED2ADE386C1816`） | `stage2_gate_release_build.txt` |
| `aapt.exe dump permissions` 对比 D7 release 备份 | — | **added=0 / removed=0，无 `RECORD_AUDIO`** | `stage2_release_permissions_d7.txt`、`stage2_release_permissions_new.txt`、`stage2_apksigner_cert_compare.txt` |
| `apksigner verify --print-certs` 对比 D7 | — | 证书 SHA-256 与 D7 **完全一致**（`8b819e974ba561d5…186939ce`） | `stage2_apksigner_cert_compare.txt` |
| `.ringdemo` profile 播放器构建（`-t` 默认 `lib/main.dart` + `--android-project-arg=ringDemoApplicationIdSuffix=ringdemo`） | 0 | 109,092,279 B，SHA-256 `05996A8E29A1AF377089B741B566EC2C30B6FCAD5366FD5DB04847C2DEBCC557`（**未安装**） | `stage2_gate_profile_player_build.txt`、`postfix_build_artifacts.json` |
| `.ringdemo` profile Demo 构建（`-t lib/main_ring_demo.dart` + `ringDemoApplicationIdSuffix=ringdemo`） | 0 | 80,567,735 B，SHA-256 `7A808C1D772DD1E1B590F6FEC7F78C307B3EFDC750725310EDBD7AFCD62DEBA8`（**未安装**） | `stage2_gate_profile_demo_build.txt`、`postfix_build_artifacts.json` |

提交前再次新鲜执行 `python scripts/validate_design.py`、`dart format --output=none --set-exit-if-changed lib test`、`flutter analyze --no-pub`、`flutter test --concurrency=4 --reporter compact`，结果记录于证据目录 `pre_commit_*.txt`（全部 PASSED / exit 0 后提交）。

## 4. 阶段一真机验证（`holographic_ring` example）

> 环境：Xiaomi `2201122C`（`zeus`），Android 15（API 35），系统 `AQ3A.250226.002`，屏幕 override `1080×2400`、density `420`；渲染后端实测 **Impeller（Vulkan，Adreno 730）**。测试包名 `com.lemonsleet.holographic_ring_example`（与 `.ringdemo` 和正式包隔离）。真机测试均在审查修复前构建上执行。

- **权限与自动注册**：example 无 `RECORD_AUDIO`（`dumpsys package` 核对），全程无「允许麦克风」弹窗；插件无手动 `MainActivity` 注册即自动生效。
- **模拟源双形态像素差（300ms 间隔环带平均像素差，阈值 >5）**：synth `smoothTempo` **40.80**（max 435）、synth `beatWave` **39.73**（max 434）；真歌 `smoothTempo` **30.76**（max 473）、真歌 `beatWave` **41.90**（max 480）。证据：`stage1_ring_pixel_diff_metrics.txt`、`stage1_pure_preview_*.png`。
- **语义与纯净视图**：`uiautomator` 语义树含「变速呼吸 / 鼓点波纹 / 本地真歌 / 全息玻璃环」标签（`stage1_semantics_check.txt`：`hasSmooth=True hasBeatWave=True hasLocal=True hasRingLabel=True`）；双击画面隐藏面板进入纯净预览（`panel=true → false`）并再次双击恢复（`false → true`），见 `stage1_double_tap_preview.txt`、`stage1_ui_hidden_verified.xml`、`stage1_ui_panel_restored.xml`。
- **真歌离线分析（《发如雪》，`content://media/external/audio/media/1000000421`）**：
  - 冷分析约 **14.7s** 就绪（`stage1_real_song_analysis_progress.txt`，t=14.7s `status=就绪`；期间 `status=分析中` 平滑流动）。
  - 暖缓存二次就绪实测 **1.79s / 1.87s**（`stage1_warm_cache_verify.txt`）。注：早期另一轮日志 `cache_warm_check.txt` 出现 13.96s 为未命中轮，不作为暖缓存成绩。
  - 播放期 8s 采样实测触发拍率 **112.5 BPM** vs 估计 **115.6 BPM**（`tempoConfidence=0.06`，低于 0.35 阈值，属弱置信度回退，仍正常发射波纹，`stage1_real_song_beat_rate.txt`）。主观逐拍精对齐度因当前模型无音频回放对拍能力，**仅做了像素与日志拍率核验，未做人耳主观对齐验收**。
  - Seek：2s seek 窗口 beats delta=4、无连波爆发（`stage1_real_song_seek_check.txt`）。
- **阶段一温控（beatWave 纯净 30 FPS 连续 120s，先熄屏冷却 3 分钟）**：电池 **38.8 → 38.3°C**（末值 Δ **-0.5°C**），GPU0 峰值 **47.2°C**（≤0.8°C 与 ≤48°C 双达标；CSV `stage1_thermal_beatwave_120s.csv`，注：早期采集脚本按亮度 128 设定，后续阶段二温控统一改为亮度 21）。

## 5. 阶段二真机验证（隔离包 `.ringdemo`，含 `Isolate.run`）

测试包 `com.lemonsleet.minusic.ringdemo`（App `0.2.0+9` profile）。**本阶段所有真机结果均在审查修复前的构建上测得**（当时 SAF 缓存哈希仍是 64 位 FNV、文件名带 `-`）。

### 5.1 完整播放器 profile（MediaStore、点环、Seek、SAF）

- **点环切播放/暂停**：经 `dumpsys media_session` 实测 `PAUSED(2) → PLAYING(3) → PAUSED(2)` 双向切换通过（`ring_toggle_ok=true`，见 `stage2_player_ring_seek_recheck.json` / `stage2_player_ring_seek_recheck.txt`）。
- **Seek 无连波且 0.5s 级恢复播放**：拖动进度滑块 `(202,1995) → (588,1995)` 后，1.0 / 1.8 / 2.6 / 3.4s 四次采样状态均为 `PLAYING`（曲目《01.夜曲》），位置依次为 **125468 → 126468 → 127338 → 128040 ms**，2.4s 窗口推进 **2572 ms**、严格单调（`seek_no_burst_ok=true`）。
  - 诚实补充：更早一轮在《三国恋》上测 `seek_no_burst_ok=false`，原因是 0.5s 采样点落在 `BUFFERING`（位置 150583ms），1.0s 后已恢复 `PLAYING` 且后续位置 151088→152195→153097ms 正常推进（原始日志已归档至 `_archive` 的 `hr-stage2-evidence/player_iso_recheck.log`），并非鼓点连波。早期其他失败导航/旧进程触摸不响应日志亦一并归档未删。
- **播放态环带像素变化**：播放态 350ms 间隔环带区域（矩形 `[254:1105, 115:965]`）平均像素差 **7.617**（同一曲目《01.夜曲》两次运行分别为 7.72 与 7.62；SAF 播放曲目测得 6.32；早期其他曲目/掩膜测得 53.786）。因区域与曲目不同数值不可直接横比，均 > 0 证明画面持续律动，且 `stage2_player_playing_a.png` / `stage2_player_playing_b.png` 同机双帧留存。
- **SAF `content://` 离线节拍验证（PASSED，`stage2_saf_verified_summary.json`）**：
  - 通过系统 SAF 选择器导入合成 120 BPM 鼓点文件 `hr_saf_beat120.mp3`（每 500ms 一击、60s、MP3 192kbps、1,441,375 B）到 `.ringdemo`：DB 内 trackId `track-e3887746560711148a24502d68daf9a8`，`source.type='saf'`，主文件 URI 为纯 SAF 文档 URI **`content://com.android.providers.downloads.documents/document/msf%3A1000002146`**（持久化权限由宿主既有 `MainActivity.takePersistableUriPermission` 取得）。
  - 搜索结果中同名条目对应 MediaStore 与 SAF 两个独立 track（遵循宿主 DAO 不合并可用副本契约）；用缓存内部 `uriHash` 精确区分——生成缓存文件 `-603c1e59e3c336db-6119211114d8b50b.v1.bin` 内 `uriHash` = **`d8302bd0e1e73e8f`**，与该 SAF 文档 URI 的 FNV-1a-64 **完全一致**，证明离线解码读的是 SAF 文档而非同名 MediaStore 副本。
  - 解码结果：**BPM 119.9998（≈120.0）、置信度 0.8406、119 拍、拍间隔中位数 500ms、前 10 拍为 500/1000/…/5000ms**，bass 帧数 6000（100fps × 60s）。
  - **审查后哈希变更提示**：`52d66ca` 把 `fileNameFor` 改为 4×32 位 FNV-1a 拼接、`uriHash` 改为 32 位双种子拼接后，同一 SAF 曲目（`trackKey`/`uri` 不变）的新缓存文件名为 **`383bdaa5bcbbaee11357e337eb762875.v1.bin`**、新 `uriHash` 十六进制为 **`b0d16b8f52fde5f9`**（按 `52d66ca` 源码相同整数运算推导；读写共用同一函数，不影响命中）。旧命名缓存文件不会再被命中，随 LRU 300 自然淘汰。`stage2_all_caches_parsed.json` 与 `stage2_saf_verified_summary.json` 保留的是真机当时的旧格式哈希，未篡改。

### 5.2 Demo profile（`lib/main_ring_demo.dart`，`.ringdemo` 当前安装版本）

- **三态与三档 BPM 切换**（`demo_three_state_result.json` 中 `all_selected_verified=true`，每次点按前后断言前台包名为 `.ringdemo`）：
  - 「律动：关闭」`selected={true,false,false}`、「变速呼吸」`{false,true,false}`（环带差 17.352）、「鼓点波纹」`{false,false,true}`（环带差 16.625）互斥切换全部验证通过。
  - 「律动：关闭」首轮点按被 MIUI 触摸派发偶发丢弃（`selected` 未变），重试第 2 次通过（补测原始输出见 `demo_off_retest_and_wake_log.txt`）。「关闭」态下环带像素差非 0 属预期：D7 基础玻璃环在 `rhythm: null` 时本就按 `animationSpeed` 原速流动。
  - 90 / 120 / 160 BPM 胶囊 `selected` 均互斥选中通过（环带差 18.657 / 16.013 / 14.085；对应截图 `demo_bpm_90_selected.png`、`demo_bpm_120_selected.png`、`demo_bpm_160_selected.png`）。

### 5.3 双模式 120 秒温控（Demo profile，全部达标）

协议：纯净视图（双击隐藏面板、关闭统计 Timer）、30 FPS 上限、120 BPM 模拟鼓机、固定亮度 21（手动模式 0）、每轮前先熄屏冷却 180s，跑时临时设 `screen_off_timeout=600000` 防息屏（测后已恢复 `60000`），每 10s 记录电池/GPU/CPU 温度。**测试全程 USB 连接供电（`usb_or_ac_powered_all=true`），电量 97% 未变**——因此电池温升口径受 USB 供电影响，GPU 稳态温度是更能反映 shader 负载的指标（沿用 D7 报告口径）。

| 模式 | 模式选中 / 起止像素差 | 冷却 180s 基线电池 | 末值电池 / 最大升幅 Δ vs 基线 | 稳态(t≥40s) GPU 均值 / 稳态峰值 | 全程 GPU 最高 | 末值 CPU 最高 | 判定（≤0.8°C / ≤48°C） |
|---|---|---|---|---|---|---|---|
| `smoothTempo`（变速呼吸） | `mode_selected=true`；28.625 / 30.258 | 35.9°C | 36.0°C / **+0.1°C** | 41.39°C / **41.7°C** | 42.7°C | 48.5°C | **PASS** |
| `beatWave`（鼓点波纹） | `mode_selected=true`；30.068 / 27.381 | 35.7°C | 35.9°C / **+0.2°C** | 40.97°C / **41.0°C** | 42.4°C | 49.6°C | **PASS** |

证据：`thermal_summary.json`、`thermal_smoothTempo_120s.csv`、`thermal_beatWave_120s.csv`、`thermal_two_modes_run.txt`、`thermal_smoothTempo_clean_end_a.png`、`thermal_beatWave_clean_end_a.png`。

## 6. ANR、自动化干扰与根因分析

- **两次 `.ringdemo` ANR（`reason=6`）**：17:16:14（pid 12412）与 17:22:52（pid 21753），logcat 记录 `Input dispatching timed out ... Waited 5000ms for MotionEvent(action=UP)`，主线程栈停在 `FlutterJNI.nativeDispatchPointerDataPacket`。ANR 前几秒 logcat 均出现 `UiAutomation` / `AccessibilityManagerService` 注册与 `AccessibilityNodeInfoDumper` 抓树。
- **根因判断**：PC 基准对 5 分钟曲目（30000 帧）执行 `RhythmAnalyzer.analyze` 实测仅 **36–150ms**，不存在 5s 级纯计算阻塞；ANR 发生在**uiautomator 抓语义树（辅助功能遍历）与 30 FPS shader 页面并发触摸派发**叠加时，UI 线程在 Flutter 指针数据包派发窗口被卡住。抓树间隔拉长、降低并发后未再复现 ANR。作为防御性优化，`a3134af` 把 `RhythmAnalyzer.analyze` 放入 `Isolate.run` 后台 isolate（`cfb4b49` 将取消测试的固定 10ms 等待改为最长 2s 条件轮询并断言迟到 A 不覆盖 B；`52d66ca` 用条件导入保持 IO 平台走后台 isolate）。
- **MIUI 触摸与外部物理操作**：MIUI 上部分 0ms `input tap` 或 90ms `swipe` 点按偶发被丢弃，验证脚本因此加入前台包名守卫（`mCurrentFocus` 必须为预期包）与 `selected` 重试。18:09–18:12 旧 `.ringdemo` 进程（pid 27501）触摸不响应，通过对 `.ringdemo` 单独 `force-stop` + 冷启动解决（未触碰正式包）。18:25–18:26 观察到非 ADB 的桌面物理点击（人手点图标）切到 example 与正式包，期间本会话未安装/更新正式包。

## 7. 归档与回退（未做任何不可逆删除）

1. **minusic 旧组件与 shader（按 SPEC §11.2 归档移动）**：
   - 归档根：`E:\deepseek-harness\_archive\2026-12-31-holographic-ring-moved-to-pkg\`
   - `app\lib\features\player\ui\holographic_charging_ring.dart`：24,896 B，SHA-256 `6D3C27E85C824C8B789BD3E96336754EBBF3DE990DA523582866AD78EB8CA252`（与 SPEC §0 基线完全一致）。
   - `app\shaders\holographic_charging_ring.frag`：17,104 B，SHA-256 `E2FE844559C52696F1066B3C044FB9AD7155BB8E260AB1586D52DA3C80BC76D4`（与 SPEC §0 基线完全一致）。
   - **回退方式**：把上述两个文件按相对路径拷回 `local-music-player-hyperos-ring\app\...` 并还原接入 diff（或直接 revert 本次本地 commit；注意回退后 minusic 播放页回到无律动 D7 组件）。
2. **PC 调试残留与原始证据目录**：`.tools` 下全部 `hr*` 文件/目录（含 `hr_work` 脚本与 sqlite 只读副本、`hr-stage1-evidence`、`hr-stage2-evidence`、`hr-stage2-logs`、`hr-demo-evidence`、各轮门禁日志目录）及 `.tools\ringdemo_readonly.sqlite`、`%TEMP%\hr_*` 临时脚本/测试目录，全部 **Move 移动归档**到 `E:\deepseek-harness\_archive\2026-12-31-holographic-ring-pkg-dev\`（`dot_tools_raw`、`dot_tools_loose_files`、`temp_cleanup`、`probe_scripts`、`evidence_intermediate` 子目录），**0 项永久删除**。完整 `from → to` 绝对路径对照见该目录 `archive_manifest.json`，回退方式为按表把 `to` 移回 `from`。
3. **D7 release 备份（构建前留存）**：`E:\deepseek-harness\_archive\2026-12-31-holographic-ring-d7-release-backup\app-release-d7.apk`（68,106,282 B，SHA-256 `7FFD9B609B377CF7291D30F0D95C2A1AC2109DE306417063D0C23ADCE6B46BE8`），用于权限与证书对比。

## 8. 设备清理与正式包状态时间线（重要）

- **19:31:29 本会话清理完成时**（`device_cleanup_summary.json`）：
  - 屏幕设置已还原：`screen_brightness=21`、`screen_brightness_mode=0`、`screen_off_timeout=60000`。
  - `/sdcard/hr_*` 12 个临时截图已全部删除；`/sdcard/Download/hr_saf_beat120.mp3` 与 `/sdcard/Download/hr_saf_only/`（含 `.nomedia`、`hrsafdoc120.mp3`）已全部删除；MediaStore `audio/media`（452 行）与 `file`（946 行）全表只读复查含测试文件名的残留行均为 **0**（注：早前按 `_display_name` 条件的 `content delete` 因 shell 引号报 `Invalid token` 未执行成功，但源文件删除后 MediaStore 对应行已不存在，故实际删除 ID 列表为空数组，按事实记录）。
  - `.ringdemo` 内我们生成的 `cache/qa_readonly.sqlite` 已删除（保留原有 `artwork`、`libCachedImageData`），`files/holographic_ring_cache/` 下 9 个测试 `.v1.bin` 已全部清空。
  - 正式包 `com.lemonsleet.minusic` 实测 `('9', '2026-12-30 16:54:27')`；设备锁 `.device-zeus.lock` 已核对 token 后释放（`lock_file_exists_after: false`），此后本会话未再拿锁。
- **21:08 只读复核发现的异常（外部操作）**：见 §0 第 1 条与 `formal_package_external_reinstall_observation.json`。正式包当前为外部安装的 debug 包（`lastUpdateTime=2026-12-31 20:59:20`、`versionCode=9`、应用数据已被该次外部安装清除），屏幕设置仍保持 `21 / 0 / 60000`，设备锁文件仍不存在。本会话不做任何回写或重装，由维护者决定如何处理正式包及外部会话。

## 9. 未测项与已知限制（如实标注）

| 项目 | 状态 | 说明 |
|---|---|---|
| 审查修复提交 `52d66ca` 的真机端到端回归（新 `getAudioFileStat` 通道、新缓存格式与 stat 指纹、`roundToInt`） | **未测（未装机）** | 已跑 PC 41 项 Dart 单测、8 项 Kotlin JVM 单测、Web `flutter build web`、minusic 720 测试与 release/profile 编译签名核验；未装到手机重测 |
| 30 分钟带节拍律动长时 soak（集成包） | **未测** | 阶段二仅跑了双模式各 120s 温控；30 分钟 soak 仅 D7 无律动基线跑过（见 D7 报告） |
| TalkBack 读屏人工遍历 | **未测** | 仅做了 `uiautomator` 语义节点与 `selected` 断言 |
| 物理蓝牙 / 有线耳机插拔与音频路由切换 | **未测** | — |
| 非 Android 平台真机（iOS / macOS / Windows / Linux 桌面） | **未测** | 仅 Web 验证了 `flutter build web` 编译通过（含 Wasm dry run）；Chrome 无头 `flutter test --platform chrome` 在本机因 iframe 执行停滞超时（exit 1，未通过） |
| Web 端离线缓存/律动在真实浏览器内运行行为 | **未测（运行时未验证）** | 仅静态编译通过 + stub 代码审查；Web 无原生离线解码，平台矩阵已标离线分析 ❌ |
| `.kgg` 等私有加密格式真机实测 | **未测** | 预期 `MediaExtractor` 打不开走 `catch` 静默回退普通玻璃环 |
| 真歌「主观鼓点与音乐听感对齐」人耳验收 | **未测（无音频回放对拍能力）** | 仅有日志拍率（112.5 vs 115.6 BPM，弱置信度）与像素差数据；当前模型不能听音 |
| `dart pub publish --dry-run` | **未执行（按 SPEC §12 留给维护者）** | 连同 `dart pub publish`、建 GitHub 仓、push 一起留待维护者 |

已知算法/产品边界（SPEC §13 与实测一致）：轻量信号处理非 AI 源分离，古典/清唱/低置信曲目（`conf < 0.35`）自动回退慢波；首次预分析 25× 限速约 `时长/25` 秒（3 分钟歌约 7.2s，实测含 MP3/FLAC 解码与边界开销约 14.7s），期间玻璃环平滑流动，就绪后平滑切入；非 Android 平台离线解码不可用但时间线/模拟鼓机与玻璃环可用；非 autoDispose `rhythmControllerProvider` 保证退出播放页后当前曲分析低优先级跑完写缓存，切歌立即取消旧请求。

## 10. 待维护者审批/决定事项（SPEC §12 与接续事项）

1. **GitHub 建仓与远端推送**：在 `lemonsleet` 账号下创建公开仓库 `holographic_ring` 并 push 包分支；决定是否 push minusic `feat/player-holographic-ring-pkg` 以及是否合并到 `feat/player-hyperos-charging-ring` / `main`（本报告均不建议在未 review 前直接合 `main`）。
2. **minusic 依赖形态**：远端仓/tag 或 pub.dev 就绪后，将 `app/pubspec.yaml` 的 `path: ../../holographic_ring` 换成 `holographic_ring: ^0.1.0` 或 git tag 依赖，并重跑门禁。
3. **pub.dev 首发**：由维护者本人先跑 `dart pub publish --dry-run`，再用本人 Google 账号完成 OAuth 后执行 `dart pub publish` 首发 `0.1.0`（pub.dev 版本不可覆盖）；建仓后把 README 的 `doc/demo.gif` 相对路径按需换成 GitHub raw URL。
4. **正式包处置与覆盖安装授权**：先核查 20:31 / 20:59 外部 ADB 会话是谁操作、正式包原数据是否有备份（本次外部 debug 安装已清数据），再决定是否用含律动的签名 release APK 覆盖安装 `com.lemonsleet.minusic`（若只需恢复功能可用 D7 或本次 release 构建，需维护者明确批准）。
5. **审查修复 `52d66ca` 真机回归**：若维护者希望正式装机，建议先用 `.ringdemo` 安装 `52d66ca` 对应 profile 包补测一轮「真歌冷/暖缓存命中、SAF 曲目分析、点环与 seek」（因为 `getAudioFileStat` 是新增 Pigeon 通道且缓存格式已变），再装正式包。

## 11. 2027-01-01 补记：审查后真机回归、依赖切 git tag `v0.1.0` 与远端推送（维护者当次授权）

### 11.1 维护者当次授权范围（2026-12-31 晚问答确认）
- **正式包 `com.lemonsleet.minusic`**：确认为维护者另一会话（`C:\Users\cried\.codex\worktrees\c2aa\transition-trio` 工作树对应的外部 Codex 会话）安装，维护者指示**先不动正式包**；本会话全程未安装、未卸载、未 `force-stop` 正式包。
- **授权 `.ringdemo` 真机回归**：在隔离包 `com.lemonsleet.minusic.ringdemo` 上安装 `52d66ca` 对应 profile 包并补测。
- **授权 GitHub 建仓与 push**：在 `lemonsleet` 下建公开仓 `holographic_ring`，push 包代码与 tag `v0.1.0`；minusic 切 git tag 依赖并重跑门禁后 push `feat/player-holographic-ring-pkg`（**不合并 `main`、不打 minusic tag、不执行 `dart pub publish`**，`dart pub publish --dry-run` 与 Google OAuth 发布仍按 SPEC §12 留给维护者本人）。

### 11.2 开源包建仓与推送结果（已由 `gh api` 与 `git ls-remote` 双重核验）
- 公开仓地址：<https://github.com/lemonsleet/holographic_ring>（`private=false`）。
- 远端分支 `refs/heads/feat/initial-plugin` = **`52d66ca3cf6dd56af7361f3ece66621d7dd47bee`**（本地 HEAD 精确未变，无新增提交；本地 `master` 保持 `0defd09` 未动）。
- 远端附注 tag `v0.1.0`（tag 对象 `b641ae118a5bb9c98fd0a819da57a604c16e48f9`）解引用 `refs/tags/v0.1.0^{}` = **`52d66ca3cf6dd56af7361f3ece66621d7dd47bee`**。
- GitHub 默认分支自动为首个推送分支 `feat/initial-plugin`。
- 包 README 中的相对图片路径 `![...](doc/demo.gif)` 在 tag URL 下实测 `https://raw.githubusercontent.com/lemonsleet/holographic_ring/v0.1.0/doc/demo.gif` 返回 **HTTP 200 / `image/gif`**（`GIF89a` 魔数正确），GitHub 仓库页可直接渲染，故**未为改图片 URL 而新增包提交**，保持 tag `v0.1.0` 与门禁验证提交精确一致。
- 本机 `git push` 网络坑记录（供后续会话参考）：系统 `E:/Git/etc/gitconfig` 用 `http.sslBackend=schannel` 且用户 `.gitconfig` 配了 `http.proxy=http://127.0.0.1:7897`，直接 `git push` 报 `schannel: SEC_E_NO_CREDENTIALS`；而 `!gh auth git-credential` 因拉起 `sh.exe` 报 signal pipe `Win32 error 5`。可用命令级参数（不改全局配置）推送成功：
  `git -c http.sslBackend=openssl -c credential.helper= -c "http.extraHeader=Authorization: Basic <base64(x-access-token:$TOKEN)>" push origin ...`（只读拉取公开仓则用 `git -c http.sslBackend=openssl ls-remote` 即可）。

### 11.3 `52d66ca` 审查后隔离包 `.ringdemo` 真机回归结果（全部实测）
- **被测构建**：`ringdemo-player-profile-postfix.apk`（109,092,279 B，SHA-256 `05996A8E29A1AF377089B741B566EC2C30B6FCAD5366FD5DB04847C2DEBCC557`，与 `postfix_build_artifacts.json` 一致），经 `aapt dump badging` 核验 `package name='com.lemonsleet.minusic.ringdemo'` 后于 2026-12-31 22:06:44 `adb install -r -t` 安装成功（`Success`）。
- **设备与时段**：Xiaomi `2201122C`（`zeus`），Android 15（API 35），Impeller Vulkan；主体测试 2026-12-31 22:06–23:04，最后一项 seek 与设备清理在会话跨午夜恢复后于 2027-01-01 08:40–08:46 完成（期间设备锁 token 一直归本会话，正式包无本会话写入）。
- **证据目录**：`docs/qa/evidence/2027-01-01-hr-pkg-postfix-regression/README.md`（9 份精选证据文件 + README，含字节数与 SHA-256）。

| 验证项 | 实测结果 | 证据文件 |
|---|---|---|
| 新缓存文件名与 SAF `uriHash` | SAF 缓存文件名 **`383bdaa5bcbbaee11357e337eb762875.v1.bin`**、`uriHash` = **`b0d16b8f52fde5f9`**，与算法推导逐字一致（32 hex 无 `-`）；BPM **119.9998**、conf **0.8359**、119 拍、间隔中位数 **500ms**、前 10 拍 500..5000ms | `02_saf_and_ms_postfix_cache_inspection.json` |
| 冷缓存真解码（miss） | `whispers-from-the-void` 无旧缓存时切歌 **7.08s** 落盘 `4349f49ba77a6a670ed6e6d13e0c65eb.v1.bin`，`uriHash=cc8151de447b54d8`、`sizeBytes=3661367`、`mtimeMs=1797939242000` | `03_cold_cache_whispers_result.json` |
| 暖缓存命中（`getAudioFileStat` 读指纹通过） | 曲目 B→A（`01.夜曲`）切换后 **0.44s** 内 A 缓存被 `touch`（mtime `1798728934`→`1798729044`），**inode 恒为 `105826`、SHA-256 不变**（未走 `.tmp` 重写 rename），证明 `getAudioFileStat` 返回的真实 size/mtime 与缓存头比对通过；另一 MediaStore 曲目头 `mtimeMs=1797939700000` 非零精确值亦证实新通道非恒 0 | `04_warm_cache_hit_ms_result.json`、`02_saf_and_ms_postfix_cache_inspection.json` |
| SAF 暖命中与 size 指纹失效重分析 | SAF 曲目暖命中 inode `108209` 不变；把测试 mp3 从 `1,441,375 B` 改为 `1,443,423 B` 后 SAF 缓存按 `sizeBytes` 失配 **miss 并重解码**，inode 变为 `125082`、头 `sizeBytes` 更新为 `1443423`；测后原字节恢复，MediaStore `_size`/`date_modified` 恢复 `1441375`/`1798707174`（注：SAF Downloads 文档 `DATE_MODIFIED` 查询为 0，`mtimeMs=0` 属 `statUri` 单列容错设计） | `05_saf_warm_stat_and_ring_result.json` |
| 点环双向切换与律动像素差 | 点环中心 `(540,679)` 实测 `PLAYING(3)→PAUSED(2)→PLAYING(3)`（`bothWaysOk=true`）；SAF 播放态 350ms 环带像素差 **8.003** | `05_saf_warm_stat_and_ring_result.json`、`08_saf_playing_player_a.png`、`09_saf_playing_player_b.png` |
| Seek 无连波与位置单调 | 暂停态取滑块 `y=1995`，恢复播放后 swipe `(250,1995)→(636,1995)`，0.5/1.5/2.5/3.5s 采样全 `PLAYING`，位置 `137614→138814→139814→140732ms` 严格单调，2.0s 窗口推进 1918ms（`SEEK_NO_BURST_OK=True`） | `06_seek_no_burst_verified.json` |
| 设备清理与锁释放 | 屏幕 `21/0/60000`、测试 mp3 删除、`/sdcard` 与 `Download` 零 `hr_*`、MediaStore `_id=1000002146` 与测试名残留 0 行、`.ringdemo` 4 个测试 `.v1.bin` 清空、自有 token 核对后释放锁（`lockFileExistsAfter=false`） | `07_device_cleanup_and_lock_release.json` |

- **本批新查明的两条工程事实（如实记录）**：
  1. `rhythmControllerProvider` 是懒加载普通 `Provider`，只有 `player_page.dart` 的 `ref.watch(rhythmControllerProvider)` 首次执行时才实例化并注册 `ref.listen`。**若冷启动后一直未进过播放页（仅在库页/搜索页点歌），离线分析不会启动；首次打开播放页后才开始按当前曲目加载**。这是宿主既定接入口径，非包回归。
  2. 测试中途外部会话未遵守锁互斥：本会话持有 `.device-zeus.lock`（22:06:30 获取）期间，外部 Codex 会话 `c2aa/transition-trio` 于 **22:14:11** 再次对正式包 `adb install -r` 安装了 debug 包（`lastUpdateTime` 由 `20:59:20` 变为 `22:14:11`，`firstInstallTime` 仍 `20:31:47`、未再次清数据）。本会话即时护栏已捕获并停手排查，未触碰正式包，清理结束时正式包保持 `versionCode=9`、`firstInstallTime=20:31:47`、`lastUpdateTime=22:14:11` 的该外部状态。维护者需知悉：多会话并存时 `.device-zeus.lock` 只在遵守该协议的会话间互斥，外部会话仍可直接 `adb install` 正式包。

### 11.4 `app/pubspec.yaml` 切 git tag `v0.1.0` 与全量 PC 门禁（切依赖后新鲜实跑）
- 依赖形态由 `path: ../../holographic_ring` 切为：
  ```yaml
  holographic_ring:
    git:
      url: https://github.com/lemonsleet/holographic_ring.git
      ref: v0.1.0
  ```
- `app/pubspec.lock` 同步为 `source: git`、`ref: "v0.1.0"`、`resolved-ref: "52d66ca3cf6dd56af7361f3ece66621d7dd47bee"`；`pub get` 输出 `Changed 1 dependency!`（无其他依赖漂移）。

| 门禁项 | 命令（在 `app/` 或仓库根执行） | 退出码 | 耗时(s) | 实测摘要 |
|---|---|---:|---:|---|
| `flutter pub get` | `flutter pub get` | 0 | 2.6 | git tag `v0.1.0` 拉取成功 |
| `dart format` 写入与纯检查 | `dart format lib test` / `dart format --output=none --set-exit-if-changed lib test` | 0 / 0 | 7.5 / 5.3 | format check exit 0，format 后 git 仅 `pubspec.yaml`/`pubspec.lock` 变更 |
| `flutter analyze` | `flutter analyze --no-pub` | 0 | 45.3 | `No issues found!` |
| 全量 Flutter 测试 | `flutter test --concurrency=4 --reporter compact` | 0 | 103.3 | 01:33 +720: All tests passed! |
| Kotlin JVM 单测 | `gradlew.bat :app:testDebugUnitTest`（JUnit XML 合计） | 0 | 98.4 | XML `tests=26, failures=0, errors=0, skipped=0` |
| 设计校验 | `python scripts/validate_design.py` | 0 | 0.2 | `DESIGN VALIDATION PASSED` |
| Release 构建 | `flutter build apk --release --android-project-arg=minusic.keyProperties=...` | 0 | 197.7 | 仅离线核验，**未装机** |

- **切 git tag 依赖后 release 权限与证书核验（Python 直读计算，未安装到正式包）**：
  - APK 大小 **68,296,499 B**；包名 `com.lemonsleet.minusic`、`versionCode=9`。
  - 权限较 D7 基线 `app-release-d7.apk`（68,106,282 B）：`added=0`、`removed=0`，`RECORD_AUDIO` 存在性 = **false**。
  - `apksigner` 证书 SHA-256 与 D7 完全一致：`match=true`（SHA-256 与 D7 证书摘要一致，完整值见 MANIFEST）。
  - **可复现性铁证**：切 git tag 依赖后构建出的 release APK SHA-256 为 **`1AF8576E511F2503193CD8DC2AB4A4B916EB2BE8AE9500287DED2ADE386C1816`**（68,296,499 B），与此前基于本地 `path` 指向同一提交 `52d66ca` 构建的审查后 release APK 逐字节 SHA-256 完全相同，证明远端 tag `v0.1.0` 源码与本地验证源码一致。

### 11.5 更新后仍未做/边界不变项
- `dart pub publish --dry-run` 与 `dart pub publish`（需维护者本人 Google OAuth）仍未执行，按 SPEC §12 留给维护者首发 `0.1.0`；若未来切 pub.dev `holographic_ring: ^0.1.0`，需在发布后再改一次 `pubspec.yaml` 并重跑门禁。
- minusic **未合并 `main`**（`main`/`origin/main` 本地引用仍为 `9006171`，本分支基点 `21f04eb`、merge-base `83679d8`），也未合并回原 `feat/player-hyperos-charging-ring`（该分支仍 `21f04eb`）。`main` 已合入的首页 V5 还原与页面转场修复不在本分支内，后续合入 `main` 时需解冲突并重跑全量门禁与真机回归。
- 正式包仍为外部 debug 覆盖包（数据早在 20:31 被外部清除，未恢复）；30 分钟带律动 soak、TalkBack 人工遍历、物理耳机插拔、非 Android 真机、Web 运行时行为、Chrome 无头 `flutter test`（本机 iframe 停滞环境限制）、人耳鼓点主观对齐仍未测。

## 12. 2027-01-01 上午补记：正式包恢复签名 release 与 pub publish dry-run 合规修复

经维护者本轮指示「不会有人动正式包了，你就按你推荐开始吧，minusic暂时接入这个包」执行：

### 12.1 minusic 依赖形态保持现状
- `app/pubspec.yaml` 保持 `holographic_ring` 的 `git: url + ref: v0.1.0`（`pubspec.lock` `resolved-ref=52d66ca3cf6dd56af7361f3ece66621d7dd47bee`），minusic 暂按此 git tag 包接入，不合并 `main`、不改 `^0.1.0` 依赖。

### 12.2 正式包 `com.lemonsleet.minusic` 恢复为官方签名 release（含数据保留闭环）
- **恢复前数据抢救（全部成功）**：
  1. 卸载前用 `run-as`（当时正式包为外部 DEBUGGABLE 包）只读拉取当前 `minusic.sqlite`（700,416 B，09:18 扫描后版本）与 `shared_prefs` 等到 PC 归档 `E:\deepseek-harness\_archive\2027-01-01-formal-pre-uninstall-backup\`（含 `backup_manifest.json` 与字节 SHA-256）。
  2. 在卸载前通过 App 自身「设置 → 本地备份与恢复 → 导出备份」导出 JSON 备份 `minusic-20270101-094234.json`（4,276 B，SHA-256 `3BBC7E249D5DC05832038861A47F8B97C753EB23026EF03BD0721E4C683F75CE`），经解析确认包含 `favorites`/`playlists`/`playlistItems`/`playHistory`/`settings`/`trackMetadata` 等 10 个顶层键；在手机保留两处（`/storage/emulated/0/Music/m0-noidx/` 原件与 `/storage/emulated/0/Download/` 副本）并拉取副本到上述 PC 归档目录。
  - 历史提醒：20:31 被外部 debug 安装清除的最初曲库数据不在本次备份内（那部分当时已被外部清除）；本次保住的是 20:31 之后重新扫描与使用的 1 个歌单（23 条目）等库内数据。
- **卸载 debug 与安装 release**：先校验 APK 文件字节数 `68,296,499 B`、SHA-256 `1AF8576E511F2503193CD8DC2AB4A4B916EB2BE8AE9500287DED2ADE386C1816`、`aapt` 包名 `com.lemonsleet.minusic` 及 `apksigner` 证书与 D7 一致（`8B819E974BA561D55423BBA13AB5D3E599371303427D101C62EC2F90186939CE`）。`adb uninstall` 返回 `Success`，`adb install` 返回 `Success`（MIUI 本次未弹额外拦截窗）。安装后 `dumpsys package`：`versionCode=9`、`versionName=0.2.0`、`firstInstallTime=lastUpdateTime=2027-01-01 09:43:48`、`flags=[ HAS_CODE ALLOW_CLEAR_USER_DATA ALLOW_BACKUP ]`（**`DEBUGGABLE` 已消失**，官方 release 签名）。
- **权限授予与数据恢复**：
  - 通过 `pm grant` 授予 App 声明内的 `READ_MEDIA_AUDIO` 与 `POST_NOTIFICATIONS`（均 `granted=true`）。
  - 首次启动新 release 后自动完成 MediaStore 全库扫描（库页立即显示曲目列表，后续「我的」页显示歌手 58 位、专辑 74 张）。
  - 进入「恢复备份 → 选择备份文件」，在 SAF 选择器中选取 `item_root` 卡片中心（避开缩略图预览按钮以防触发 `ACTION_VIEW` ResolverActivity）导入 `minusic-20270101-094234.json`；恢复预览显示 `歌单: 备份 1 / 当前 0`、`歌单条目: 备份 23 / 当前 0`、未解析曲目 **0**、`canReplace=true`。
  - 点击「先备份当前数据并继续」，安全备份 SAF 对话框自动点「保存」成功（生成 `minusic-20270101-094825.safety.json`），事务提交成功并跳转回设置页（代码仅提交成功走 `router.go`），无报错横幅。
  - 「我的」页实测标签含 **`歌单\n1 个 · 23 首\n哦哦，23 首`**，底部小唱片为 `当前播放，01.夜曲，已暂停`（**未自动出声播放**）；恢复后 `READ_MEDIA_AUDIO` 与 `POST_NOTIFICATIONS` 仍 `granted=true`；本轮 logcat `--pid` 过滤 **0 FATAL / 0 ANR**。
- **设备收尾**：屏幕恢复 `21/0/60000`，`.device-zeus.lock` 核对自有 token 后已释放（不存在）；截屏证据含真实歌名，按隐私规范**只存 PC 归档目录 `E:\deepseek-harness\_archive\2027-01-01-formal-pre-uninstall-backup\`**（`formal_restore_preview_ok.png`、`formal_post_restore_settings.png` 等），不入公开 Git 仓库。
- **新 release 对应的代码/包口径**：本 release APK 即含 `holographic_ring` 律动接入的构建（包源码为 tag `v0.1.0` 的 `52d66ca`，与 git tag 依赖构建产物哈希可复现一致；`52d66ca` 在 `.ringdemo` 上的冷/暖缓存、`getAudioFileStat` 与 SAF 端到端实测见 §11.3）。本次正式包恢复后按指示未在正式包做发声播放测试。

### 12.3 包仓 pub.dev 发布合规修复（`pub publish --dry-run` 由 exit 65 转为 exit 0）
- 包仓首次执行 `dart pub publish --dry-run` 报 **exit 65**（0 错误转为明确错误）：`lib/src/platform/messages.g.dart` 直接 `import 'package:meta/meta.dart'`，但 `pubspec.yaml` 的 `dependencies` 未声明 `meta`（此前仅靠 Flutter SDK 传递依赖可用）。pub.dev 包名 `holographic_ring` 当前 API 状态仍为 **404（未被占用/未发布）**。
- 按 TDD 处理：
  1. 先在 `test/plugin_manifest_test.dart` 新增「`lib/` 所有 `package:` 导入必须在 `dependencies` 声明」守卫测试，跑出红灯（`lib/ imports package:meta but pubspec dependencies lacks meta`）。
  2. 在 `pubspec.yaml` `dependencies` 加入 `meta: ^1.19.0`（与原锁文件解析版本 `1.19.0` 一致，`pub get` 输出 `from transitive dependency to direct dependency`，`Changed 1 dependency!`）。
  3. 全量测试时还发现一个既有测试顺序 flake（非业务缺陷）：`requestIds are unique across concurrent controller instances` 在 `getAudioFileStat` 与异步缓存读之间因 IO 完成顺序交错，误判 `requestedIds[0]` 一定属于 `c1`。按根因改为在 `FakePlatformApi` 记录 `uri -> requestId` 映射，按 `content://a`（`c1`）与 `content://b`（`c2`）精确断言取消归属并改条件轮询等待（仅测试改动，生产逻辑一行未动）。
- **修复后验证（全部新鲜实跑）**：`dart format --set-exit-if-changed` 0 changed、`flutter analyze` **No issues found!**、全量 `flutter test` **42/42 通过**、干净提交后 `dart pub publish --dry-run` **exit 0（Package has 0 warnings，压缩包约 2 MB）**。
- **推送与 tag 边界**：已作为快进提交 **`b2c97358abb2f3d9b9f77cd41fa48938a8824c58`** 推送至 `origin/feat/initial-plugin`（远端已用 `git ls-remote` 核验）。**已发布的 tag `v0.1.0` 保持精确指向 `52d66ca3` 未移动**（未做任何改写 tag/历史操作），因此 minusic 当前 `ref: v0.1.0` 不受影响（该修复只是 pubspec 直接依赖声明与测试稳定性，不改变运行时行为）。
- **留给维护者本人 OAuth 首发的二选一提醒**：包 `pubspec.yaml` 当前 `version` 仍为 `0.1.0`。若直接在当前 HEAD（`b2c9735`）跑 `dart pub publish` 发 `0.1.0`，pub.dev 上的 `0.1.0` 会比 git tag `v0.1.0`（`52d66ca`）多出 `meta` 声明与测试修正；若希望 pub.dev `0.1.0` 源码与 git tag 严格一致，可在发布前再打一个指向 `b2c9735` 的 tag（如升级 `0.1.1` 发 `v0.1.1`），需要维护者当次批准打新 tag。
