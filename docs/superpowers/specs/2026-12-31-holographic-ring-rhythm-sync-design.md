---
id: SPEC-2026-12-31-RING-RHYTHM-SYNC
title: HolographicChargingRing 音乐节奏自适应律动（BPM 变速呼吸 / 鼓点波纹）设计与技术方案
status: superseded
owner: 项目维护者
version: 1.1.0
updated: 2026-12-31
supersedes: null
tags: [design, player, rhythm, bpm, beat-detection, shader, low-power, review]
---

# HolographicChargingRing 音乐节奏自适应律动：设计与技术方案（评审稿 v1.1）

> **已废止说明（2026-12-31）**：维护者决定改为将「纯玻璃环 + 节奏律动」一起打包成 MIT 开源 Flutter 插件 `holographic_ring`，并由维护者指定的另一独立会话实施。本文（私有内嵌方案）**已被取代，请勿按本文写代码**。唯一有效施工依据为：
> `docs/superpowers/specs/2026-12-31-holographic-ring-open-source-package-design.md`

> **状态声明**：本文状态为 **`review`**，仅供维护者审阅，**尚未批准实施**。本文只新增独立方案文件，不修改已 `approved` 的 `docs/superpowers/specs/2026-12-31-hyperos-charging-ring-flutter-design.md`，不修改 `pubspec.yaml`，不编写或安装任何功能代码/依赖。
>
> **v1.1 修订说明**：初稿经独立 builder-check 子代理只读审阅并逐项对照源码核实后，修正了 8 组会影响实现或测试的硬细节（uniform 写入位置在 `paint()`、`evalField` 的 `vec2 grad` 解析梯度挂点与 `r` 归一化坐标、`waveEpoch` 重置信号、`readFrame()` 单快照读取、BPM lag 范围 `33..92` 与置信度单调方向/网格相位 `t0`/去抖公式、`initState` 同步与 `app_shell_test` 通道安全、PCM 16/24/32/float 位宽分支、量化前压缩与延迟符号口径、`PlayerPage` 关闭后控制器跨路由存活策略）。全部修正已直接写入下文对应章节。
>
> **工作区与分支**：worktree `E:\deepseek-harness\work-workspace\local-music-player-hyperos-ring`，分支 `feat/player-hyperos-charging-ring`（基点 `83679d8`）。现有未提交改动是已通过 D7 温控与去文字验收的玻璃环代码；本次实施获批后直接在原 worktree 增量开发，延续 **D6：未获主人另行指示前不执行 `git commit` / `git push`**。
>
> **已调用的 skills（如实告知维护者）**：
> - `brainstorming`（遵循其 HARD-GATE：方案文档未获维护者批准前不写任何实现代码、不安装依赖；其中文档提交 `git commit` 的要求被维护者 D6 决定覆盖，不执行）。已按其流程派出独立 builder-check 子代理审阅并闭环全部反馈。
> - `writing-plans`（读取了其任务分解与精确接口/TDD 步骤规范；按其流程正式的 `docs/superpowers/plans/` 施工计划在方案 `approved` 后生成，本文 §9 先给出完整可执行的任务与测试清单以满足“一份自包含方案确认后即可实施”的要求）。

---

## 0. 主人硬约束与方案落点对照

| 维护者原话 / 决定 | 本方案落点 |
|---|---|
| 「省电、免麦克风权限是必须的」 | **永不引入 `RECORD_AUDIO`**，不用 `Visualizer`，不开 `AudioRecord`，不双路扬声器播放；用系统 `MediaExtractor + MediaCodec` 在最低优先级后台线程**限速平滑预分析**（约 25× 实时速率，不暴力抢 CPU/IO）+ 磁盘缓存，播放时只查内存曲线。保持 D7 的 **30 FPS `Timer.periodic` 全链路帧预算**与 `RepaintBoundary`，不新增 draw pass。真机门禁含 120 秒温控 A/B。 |
| 主形态：「波动推进频率随整体节奏/BPM 平滑变速 + 低频鼓点驱动光效强度呼吸」 | 枚举值 `HolographicRhythmMode.smoothTempo`（默认推荐）。推进相位用积分 `phase += dt × rate` 防跳变；鼓点包络经 attack/release 阻尼平滑，亮度上限受控、不闪白。 |
| 另一种体验：「每一声鼓点向外发射一圈波纹」，且「我也想体验一下另一种效果」 | 枚举值 `HolographicRhythmMode.beatWave`。每一声真实鼓点起音发射一圈向外扩散的玻璃波纹，固定 8 槽 uniform 环形缓冲，无额外 draw call。 |
| 「设置开关你不考虑……需要的时候直接调用就行」「能切换体验」 | **不做任何设置页开关**。封装为可直接 `new RhythmController()` 调用的独立服务（同时提供 `rhythmControllerProvider` 供播放页直接取用）+ `HolographicChargingRing` 三个可选参数（`rhythm` / `rhythmMode` / `rhythmAmount`）。正式播放页接入后默认开启主形态，外部改一个参数即可切换模式或关闭；Demo 面板放模式切换按钮 + 模拟鼓机按钮供现场对比。 |
| 「优先考虑网上是否有现成的开源项目的三方库，没有的情况下再考虑自己实现」 | 已完成 **10 个真实包档案下载拆包 + 源码阅读 + GitHub 原生库许可证核查**（§1）。结论：**不存在可直接满足条件的 MIT 逐拍 Flutter 三方库**；最接近的 `just_waveform`（MIT）存在 `content://` URI 不可读、不可取消解码、仅输出全频 min/max 等源码级硬伤（§1.2）。推荐**不新增任何 `pubspec` 第三方包依赖**，在自有 Kotlin 层参照 `just_waveform` MIT 解码循环写约 340 行 `RhythmBridge.kt`（保留署名与许可证声明），BPM/起音算法在纯 Dart 层自研约 450 行（§2）。 |

---

## 1. 网上现成开源库调研（实包拆检，非仅凭 README）

### 1.1 候选清单与逐项核验结论

所有 Flutter 包均通过 pub.dev 官方 API（`https://pub.dev/api/packages/<pkg>`）拉取真实 `.tar.gz` 档案解压，核查 `pubspec.yaml`、`LICENSE`、`android/src/main/AndroidManifest.xml`、`build.gradle` 和原生源码。仓库根 `LICENSE` 第 1 行确认为 **MIT License**，因此 GPL 系列库会污染分发许可，一票否决。

| 候选包 / 项目（可核验链接） | 版本 / 许可证 | 权限声明 | 源码核验到的真实机制 | 结论与原因 |
|---|---|---|---|---|
| [`just_waveform`](https://pub.dev/packages/just_waveform) · [GitHub](https://github.com/ryanheise/just_waveform)（Ryan Heise，即 `just_audio` 作者） | 0.0.7（2025-03-30）/ MIT | 插件 Manifest **0 权限** | `WaveformExtractor.java` 用系统 `MediaExtractor + MediaCodec` 后台线程解码 PCM，写 BBC `audiowaveform` 格式 min/max 峰值对。仅依赖 `path`、`path_provider`。SDK `^3.6.0` / Flutter `>=3.27.0`（兼容本项目 Flutter 3.50.4 / Dart 3.14.4）。 | **最接近，但不直接引入依赖**。3 个源码级硬伤见 §1.2（`content://` URI 打不开、不可取消、min/max 丢频段信息）。**推荐复用其 MIT 解码循环思路**，保留署名，自写支持 `content://` 与取消的项目原生桥。 |
| [`tempo_estimator`](https://pub.dev/packages/tempo_estimator) | 0.1.0（2023-12）/ BSD-3 | 纯 Dart 无插件 | 阅读 `lib/tempo_estimator.dart`：唯一输入方法是 `void tap()`（用户手指点屏幕时记录 `DateTime.now()`），统计相邻点击间隔均值算 BPM。 | **淘汰（名不副实）**：纯手动点击测速器，没有任何音频解码、包络或自相关算法。 |
| [`music_feature_analyzer`](https://pub.dev/packages/music_feature_analyzer) | 1.0.3（2026-02）/ MIT | 自身无特殊权限，但原生依赖重 | 依赖 `ffmpeg_kit_flutter_new: ^4.1.0` + `tflite_flutter: ^0.12.1`，打包 FFmpeg 原生二进制、TFLite 运行时与 `.tflite` 模型。官方 changelog 写明只抽取歌曲前/中/后三段各 6 秒（`D/6, D/2, 5D/6`）算全局 BPM/情绪标签。 | **淘汰**：① 只给全曲平均 BPM 等粗粒度标签，**无逐拍时间戳**，做不了“每声鼓点发射波纹”；② 原 FFmpegKit 已于 2025-01-06 官方退休（[维护方声明](https://raw.githubusercontent.com/ffmpegkit-maintained/ffmpeg/main/README.md)），违反本仓 `docs/release/LICENSES.md` §4「不打包 FFmpeg」边界；③ APK 体积与构建兼容风险大，TFLite 推理耗电。 |
| [`flutter_aubio`](https://pub.dev/packages/flutter_aubio) | 0.0.1-dev.1（2021）/ GPL-3.0 | — | `pubspec.yaml` 约束 `sdk: '>=2.13.0-107.0.dev <3.0.0'`，且内置 GPL-3.0 的 aubio C 源码。 | **淘汰**：Dart 3.14 下 `pub get` 直接解析失败，且 GPL 与仓库 MIT 冲突。 |
| [aubio C 库](https://github.com/aubio/aubio) / [BTrack C++ 库](https://github.com/adamstark/BTrack) | aubio 0.4.x / GPL-3.0；BTrack / GPL-3.0 | — | 原生离线节拍跟踪库（aubio 的 `aubio_tempo`、BTrack 的 beat tracker 算法本身很适合出逐拍时间戳）。 | **淘汰**：GPL-3.0 许可证与本仓库 MIT 许可证冲突。且 BTrack 无现成 Flutter 维护插件。 |
| [SoundTouch](https://www.surina.net/soundtouch/license.html) `BPMDetector` | LGPL-2.1 | — | 官方说明只输出平滑平均 BPM 数值，不输出逐拍起音时间戳。 | **淘汰**：无逐拍时间戳，LGPL 动态链接/替换义务增加发布合规成本。 |
| [`waveform_extractor`](https://pub.dev/packages/waveform_extractor) | 1.2.8 / MIT | 插件 Manifest 无权限 | `android/build.gradle` 依赖 JitPack 仓库的 `com.github.MSOB7YY:Amplituda:2.3.2`，`compileSdkVersion 31`，旧版 Kotlin 协程依赖。 | **淘汰**：需向项目 `settings.gradle.kts` 引入外部 `jitpack.io` 仓库（网络稳定性风险），编译链陈旧。 |
| [`audio_waveforms`](https://pub.dev/packages/audio_waveforms) | 3.0.1 / MIT | 插件 Manifest 无权限（example 有录音权限） | 内置完整录音机代码（`AudioRecord`）与旧版 ExoPlayer `com.google.android.exoplayer:exoplayer:2.17.1`（见 `build.gradle`）。 | **淘汰**：项目已用 Media3（`androidx.media3`）体系，混入旧版 ExoPlayer 2.17.1 增加 Gradle 解析冲突与包体积；只为拿波形却要背上完整录音/播放双栈。 |
| [`flutter_audio_toolkit`](https://pub.dev/packages/flutter_audio_toolkit) | 1.0.0 / BSD-3 | 插件 Manifest 声明 `WRITE_EXTERNAL_STORAGE`、`READ_MEDIA_AUDIO` 等 | 单文件 82KB Kotlin 大而全插件（下载、转码、剪辑、波形、播放全塞一起），波形功能走 `MediaExtractor/MediaCodec`。 | **淘汰**：无故新增外部存储权限声明，臃肿，违背最小权限与包体积原则。 |
| [`miniaudio_player`](https://pub.dev/packages/miniaudio_player) | 4.0.0 / MIT | — | 基于 `flutter_rust_bridge` + `hooks`/`code_assets` 构建 Rust 原生库 + C miniaudio。 | **淘汰**：为节拍提取引入整套 Rust 编译工具链依赖，且它是完整播放器而非可插拔分析器。 |

**可选纯 Dart 数学工具**：[fftea 1.5.0+1](https://pub.dev/packages/fftea)（[GitHub](https://github.com/liamappelbe/fftea)，纯 Dart FFT/STFT，`sdk >=2.14.0 <4.0.0`）版本兼容。但完整 STFT 需把每首歌曲约 1500 万个 PCM 采样点跨平台通道传到 Dart 再分帧做 FFT，内存与 CPU 开销远大于在 Kotlin 解码循环里直接做 4 个 biquad 频段能量提取。**本方案不引入 `fftea`，如未来实测发现 4 频段包络仍不够准再单独立项评估。**

### 1.2 `just_waveform` 不直接进 `pubspec.yaml` 的源码级原因（已核实原文）

1. **打不开本项目的歌曲 URI**：本项目 `Track.uri` 是 `content://` URI（`SourceType { mediaStore, saf }`；`LibraryBridge.kt:144` 写入 `uri.toString()`，如 `content://media/external/audio/media/<id>` 或 SAF 文档 URI）。而 `WaveformExtractor.java` 执行的是 `extractor.setDataSource(inPath)`（字符串路径重载，`inPath = audioInFile.path`）。Android 的 `setDataSource(String path)` 只接受文件系统路径，**传 `content://` 字符串会抛 `FileNotFoundException`/`IOException`**。直接用 `just_waveform` 只能先把整首拷贝到临时文件再解码——多一次大文件闪存读写（更费电、更慢、占临时空间）。改用 `MediaExtractor.setDataSource(Context, Uri, Map<String,String>)` 在项目自有代码里只需一行即可支持，正如项目 `MetadataReader.kt:17` 的 `retriever.setDataSource(context, uri)` 已经这样打开 `content://` URI。
2. **不可取消**：`ProcessThread` 解码循环没有公开取消 API，`JustWaveform._progressControllers` 是静态 Map 按文件路径 keyed。用户切歌/连点 3 首歌时，旧歌仍在后台满速解码，违背“省电”硬约束。自有桥用单线程 Executor + `cancelled` 并发集合 + `requestId`（照搬本仓 `LibraryBridge.kt` 已有的 `cancelled: ConcurrentHashMap.newKeySet<String>()` 模式）可在每个解码 buffer 边界立刻停止并释放 `MediaCodec`。
3. **输出只有全频 min/max，且写死 16-bit PCM**：`WaveformExtractor.java` 把每段 PCM 折叠成一对 `minSample, maxSample`，丢掉频率信息（hi-hat、人声爆破音与底鼓 kick 混在一个峰值里）；同时写死 `buf.asShortBuffer()` 按 2 字节解析 PCM，遇到 32-bit float / 24-bit 或中途格式变化就会出错。

### 1.3 第三方路线 vs 轻量自研必要性/成本对比（满足 AGENTS.md 要求）

| 路线 | 新依赖/外部仓库 | 权限 | 能否逐拍 + 两模式 | 预计代码/改造量 | 功耗与维护风险 |
|---|---|---|---|---|---|
| A. 直接引 `just_waveform` + Dart 后处理 | 1 个 Flutter 插件 | 0 | 需先把 `content://` 拷成临时文件；min/max 只能估粗略 BPM，难稳定区分鼓点；不可取消 | Dart 封装 + 临时文件拷贝清理 + 自写 BPM/峰值算法（约 500 行 Dart） | 首次分析多一次整曲 I/O 拷贝；切歌无法停止后台解码；频带混杂导致鼓点误检率高 |
| B. fork `just_waveform` 改原生 | git fork 依赖 | 0 | 可改 `setDataSource(context, uri)` 与取消，但仍只输出 min/max（除非再改输出格式） | fork 仓维护 + 改 Java ~150 行 + 自写 Dart 算法 | 长期维护第三方 fork 仓，构建绑定 git 源 |
| **C. 自有 Kotlin 桥（借鉴 `just_waveform` MIT 循环）+ 纯 Dart 节奏算法（推荐）** | **0 个新 `pubspec` 包，0 个外部 Maven 仓库，0 个 FFmpeg/Rust 二进制** | **0 个新权限** | 直接解 `content://`，原生输出 4 频段能量包络，支持取消、限速平滑解码与磁盘缓存 | Kotlin ~340 行 + 纯 Dart ~450 行 + GLSL ~40 行 + 测试 ~400 行 | 解码复用 Android 系统 `MediaCodec`，限速平摊 CPU/IO 负载 + 只首次分析一次落盘缓存；代码全部在本仓可单测 |

---

## 2. 总体架构与封装边界（回答“内部实现还是二次封装”）

**结论：节奏采集与分析做成独立的逻辑服务层（二次封装在数据/逻辑层，不在 UI 组件内部做音频解码），视觉组件只新增只读信号输入与模式参数。**

```text
[歌曲 uri (content:// MediaStore / SAF) 或 Demo 模拟鼓机]
        │
        ▼  (首次无缓存时，单任务串行队列，切歌取消旧任务，25× 限速平滑解码)
┌─────────────────────────────────────────────┐
│ RhythmBridge.kt  (自有原生桥，~340 行)        │
│ MethodChannel: local_music/rhythm           │
│ MediaExtractor.setDataSource(context, uri)  │
│ MediaCodec 最低优先级后台线程解码 PCM       │
│ 4 个 RBJ biquad 带通 → 10ms 帧能量 (uint8×4)│
└─────────────────────────────────────────────┘
        │  ByteArray -> Uint8List (3 分钟歌约 72 KB，仅一次跨通道)
        ▼
┌─────────────────────────────────────────────┐
│ RhythmAnalyzer (纯 Dart 算法，~300 行)       │
│ 对数频通量起音曲线 → 自相关估 BPM/置信度     │
│ 网格相位 t0 + 自适应峰值拾取逐拍 beatsMs    │
│ RhythmCurve 模型 + RhythmCache (二进制磁盘)  │
└─────────────────────────────────────────────┘
        │  缓存命中时直接读曲线（几毫秒），不启动音频解码
        ▼
┌─────────────────────────────────────────────┐
│ RhythmController (实现 RhythmSignalSource)  │
│ 提供 rhythmControllerProvider（跨路由存活） │
│ 插值媒体时钟 + readFrame() 单快照读取       │
│ 位置区间跨过硬切鼓点 → 暂停绝不积累鼓点事件 │
└─────────────────────────────────────────────┘
        │  环的 30 FPS Timer tick 调一次 readFrame()，结果缓存给 paint() 用
        ▼
┌─────────────────────────────────────────────┐
│ HolographicChargingRing (只加 3 个可选参数)  │
│ rhythm: RhythmSignalSource? (默认 null)     │
│ rhythmMode: HolographicRhythmMode           │
│   ├─ smoothTempo  相位积分变速 + 低频呼吸   │
│   └─ beatWave     每声鼓点向外发射一圈波纹  │
│ rhythmAmount: double = 1.0 (律动深浅 0..1)  │
└─────────────────────────────────────────────┘
```

**职责边界原则**：
- 组件内部**绝不做**音频解码、MethodChannel 调用、文件读写——保证无音频源（Demo 模拟源）和单测环境（`flutter_tester` 注入假 `RhythmSignalSource`）零原生依赖即可测试。
- `RhythmController` 的 `readFrame()` 与 `updatePositionMs()` **绝不调用 `notifyListeners()`**。`RhythmController` 不会在 30 FPS tick 里触发 `setState` 或 Riverpod state 重建；环在已有的 Timer tick 与 `paint()` 里直接消费数值（说明：`PlayerPage` 第 236 行本身已经 `ref.watch(playerUiControllerProvider)`，播放快照更新带来的既有页面重建维持原状，本方案**不新增任何额外 rebuild**，也不把环重绘扩散到非环图层）。
- 组件参数全部可选且默认值代表“关闭律动”：当 `rhythm == null` 或 `rhythmAmount == 0` 时，组件行为、uniform 数值、Shader 输出与当前 D7 版本**完全一致**（既有 8 个玻璃环测试断言的 `painter.intensity` 等基础字段绝不被覆写，全部 720 个存量测试保持不动并通过）。

---

## 3. 原生 PCM 解码与 4 频段能量提取（`RhythmBridge.kt`）

### 3.1 通道与方法契约

在 `MainActivity.configureFlutterEngine` 注册新通道；`MainActivity.onDestroy`（现有重写位于 `MainActivity.kt:279–291` 内已调 `libraryBridge.dispose()`）并入 `rhythmBridge.dispose()`。后台工作线程调用 `MethodChannel.Result` 前先切到主线程 `Handler(Looper.getMainLooper()).post { ... }`（与 `LibraryBridge` 一致，遵循 Android 平台通道线程规则）：
- MethodChannel：`local_music/rhythm`
- 方法：
  1. `extractBands`
     - 参数：`requestId: String`（调用方生成唯一 ID）、`uri: String`（`track.uri` 原样传入）
     - 返回：成功时返回 `Map`：
       `{ "durationMs": Long, "frameRateHz": 100, "bands": ByteArray, "sizeBytes": Long, "mtimeMs": Long }`
       - `bands` 经 StandardMessageCodec 从 Kotlin `ByteArray` 映射为 Dart `Uint8List`（已核实映射关系正确），每帧固定 4 字节 `b0, b1, b2, b3`（uint8 幅度能量），零 Base64 开销。
       - `sizeBytes` / `mtimeMs` 用 `contentResolver.query(uri, arrayOf(OpenableColumns.SIZE), ...)`（`sizeBytes`）与 MediaStore 可查时取 `_data`/元数据修改时间（尽力获取，取不到则为 `0`；叠加解码得到的 `durationMs` 组成缓存指纹）。用于识别“同一 URI 文件内容被替换”。
     - 失败时 `result.error(code, message, null)`：`code` 取 `unopenable_uri`、`no_audio_track`、`decode_failed`、`cancelled`。
  2. `cancel`
     - 参数：`requestId: String`
     - 行为：将 `requestId` 加入 `cancelled` 并发集合，主线程立即 `result.success(null)`（真正停止在解码线程下一个 buffer 边界发生）。
     - Dart 侧注意：`cancel` 返回成功只代表标记已置位，**原先那条 `extractBands` Future 随后会以 `cancelled` 错误完成**——Dart 端所有 `extractBands` 调用都在同一个 `async` 函数体内 `try/catch` 消费，绝不产生未捕获 Future 异常（详见 §5.3）。

### 3.2 解码与信号处理实现要点

- **URI 打开**：`extractor.setDataSource(context, Uri.parse(uriString), emptyMap())`。支持 MediaStore `content://` 与已持久授权 SAF `content://` URI，无需拷贝临时文件。
- **后台最低优先级 + 25× 限速平滑解码（防 I/O 争抢与温度突刺）**：
  - 专用单线程 `Executors.newSingleThreadExecutor()`，工作线程内调用 `android.os.Process.setThreadPriority(android.os.Process.THREAD_PRIORITY_LOWEST)`（nice 19，最低后台优先级，只在系统 CPU 空闲时运行，绝不抢占 ExoPlayer 音频解码、AudioTrack 写入或 Flutter UI）。
  - 防止瞬间把一首未缓存歌曲在 0.3 秒内全速解完导致磁盘 I/O 与 ExoPlayer 读取争抢（尤其针对云端 SAF `DocumentsProvider`）：在解码循环里维护 `decodedAudioUs`（累计已处理的 PCM 音频时长微秒数）与 `startWallUs`（`SystemClock.elapsedRealtimeNanos()/1000` 起始墙钟），按 `targetElapsedUs = decodedAudioUs / 25.0`  pacing：若当前实际耗时 `< targetElapsedUs`，`Thread.sleep(...)` 睡到目标时刻再解下一块。即整曲分析墙钟时间约为 `歌曲时长 / 25`（3 分钟歌约 **7.2 秒** 平滑跑完，负载均匀摊开，既不发热突刺也不抢播放 I/O）。
- **解码循环与取消/看门狗**：参照 `just_waveform` `WaveformExtractor.java` 的 `dequeueInputBuffer` / `dequeueOutputBuffer` 循环（文件头部保留其 MIT 署名注释并在 `docs/release/LICENSES.md` 登记）。循环每一步检查 `cancelled.contains(requestId)` 或 `Thread.currentThread().isInterrupted` 或墙钟超时（`> 60s`，防损坏文件卡死），命中立即中止；`MediaCodec` 与 `MediaExtractor` 统一在 `finally` 中安全 `release()`（各包独立 try/catch 防二次释放异常）。
- **PCM 编码按位宽显式分支（不再犯 `just_waveform` 硬编码 16-bit 的错）**：
  - 读取 `MediaFormat.KEY_PCM_ENCODING`（minSdk 26 支持；格式里未提供时默认 `AudioFormat.ENCODING_PCM_16BIT`），对 32-bit float、16-bit int、24-bit int（3 字节小端符号扩展后右移 8 位）、32-bit int（4 字节小端右移 16 位）分别解析为归一化 `[-1, 1]` 的声道均值采样；`INFO_OUTPUT_FORMAT_CHANGED` 时更新采样率/声道数并重算滤波器系数。
  - 遇到未知 PCM 编码直接抛业务异常回 `decode_failed`（绝不按错误字节宽度硬读错位）。
  - 把 PCM buffer → 单声道 `FloatArray` 转换抽成纯 JVM 静态函数（放 `RhythmBandFilter.kt` 或同文件纯函数 `decodeMonoSamples`，不引用 `android.*` 类，只读字节/浮点），这样 `testDebugUnitTest` 能直接喂构造的 `byte[]` 验证 4 种编码与多声道混合结果！
- **4 个 RBJ biquad 二阶带通滤波器**（公开 Audio EQ Cookbook 公式，自写无版权障碍；纯 JVM 实现便于 Kotlin 单测）：
  - `b0`（kick 底鼓核心）：`80 Hz` 中心、`Q = 1.2`
  - `b1`（鼓体/低频贝斯）：`180 Hz` 中心、`Q = 1.0`
  - `b2`（军鼓主体）：`900 Hz` 中心、`Q = 0.8`
  - `b3`（hi-hat 高频瞬态）：`6500 Hz` 中心、`Q = 1.0`
  - 每个 hop 固定 `hopSamples = sampleRate / 100`（44.1kHz 时 441 样本 = 10ms；用浮点/累加余数相位跨 buffer 连续累加，保证全曲时间戳无累积漂移）。
  - 每帧统计 4 个频带的平均功率 `meanSquare`，先存入全曲 `FloatArray`（**先存全曲浮点功率，最后统一量化，不在解码中途分块各自归一化**）。
- **全局 p95 归一化 + sqrt 幅度压缩量化（防弱信号被量化成 0）**：
  - 全曲解码完成后，取全部帧 `meanSquare` 的 **95 分位数**作为参考功率 `refPower`（全曲口径，避免安静前奏导致副歌长期顶死 255；排除全 0 静音帧后计算）。
  - 每频带每帧映射为字节：`v = (sqrt(power / refPower).coerceIn(0.0, 1.5) / 1.5 * 255).roundToInt()`。先做 `sqrt`（能量→幅度）压缩再量化成 0..255，保证安静段落的起音在 Dart 侧取对数通量时仍有足够量化分辨率，不产生伪脉冲。

---

## 4. 节奏曲线算法与缓存（纯 Dart）

### 4.1 文件职责

- `app/lib/features/player/rhythm/rhythm_models.dart`：不可变 `RhythmCurve`（含 `bass` 包络 `Uint8List`、`beatsMs` `Int32List`、`beatStrengths` `Uint8List`、`bpm`、`tempoConfidence`、`durationMs`、`fingerprint`）及 `RhythmBandData` 解析与二进制编解码纯函数。
- `app/lib/features/player/rhythm/rhythm_analyzer.dart`：纯 Dart 算法（不碰平台通道、不碰 Flutter Widget）。
- `app/lib/features/player/rhythm/rhythm_cache.dart`：二进制缓存读写与 LRU；构造函数接收可选 `Future<Directory> Function()? directoryProvider`（生产默认 `getApplicationSupportDirectory()`，单测注入临时目录，**绝不在方法内部硬编码直接调用 `path_provider` 顶层函数**）。
- `app/lib/features/player/rhythm/native_rhythm_source.dart`：`abstract interface class RhythmTrackAnalyzer { Future<RhythmBandData?> analyze({required String requestId, required String uri}); Future<void> cancel(String requestId); }` 与默认实现 `NativeRhythmTrackAnalyzer`（封装 `MethodChannel('local_music/rhythm')`）。接口返回 `null` 表示“被取消/不可用”，业务错误由实现内部归一化为返回 `null` 或抛出受检 `RhythmAnalysisException` 并在上层吞掉回退。
- `app/lib/features/player/rhythm/rhythm_controller.dart`：对外控制器、`RhythmSignalSource` 接口、`RhythmFrameView` 快照视图、`HolographicRhythmMode` 枚举与 `rhythmControllerProvider`。

### 4.2 起音曲线、BPM 自相关与逐拍鼓点算法

1. **对数频通量起音（Onset Flux）**：输入 4 频带字节能量还原为 `E_b[i] = byte[i] / 255.0`，取 `L_b[i] = ln(1.0 + 20.0 * E_b[i])`，相邻帧正增量：
   `flux[i] = 2.4*max(0, ΔL_0[i]) + 1.2*max(0, ΔL_1[i]) + 0.6*max(0, ΔL_2[i]) + 0.2*max(0, ΔL_3[i])`
   （`b0` kick 权重最高，`b3` hi-hat 权重压到 0.2）。再做局部均值去直流（窗口 ±0.4s）。
2. **BPM 估计（自相关 lag 范围精确核算）**：
   - 帧率 `100 Hz`（10ms/帧），周期 `lag`（帧）与 BPM 的关系为 **`BPM = 6000 / lag`**。搜索范围 **BPM `65..180` 对应 `lag = 33..92` 帧**（注意不是 8..92；lag 8..32 对应的是 188..750 BPM 的错误区间）。计算归一化自相关 `AC(lag)`。
   - 乘以柔和的对数周期高斯先验（中心 120 BPM，σ = 0.35 log2 octave）防八度误判；在 70..160 BPM 甜区内取主峰值 `lagBest` 并做抛物线插值得到小数 `lagBestRefined`，输出 `bpm = 6000.0 / lagBestRefined`。
3. **`tempoConfidence`（单调正向：越高越可信）**：
   - `peakNorm`：主峰值处的原始归一化自相关值（0..1，节拍越规律越接近 1）。
   - 非八度干扰峰 `second`：在与 `lagBest` 相距 `±12%` 以外（排除相邻抖动）且不处于 0.5×/2× 整数倍邻域的候选 lag 中找最大 `AC` 值（找不到则 `second = 0`），区分度 `distinct = (1.0 - second / max(bestAc, 1e-6)).clamp(0.0, 1.0)`。
   - `tempoConfidence = (0.6 * peakNorm + 0.4 * distinct).clamp(0.0, 1.0)`。
   - 阈值判定：`tempoConfidence < 0.35` 判为弱节奏曲目（氛围/古典/清唱），不强行走 BPM 变速，`flowRate` 走温和慢波，`beatsMs` 仅保留少量强起音。方向明确：**值越大越可信**。
4. **网格相位 `t0` 与逐拍鼓点时间戳 `beatsMs`**（自相关只给周期不给起始相位，必须显式求 `t0`）：
   - 令 `T_frames = 6000.0 / bpm`（如 120 BPM 时 `T_frames = 50` 帧）。在相位桶 `p ∈ [0, T_frames)`（以 `0.5` 帧步进）计算梳齿得分 `comb(p) = Σ_k fluxAt(p + k * T_frames)`（线性插值取帧间 `flux`），取最大化 `comb(p)` 的相位 `pBest` 作为网格起点 `t0Ms = pBest * 10.0`。
   - 对每个预测网格点 `tPred = t0Ms + k * T_ms`（`T_ms = 60000 / bpm`）：在窗口 `[tPred - 0.30*T_ms, tPred + 0.30*T_ms]` 内找自适应阈值峰值（阈值 = 局部 ±0.45s 平均 `flux` 的 `1.35` 倍，下限 0.06；取窗口内最大峰值并允许其落在偏离 `tPred` 的真实起音点）。找不到超阈值峰值的拍位**留空不造波**。
   - 去抖最小间隔 `refractoryMs = 0.35 * T_ms`：由于相邻窗口间隔 `1.0*T_ms`、半宽 `0.30*T_ms`，两个相邻窗口选出的峰最小距离为 `0.40*T_ms > 0.35*T_ms`——**数学上保证去抖绝不会删掉相邻合法拍点**（180 BPM 时 `refractory = 117ms` 同样成立），同时消除单次底鼓余振的重复触发。
   - 输出按毫秒升序的 `beatsMs: Int32List` 与对应力度 `beatStrengths`（0.5..1.0，由该峰值 `flux` 相对中位数比例计算）。
   - `bass` 包络直接取 `b0` 频带能量字节序列做 3 帧滑动平均存为 `Uint8List`。

### 4.3 磁盘缓存契约

- 目录：`<getApplicationSupportDirectory()>/rhythm_cache/`（单测通过注入 `directoryProvider` 指向临时目录）。
- 文件名：`<track.id>.v1.bin`（`track.id` 形如 `track-<16hex><16hex>`，URL/文件名安全，已核实 `stableTrackIdForFile`）。
- 头部校验：魔数 `'RM01'`、`durationMs`、文件指纹 `fingerprint`（`'$sizeBytes:$mtimeMs:$durationMs:${uri.hashCode}'`）、`frameRateHz = 100`、`bpm`（float32）、`tempoConfidence`（float32）。
- 数据体：`bass` 包络 `Uint8List`（10ms 1 字节，3 分钟 18 KB）+ `beatsMs` 差分 varint + `beatStrengths` 字节（约几百字节）。**单首约 20 KB**。
- LRU：按文件最后访问/修改时间保留最多 **300 首**（总占用 < 8 MB）。写入先写 `.tmp` 再 `rename` 原子替换，损坏头/长度不符自动视为未命中重算。

---

## 5. `RhythmController` 公共接口与防状态错配设计

### 5.1 单快照读取接口（避免多个 getter 各自推进状态）

组件每帧只调用一次 `readFrame()`，拿到同一个复用视图对象（返回引用不 new 对象、不分配新 List），所有字段在同一时刻一致：

```dart
enum HolographicRhythmMode {
  /// 推荐主形态：波动推进频率随整体节奏平滑变速 + 低频鼓点驱动光效强度呼吸。
  smoothTempo,

  /// 另一种体验形态：每一声鼓点向外发射一圈扩散波纹。
  beatWave,
}

/// 每帧复用的只读视图（由 RhythmSignalSource 持有并原地更新字段，调用方不得跨帧持有引用修改它）。
class RhythmFrameView {
  double flowRate = 1.0;      // 波动速率倍率（平滑后，约 0.6..1.9）
  double bass = 0.0;         // 平滑低频能量 0..1
  double beatEnvelope = 0.0; // 平滑鼓点呼吸包络 0..1（attack 25ms / release 320ms）
  int waveEpoch = 0;         // 切歌或 seek 跳变 >120ms 时自增；环发现 epoch 变化立即清空在途波纹
  final List<double> newBeats = <double>[]; // 本帧新跨过的鼓点力度列表（每帧清空重写，仅供 beatWave 消费）
}

abstract interface class RhythmSignalSource {
  RhythmFrameView readFrame();
}
```

**为什么用“位置区间跨过”产生鼓点事件**：
- 在 `readFrame()` 内部记录上一次读取位置 `_lastQueryPosMs` 与当前插值位置 `queryPosMs`，用二分查找从 `beatsMs` 中挑出落在 `(min(last, cur), max(last, cur)]` 区间内的鼓点填入 `_view.newBeats`。
- **暂停（`isPlaying == false`）时 `queryPosMs` 不再前进**，`last == cur`，因此 `newBeats` 恒为空——从机制上杜绝“暂停期间积累鼓点、恢复播放时一口气吐出”的问题。
- **Seek 跳变（`|newIncomingPos - predictedPos| > 120ms`）或切歌**时：立即更新 `_lastQueryPosMs = queryPosMs`（不在 seek 帧跨过旧区间）、`_view.waveEpoch++`、`_view.newBeats.clear()`，并在接下来的 `0.15s` 内保持 `flowRate/bass/beatEnvelope` 平滑过渡。环在 `readFrame()` 中一旦检测到 `view.waveEpoch != _lastSeenWaveEpoch`，立即把本地 8 槽 `_waveAmps` 清零并把 `_lastSeenWaveEpoch` 更新为新值——**组件无需持有任何 controller 私有状态就能精确清空旧波纹**。

### 5.2 `RhythmController` 定义与构造

```dart
class RhythmController implements RhythmSignalSource {
  RhythmController({
    RhythmTrackAnalyzer? analyzer,   // 默认 NativeRhythmTrackAnalyzer()；测试注入 fake
    RhythmCache? cache,              // 默认 RhythmCache()；测试注入内存/临时目录实现
    double initialLatencyOffsetMs = 0.0, // 曲线查询偏移：queryPos = mediaPos + offset
  });

  // RhythmSignalSource 实现
  @override
  RhythmFrameView readFrame();

  bool get isReady;
  bool get isAnalyzing;
  double get estimatedBpm;
  double get tempoConfidence;
  double latencyOffsetMs;            // 可运行时直接赋值微调（Demo 滑杆绑定）

  /// 切换当前曲目并取消上一首未完成的分析。相同 trackId+uri+fingerprint 重复调用无副作用。
  /// 分析全程内部 try/catch 兜底（含 MissingPluginException / PlatformException / IOException），
  /// 任何失败静默回退 isReady=false，不向外抛出未捕获异常、不影响播放。
  Future<void> setTrack({required String trackId, required String uri, int durationMs = 0});

  /// 由外部播放状态同步位置（绝不调用 notifyListeners 或触发 Widget 重建）。
  void updatePositionMs(
    int positionMs, {
    required bool isPlaying,
    double playbackRate = 1.0,
  });

  /// 纯 Dart 模拟鼓机源（Demo 用）：按精确周期在本地时钟上产生 kick 脉冲包络与鼓点事件，
  /// 完全不调用原生分析器或缓存。bpm 传 null 恢复真实歌曲模式。
  void useSyntheticTempo(double? bpm);

  void dispose(); // 幂等：取消未完成原生任务、释放内部资源
}
```

**时钟插值细节**：
- 每次 `updatePositionMs(pos, isPlaying)` 更新锚点 `_anchorPosMs` 与 `_anchorWallUs`（`Stopwatch` 微秒）。
- 当前媒体位置 `mediaPosMs = _anchorPosMs + (_isPlaying ? (nowWallUs - _anchorWallUs) / 1000.0 * _playbackRate : 0)`；曲线查询位置 `queryPosMs = mediaPosMs + latencyOffsetMs`。
- `latencyOffsetMs` 符号口径统一（全文及 Demo UI 一致）：**正值 = 提前查询曲线（画面提前触发），负值 = 延后查询曲线（画面推迟触发）**。若试听觉得波纹比耳朵听到的鼓声**早**，把滑杆往负调；觉得比鼓声**晚**，往正调。默认 `0ms`（不预设立场），在 Demo 上用 `-150..+150ms` 滑杆试听校准后如需调整再改默认常量。
- 新一次 `updatePositionMs` 到达时，`incoming - predicted` 偏差 `>120ms` 才判为 seek/跳点并 `waveEpoch++`；`<=120ms` 只平滑重锚，防播放流抖动触发误清空。

### 5.3 异步取消与错误绝不逃逸

- `RhythmController.setTrack` 生成单调递增 `_requestSerial` 拼成 `requestId = 'r_${identityHashCode(this)}_${++_requestSerial}'`。
- 发起新任务前：若旧任务 `_activeRequestId != null`，先 `unawaited(_analyzer.cancel(oldId).catchError((_) {}))`（cancel RPC 自身也挂 `catchError` 返回空），再启动新任务。
- 每个 `setTrack` 内部的 `async` 流程整体包在 `try { ... } on Object { /* 回退静默态 */ }` 中——无论是 `MethodChannel` 未注册的 `MissingPluginException`（单元测试环境典型情况）、原生 `PlatformException(code: 'cancelled')`、缓存磁盘 IO 异常，全部在这一层被捕获并按结果相关性处理：
  - 若完成后 `requestId != _activeRequestId` 或 controller 已 `dispose()`，直接丢弃结果不写状态（切歌后旧歌分析结果绝不污染新歌）；
  - 若是当前任务成功结果，更新曲线与 `isReady`；若失败且非用户主动切歌，标记本次静默失败并保留温和流动。

---

## 6. 玻璃环与 Shader 律动改造（严格对齐真实源码行号与 D7 功耗）

### 6.1 `HolographicChargingRing` 新增 3 个可选参数

在现有构造函数参数表末尾追加（既有参数、默认值、既有测试断言完全不动）：
```dart
this.rhythm,                                 // RhythmSignalSource?，默认 null（完全保持当前画面）
this.rhythmMode = HolographicRhythmMode.smoothTempo,
this.rhythmAmount = 1.0,                     // double，0..1 律动深浅（正式设置页不暴露）
```

### 6.2 Timer tick 与 `paint()` 的分工（已按真实代码核实修正）

经读源码确认（`holographic_charging_ring.dart:254–260` 与 `:501–541`）：
- `_frameTimer` tick 只推进 `_virtualTime`、同步背景映射并 `_framePulse.emitFrame()`；**所有 uniform 都在 `HolographicRingPainter.paint()` 内重新写入**。因此绝不能只在 Timer 里写 `b.intensity`（下一帧会被 `paint()` 用未调制字段覆盖）。
- 正确挂点分两步：
  1. **Timer tick 里（仅每帧 30 次）**：若 `widget.rhythm != null && widget.rhythmAmount > 0`，调用一次 `final view = widget.rhythm!.readFrame()`（节奏平滑器在 controller 内部只在此处随 dt 推进一次），把信号值与 `beatWave` 在途槽位更新存到 `_ringPainter` 的**专用新字段**上（如 `_ringPainter.rhythmFlowRate / rhythmBass / rhythmBeatEnvelope / rhythmWavesDirty`），并更新 `_virtualTime`：
     - `smoothTempo` 模式：`_virtualTime += dt * widget.animationSpeed.clamp(0.0, 8.0) * lerp(1.0, view.flowRate, widget.rhythmAmount)`（**相位积分防跳变**，`_virtualTime` 本身连续，BPM/变速切换不会引起波形位置闪跳；`u_finePhase`、`u_packet0..3`、`u_lobes1/2` 全由现有代码用 `_virtualTime` 派生，零 Shader 改动即可变速）。
     - `beatWave` 模式：基础玻璃流动保持平缓基底 `_virtualTime += dt * widget.animationSpeed.clamp(0.0, 8.0) * lerp(1.0, 0.65, widget.rhythmAmount)`；而在途鼓点波纹的 `age` 按真实时间推进 `age += dt`（水波传播速度由介质决定，用真实秒数推进物理直观稳定，不随歌曲 BPM 忽快忽慢）。
     - 若 `widget.rhythm == null`：`readFrame` 不调用，走原 `_virtualTime += dt * widget.animationSpeed.clamp(0.0, 8.0)` 代码路径逐字不动。
  2. **`HolographicRingPainter.paint()` 里（写 uniform 时乘倍率，不覆写基础字段）**：painter 新增独立的只读节律倍率字段（默认全为中性 1.0，`rhythmWaveEnabled = false`），在 `paint()` 内局部变量上使用：
     - `b.intensity.set(intensity * (1.0 + rhythmAmount * (0.12 * rhythmBass + 0.10 * rhythmBeatEnvelope)))`（最大 +22%，经现有 `1.0 - exp(-c)` 色调映射柔和收敛，不闪白）；
     - `b.refraction.set(refractionStrength * (1.0 + rhythmAmount * 0.08 * rhythmBass))`；
     - `b.glow.set(glowStrength * (1.0 + rhythmAmount * 0.14 * rhythmBeatEnvelope))`；
     - 驻波系数计算处局部变量改为 `final wa = waveAmp * (1.0 + rhythmAmount * 0.15 * rhythmBass);`（只改 `paint()` 局部变量 `wa`，**不修改 `painter.waveAmp` 字段本身**，因此既有测试对 painter 字段值的精确断言继续通过）；
     - 当 `rhythm == null` 或 `rhythmAmount == 0` 时 `rhythmBass = 0`、`rhythmBeatEnvelope = 0`、`rhythmAmount` 参与项全为 0，各乘式结果精确等于原基础值（IEEE 754 `x * 1.0 == x`），与 D7 输出逐字节一致。
     - 写入 4 个波纹 uniform（§6.3）与波纹开关 uniform `u_rhythmFlags`（`x = rhythmWaveEnabled ? 1.0 : 0.0`）：**Shader 无法感知 Dart 的 `rhythm == null`**，所以通过 uniform `u_rhythmFlags.x` 分支判断，关闭时为 `0.0`，GPU 直接跳过波纹计算并输出与原版完全相同的像素。

### 6.3 `smoothTempo` 光效呼吸参数汇总

见 §6.2 `paint()` 公式：低频 `bass` 主要调制 `waveAmp`（驻波振幅 ±15%）与轻微 `refraction`（±8%）；鼓点 `beatEnvelope` 主要调制 `intensity`（含 bass 共同上限 +22%）与 `glowStrength`（+14%）。包络 attack 25ms / release 320ms 平滑阻尼，无硬开关闪烁。

### 6.4 `beatWave` 8 槽波纹与 GLSL 解析梯度融合（零 `exp`、坐标精确）

1. **Dart 侧固定 8 槽状态与 uniform（零逐帧分配）**：
   - State 持有预分配 `Float64List(8)` `_waveAges` 与 `Float64List(8)` `_waveEffectiveAmps`，以及复用的 `vec4` 写入值（直接调用预缓存的 `UniformVec4Slot.set(a,b,c,d)`，四个槽传参零对象分配）：
     - `u_waveAges01` = `(age0, age1, age2, age3)`
     - `u_waveAmps01` = `(ampEff0, ampEff1, ampEff2, ampEff3)`
     - `u_waveAges23` = `(age4, age5, age6, age7)`
     - `u_waveAmps23` = `(ampEff4, ampEff5, ampEff6, ampEff7)`
     - `u_rhythmFlags` = `(beatWaveActive ? 1.0 : 0.0, 0.0, 0.0, 0.0)`（新增 5 个 `UniformVec4Slot` 在 `_RingShaderBindings` 初始化时获取一次）。
   - 生命周期推进（在 Timer tick 中）：
     - 从 `view.newBeats` 逐个入队到环形写指针 `_waveWriteIndex = (_waveWriteIndex + 1) & 7`，写入 `age = 0`、`ampEff = beatStrength`（0.5..1.0）。
     - 每帧更新每个非空槽（`ampEff > 0`）：`age += dt`；计算前端半径 `front = 0.136 + age * 0.38`；寿命衰减 `fade = _smoothstep(0, 0.045, age) * math.exp(-age * 3.2)`；**在 Dart 预乘好有效幅度 `ampEff = baseAmp * fade * rhythmAmount`**（若波已经跑出环外 `front > 0.47` 或 `fade < 0.01` 则将 `ampEff = 0` 标记槽位空闲）。**因此 GLSL 拿到手的 `u_waveAmps` 已经是包含 fade 的最终有效幅度，GLSL 内绝不再乘一次 `fade`（避免双重衰减导致波前很快看不见）**。
     - `waveEpoch` 变化时：所有槽 `ampEff` 清零（清空在途波纹）。
2. **坐标系与环带边界（严格对齐 `.frag:260-282` 真实定义）**：
   - `.frag` 中 `p = (fragPx - u_ringCenter) / u_ringScale`，`r = length(p)` 已经是除以 `u_ringScale` 后的归一化屏幕半径（现有玻璃环带遮罩为 `innerM: smoothstep(0.145, 0.245)`、`outerM: 1 - smoothstep(0.355, 0.438)`，硬边界 `r < 0.132` 内孔直接返回背景、`r >= 0.440` 外圈直接返回背景；现有 `u_packet` 半径 `0.202..0.435`）。
   - 所以波纹前端 `front = 0.136 + age * 0.38` **就在该 `r` 坐标空间内，绝不再乘 `u_ringScale`（乘像素尺度会让 `front` 瞬间飞出屏幕）**：
     - `age = 0` 时 `front = 0.136`（恰好从清澈内孔边缘外出现）；
     - 约 `0.82 秒` 扩散到 `front ≈ 0.448` 越过玻璃外缘 `0.440`；超出 `0.440` 的区域本来就被 `renderRing` 提前返回原始背景裁掉，因此波纹像水面波撞到环的外沿自然消失，**内孔（`r < 0.132`）和外圈背景保持 100% 原样、无接缝**。
3. **GLSL 融合方式（精确链式求导并入现有 `evalField`，不破坏单遍解析梯度）**：
   - 在 `evalField`（`.frag:122–168` 所在函数，`er` 为径向单位向量、`M = innerM * outerM` 为环带遮罩、`dM_drr` 为遮罩对 `r` 的导数、`grad` 在 `.frag:168` 组装为 `vec2`）内部新增 `u_waveAmps*` 参与的高度项：
     - 若 `u_rhythmFlags.x > 0.5` 才执行 8 槽循环（非 `beatWave` 模式跳过，零开销且原版像素逐字节不变）。
     - 每槽 `amp > 0.001` 时：
       `front = 0.136 + age * 0.38`；`width = 0.018 + 0.022 * min(age, 1.0)`；
       `q = (r - front) / width`；
       `bell = 1.0 / (1.0 + 3.0 * q * q)`（纯有理钟形核，与 `lobeBell` 同思路，**GLSL 全程 0 次 `exp`**）；
       `waveH += bell * amp`；`waveDhdr += (-bell * bell * (6.0 * q / width)) * amp`（`dBell/dr` 精确解析导数）。
     - 并入现有高度与径向梯度链式法则（与 `.frag:164–168` 完全一致）：
       `float Hw = M * waveH;`
       `float dHw_dr = dM_drr * waveH + M * waveDhdr;`
       在最终合成 `H` 与 `dHdr` 处叠加 `H += Hw * 0.55; dHdr += dHw_dr * 0.55;`（0.55 为波纹相对基础环高度的增益系数，可调），后续 `grad = (dHdr * er) + ((dHdth / r) * et)` 自动沿径向投影并包含切向项——**全程在 `vec2 grad` / 标量 `dHdr` 空间运算，不需要也不存在未定义的 `gradR` 变量**。由于乘了 `M` 环带遮罩，内孔与外缘法线扰动严格趋零。
     - 波纹微光增益：复用 `evalField` 返回的 `vec4` 或现有局部变量，在环带内给 glow 项加一个受上限约束的冷色增量（上限 ≤0.10，使用 `waveH` 本身不再乘 fade），保持玻璃清透。所有光效最终仍走现有温和色调映射，保证密集 180 BPM 连击下也不会白成一片。
   - 最坏性能：非 `beatWave` 模式 `u_rhythmFlags.x == 0` 直接跳过；`beatWave` 模式下 8 槽全活跃每像素也只做约 8 次有理分式 + 乘加（约 60–80 次 FMA），比原版未优化的差分 shader 轻一个数量级，仍走 30 FPS 定时预算。

---

## 7. 接入位置（最小改动、跨路由缓存预热、存量测试零破坏）

### 7.1 `rhythmControllerProvider` 归属与生命周期（解决“只随播放页存活会反复取消分析”问题）

经核实：`PlayerPage` 是被 push/pop 的独立路由（`app_router.dart:85`、小唱片经 `player_open_route.dart` 打开），用户退出播放页回到列表后音乐仍在后台播放。若 controller 随 `_PlayerPageState.dispose()` 销毁，用户看一眼播放页就退出会让未缓存歌曲每次分析一半就被取消，永远攒不下缓存。

**推荐设计（本方案默认采纳）**：
- 在 `rhythm_controller.dart` 定义非 autoDispose 的 Riverpod provider：
  ```dart
  final rhythmControllerProvider = Provider<RhythmController>((ref) {
    final controller = RhythmController();
    // 初始同步一次（解决 fireImmediately=false 漏掉已播放歌曲的问题）
    void syncSnapshot(PlayerUiState s) { ... }
    syncSnapshot(ref.read(playerUiControllerProvider));
    final sub = ref.listen<PlayerUiState>(playerUiControllerProvider, (prev, next) {
      if (prev?.track?.id != next.track?.id || prev?.track?.uri != next.track?.uri) {
        final t = next.track;
        if (t == null) {
          controller.clearTrack();
        } else {
          unawaited(controller.setTrack(trackId: t.id, uri: t.uri, durationMs: t.durationMs ?? next.snapshot.durationMs));
        }
      }
      controller.updatePositionMs(next.snapshot.positionMs, isPlaying: next.snapshot.status == PlaybackStatus.playing);
    });
    ref.onDispose(() {
      sub.close();
      controller.dispose();
    });
    return controller;
  });
  ```
  （实现时用 `ref.listen` 在 `Provider` body 内建立订阅符合 Riverpod 3 `flutter_riverpod ^3.5.0` 用法；`PlayerUiState` 的 `track`/`snapshot` 字段已核实存在于 `player_providers.dart:115+`；`PlaybackStatus.playing` 判断与 `player_page.dart:249` 完全一致。）
- **生命周期语义**：
  - 一旦播放页首次读取 `rhythmControllerProvider`，该 provider 在整个 App 会话期存活，跨 `PlayerPage` 开关持续跟踪当前曲目与播放位置——因此即使关掉播放页，正在后台跑的那一首（约 `时长/25` 秒，通常 5–8 秒）也能平滑跑完并写入磁盘缓存，下次打开播放页立即可用；切歌则立即取消前一首，**绝不会并行分析多首、绝不扫描全库**。
  - `app_shell.dart`、路由文件、播放引擎文件**一行都不用改**（provider 内部自包含 `ref.listen`，不依赖 UI 页面存活）。
  - 单元测试可直接 `ProviderContainer(overrides: [rhythmControllerProvider.overrideWithValue(fakeController)])` 注入假 controller，或注入 `FakeRhythmTrackAnalyzer` 给 `RhythmController` 构造函数。
- **`PlayerPage` 改动缩到最小**：`PlayerPage` 已是 `ConsumerStatefulWidget`（`_PlayerPageState` 位于 `player_page.dart:44–51`），只需在 `HolographicChargingRing`（`player_page.dart:351`）构造参数里加：
  - `rhythm: ref.watch(rhythmControllerProvider)`（非 autoDispose provider 不会触发 dispose；`PlayerPage` 无需在 `_PlayerPageState` 持有或销毁 controller，无需在 `initState` 写额外 `listenManual`）
  - `rhythmMode: HolographicRhythmMode.smoothTempo`（正式播放页默认主形态；见 §10 Q3）
  - 其余所有参数、`isAnimating: isPlaying`、`_discKey`、`semanticsLabel` 与 `PlayerDiscFlightVisual` 均不动；`vinyl_disc.dart`、小唱片、`app_shell.dart` 不动。

### 7.2 存量测试安全保证（`app_shell_test.dart` 零改动目标）

`app/test/features/shell/app_shell_test.dart` 会用假曲目 `content://audio/$id` 跑真实 `PlayerPage`，且**没有 mock `local_music/rhythm` 通道、也没有 mock `path_provider`**。本方案靠三重防线保证**不修改 `app_shell_test.dart` 任何一行**也全绿通过：
1. `RhythmController.setTrack` / `updatePositionMs` / `readFrame` / `dispose` 内部所有平台通道与磁盘 Future 均在 `try/catch (Object)` 中消化（`MissingPluginException`、`PlatformException`、`FileSystemException` 全部静默回退），`NativeRhythmTrackAnalyzer.cancel` 的 Future 也全部挂 `.catchError`——**绝不产生任何未捕获异步异常导致测试框架 fail**。
2. `setTrack` 按 `trackId + uri` 去重：测试里假曲目 `track.id` 固定，`positionMs` 频繁更新只走纯内存的 `updatePositionMs`，不会反复发平台调用。
3. `readFrame` 在尚未有曲线（`isReady == false` 且无模拟源）时直接返回中性值（`flowRate = 1.0, bass = 0, beatEnvelope = 0, newBeats = []`），画面与未接入前一致。

实施门禁会专门全量运行 `app_shell_test.dart` 与全量 720+ 测试证明这一点；若实测发现个别既有测试因环境差异需要显式 override `rhythmControllerProvider`，只允许在测试 ProviderScope overrides 列表里添加 fake（不删改任何断言），并如实记录在报告中。

### 7.3 独立 Demo（`holographic_ring_demo_page.dart`）

在纯净视图展开面板内新增「节奏律动」实验区，全部使用项目自建 UI 库组件（`app/lib/ui/` 下的 `UiSegmentedCapsule`、`UiButton`、`UiSlider` 等，实施前读取其真实构造函数签名，遵守 AGENTS 禁止裸 Material 默认视觉规则）：
1. **律动模式三选一胶囊**：`关闭`（`rhythm: null`） / `变速呼吸`（`rhythm: _rhythm, rhythmMode: smoothTempo`） / `鼓点波纹`（`rhythm: _rhythm, rhythmMode: beatWave`）。Demo 默认进入「变速呼吸」并挂模拟 `120 BPM` 源，一打开就能直接看到律动。
2. **模拟节拍源按钮**：`90 BPM` / `128 BPM` / `160 BPM`（调用 `_rhythm.useSyntheticTempo(bpm)`，零原生依赖立即可对比）。
3. **真歌曲线预览按钮**：从已扫描曲库 provider 取真实歌曲（优先本地 MediaStore 曲目），调用 `_rhythm.setTrack(trackId, uri)` 走真实 `local_music/rhythm` 离线预分析；就绪后 Demo 用虚拟播放位置 `posMs` 随时间递增推进 `updatePositionMs` 驱动环（**不在 Demo 里再建一个出声的 `AudioPlayer` 实例**，避免双路音频争抢与费电；曲线本身的鼓点时间戳精度与真实播放查表完全同一套代码路径）。面板上只读显示 `BPM xx.x · 置信度 xx% · 鼓点 xx 个`（分析中显示 `正在后台预分析…`）。
4. **律动深浅滑杆**：`rhythmAmount` 0.0–1.5（默认 1.0，方便调到手感和视觉平衡最好的档位）。
5. **声画延迟校准滑杆**：`latencyOffsetMs` `-150ms .. +150ms`（步长 10ms，默认 0ms；标签注明「正值画面提前 / 负值画面延后」）。用真歌或外放音乐对比试听，定准后把最好值回填为默认常量。

---

## 8. 省电、权限、异常与合规红线

1. **权限零新增**：
   - 不改 `app/src/main/AndroidManifest.xml`；不引入任何声明 `RECORD_AUDIO` 的依赖。
   - 验收硬断言：构建后用 `apkanalyzer`（或 SDK `build-tools` 内对应工具）读取 release APK 合并 Manifest 权限列表，断言 `android.permission.RECORD_AUDIO` **不存在**，且与当前 D7 release 包的 `<uses-permission>` 集合**完全一致**；真机再用 `adb shell dumpsys package` 复核。
2. **生命周期与省电细节**：
   - 只对“当前曲目且无有效缓存”启动一次预分析；命中缓存零音频解码。
   - 原生线程 `THREAD_PRIORITY_LOWEST`（nice 19）+ **25× 实时速率 pacing**（3 分钟歌约 7.2 秒均匀跑完），不瞬间吃满 CPU/磁盘。
   - `RhythmController.setTrack` 切歌与 `dispose` 立即触发 `cancel`；原生在每个 buffer 边界响应取消并在 `finally` 释放 `MediaCodec` 与 `MediaExtractor`。
   - 玻璃环严格继承 D7：30 FPS `Timer.periodic`、暂停/后台/`TickerMode` 关闭/不可见直接取消 Timer（`beatWave` 在途波纹随画面冻结，恢复播放继续扩散；`smoothTempo` 冻结当前相位不重置）。减少动态（`MediaQuery.disableAnimationsOf`）开启时完全静态玻璃画面，**不做鼓点光效闪烁**（符合 `MOTION.md`/`A11Y.md` 光敏安全与减少动态契约）。
   - 所有新 uniform 槽在 `_RingShaderBindings` 初始化时缓存一次；Timer tick 只取一次 `readFrame()` 复用视图；`paint()` 不 new `List`/`Map`，波纹数据直接写 `UniformVec4Slot.set(...)`。
3. **异常与兜底**：加密 `.kgg`、损坏文件、无权限 URI、云端 SAF 读取失败、`MediaCodec` 失败 → 原生返回结构化错误码，Dart 捕获后 `isReady=false`，玻璃环安静保持匀速玻璃流；不弹 Toast 打扰、不抛未捕获异常、不影响 `just_audio` 正常播放。弱节奏曲目（`tempoConfidence < 0.35`）自动退回慢速均匀水波。
4. **许可证与开源合规**：
   - **不修改 `pubspec.yaml` / `pubspec.lock`**（零新增依赖，无需串行 `pubspec` 排队，也不影响 App 内 `LicensePage` 的依赖列表）。
   - `RhythmBridge.kt` 解码泵循环借鉴 `just_waveform`（MIT License, Copyright (c) 2021 Ryan Heise and the project contributors）：文件头部注释保留 MIT 版权声明，并在 `docs/release/LICENSES.md` 第 3 节末尾补一条“原生代码片段借鉴声明（just_waveform MIT）”。
   - 不引入 FFmpeg（符合 `LICENSES.md` §4），不引入 GPL（aubio/BTrack）或外部 JitPack 仓库。

---

## 9. 文件清单、TDD 任务与验收门禁（获批后执行）

### 9.1 新增 / 修改文件一览

| 操作 | 文件路径 | 责任 |
|---|---|---|
| Create | `app/android/app/src/main/kotlin/com/lemonsleet/minusic/RhythmBandFilter.kt` | 纯 JVM（不引用 `android.*` 类）：4 个 RBJ biquad、hop 分帧能量、PCM 16/24/32int/32float 字节解码函数、sqrt 压缩量化（可直接 JVM 单测） |
| Create | `app/android/app/src/main/kotlin/com/lemonsleet/minusic/RhythmBridge.kt` | `local_music/rhythm` 通道、`MediaExtractor`/`MediaCodec` 解码循环、`THREAD_PRIORITY_LOWEST` + 25× pacing、requestId 取消与 60s 看门狗、`finally` 释放、切主线程回包 |
| Modify | `app/android/app/src/main/kotlin/com/lemonsleet/minusic/MainActivity.kt` | 仅 `configureFlutterEngine` 注册 `local_music/rhythm` 与现有 `onDestroy`（`:279–291`）内加 `rhythmBridge.dispose()` |
| Create | `app/lib/features/player/rhythm/rhythm_models.dart` | `RhythmBandData`、`RhythmCurve` 与版本化二进制编解码纯函数 |
| Create | `app/lib/features/player/rhythm/rhythm_analyzer.dart` | 对数频通量、自相关 BPM（lag 33..92）、单调置信度、梳齿相位 `t0` + 峰值拾取 |
| Create | `app/lib/features/player/rhythm/rhythm_cache.dart` | 可注入 `directoryProvider` 的缓存读写、原子 rename、300 首 LRU |
| Create | `app/lib/features/player/rhythm/native_rhythm_source.dart` | `RhythmTrackAnalyzer` 接口与 `NativeRhythmTrackAnalyzer`（MethodChannel 封装，异常归一化） |
| Create | `app/lib/features/player/rhythm/rhythm_controller.dart` | `RhythmSignalSource` / `RhythmFrameView` / `HolographicRhythmMode` / `RhythmController` / `rhythmControllerProvider`（含位置区间跨过低延迟事件、epoch 重置、模拟鼓机、异常静默回退） |
| Modify | `app/lib/features/player/ui/holographic_charging_ring.dart` | 新增 3 个可选参数、Timer 内 `readFrame` 驱动 `_virtualTime` 相位积分与波纹槽更新、`paint()` 内局部乘式调制 uniform 与写入 5 个波纹 vec4 uniform（不覆写基础 painter 字段） |
| Modify | `app/shaders/holographic_charging_ring.frag` | 新增 `u_waveAges01/23`、`u_waveAmps01/23`、`u_rhythmFlags` uniform；`u_rhythmFlags.x` 分支下在 `evalField` 内算零 `exp` 有理波峰高度与精确 `dHdr` 链式叠加（乘 `M` 环带遮罩） |
| Modify | `app/lib/features/player/ui/player_page.dart` | 仅在 `:351` `HolographicChargingRing` 追加 `rhythm: ref.watch(rhythmControllerProvider)` 与 `rhythmMode`（controller 生命周期由 provider 管理） |
| Modify | `app/lib/features/player/ui/debug/holographic_ring_demo_page.dart` | 面板新增三态律动胶囊、90/128/160 BPM 模拟源、真歌曲线预览、`rhythmAmount` 与 `latencyOffsetMs` 滑杆（用 `app/lib/ui/` 组件） |
| Modify | `docs/release/LICENSES.md` | 登记 `just_waveform` MIT 代码片段借鉴版权说明 |
| Create (测试) | `app/test/features/player/rhythm/rhythm_analyzer_test.dart` | 合成 90/120/160 BPM kick + hi-hat 干扰测试 BPM 精度与 `beatsMs` 误差；弱节奏噪声低置信回退测试 |
| Create (测试) | `app/test/features/player/rhythm/rhythm_models_cache_test.dart` | 二进制序列化往返一致、坏头拒绝、LRU 上限逻辑（注入临时 `Directory`） |
| Create (测试) | `app/test/features/player/rhythm/rhythm_controller_test.dart` | 时钟插值连续性；`waveEpoch` 在 seek/切歌自增且 seek 帧不吐旧鼓点；**暂停期间 `newBeats` 恒为空**；模拟 160 BPM 源 3 秒产生约 8 拍且间隔 375ms±40ms；过期结果不覆盖新歌；通道抛 `MissingPluginException` 时不向外抛错 |
| Modify (测试) | `app/test/features/player/ui/holographic_charging_ring_test.dart` | 仅追加新用例（不删改既有断言）：`rhythm: null` 与 `rhythmAmount: 0` 输出与基准一致；律动开启下 30 FPS 预算仍 ~30 次/秒；`beatWave` 下渲染非空且内孔干净 |
| Create (测试) | `app/android/app/src/test/kotlin/com/lemonsleet/minusic/RhythmBandFilterTest.kt` | 纯 JVM 测试：16/24/32int/32float PCM 解码数值与符号扩展；80Hz vs 6500Hz 在 b0/b3 能量分离；hop 帧数精确 |

> **存量测试保护声明**：目标是不改动 `app/test/features/shell/app_shell_test.dart` 的任何既有断言（依赖 §7.2 的三重异常兜底防线）；若确有测试环境差异需要 override，仅允许在测试 ProviderScope overrides 中注入 fake 并在报告中列出，绝不弱化断言。

### 9.2 分阶段 TDD 任务与验证命令

获批后按以下 5 个自含任务顺序推进（每个任务先写失败测试 → 实跑确认失败 → 最小实现 → 实跑通过）：

1. **Task 1：原生滤波/PCM 解码函数与通道**
   - 先写 `RhythmBandFilterTest.kt`，跑 `cd app/android; ./gradlew.bat :app:testDebugUnitTest --tests "*RhythmBandFilterTest*"`（配 JDK 21 `JAVA_HOME`）确认红灯 → 实现 `RhythmBandFilter.kt` → 转绿。
   - 实现 `RhythmBridge.kt` 并接入 `MainActivity.kt`（含 `onDestroy` 释放）。
2. **Task 2：纯 Dart 曲线算法、模型与缓存**
   - 先写 `rhythm_analyzer_test.dart` 与 `rhythm_models_cache_test.dart`（120 BPM 合成脉冲 + hi-hat 毛刺，断言 BPM 在 `120 ± 1.0`、前 8 个 `beatsMs` 与合成时刻误差 `< 30ms`）→ `flutter test test/features/player/rhythm/ --concurrency=1` 红灯 → 实现模型/算法/缓存 → 转绿。
3. **Task 3：`RhythmController` 与 provider**
   - 先写 `rhythm_controller_test.dart`（fake analyzer；重点验证 pause 时 `newBeats` 恒空、seek 时 `waveEpoch` 自增且不补发旧波纹、异常通道不抛错）→ 实现 `native_rhythm_source.dart` 与 `rhythm_controller.dart` → 转绿。
4. **Task 4：玻璃环组件与 Shader 双形态**
   - 先扩充 `holographic_charging_ring_test.dart` 失败用例（Fake `RhythmSignalSource` 驱动两模式；断言 30 FPS 预算、`rhythm: null` 既有 painter 字段断言不变）→ 修改 `.frag` 与 `.dart` → 跑玻璃环 + `app_shell_test.dart` 通过。
5. **Task 5：播放页/Demo 集成、许可证文档与全量门禁 + 真机实测**
   - 修改 `player_page.dart`、Demo 面板、`docs/release/LICENSES.md`；按 D6 保持不 commit/push（除非主人本次明确批准 commit）。
   - **全部门禁在精确最终源码上实跑 exit 0**（沿用已验证的 `E:\deepseek-harness\work-workspace\.tools\flutter-3.50.4` 与 `jdk-21`、`GRADLE_USER_HOME`）：
     1. `dart format` 改动文件后跑 `dart format --output=none --set-exit-if-changed lib test`（0 changed）
     2. `flutter analyze --no-pub`（No issues found）
     3. 全量 `flutter test --concurrency=4 --reporter compact`（既有 720 项 + 新增测试全部通过）
     4. Kotlin 原生单测 `./gradlew.bat :app:testDebugUnitTest`（BUILD SUCCESSFUL）
     5. `flutter build apk --release --android-project-arg=minusic.keyProperties=E:/deepseek-harness/work-workspace/local-music-player/app/android/key.properties`（带 pub 构建保证插件注册表正常；正式证书签名 `8b819e97…69ce`、默认包名 `com.lemonsleet.minusic`；核验合并 Manifest 权限集合与 D7 一致且无 `RECORD_AUDIO`）
     6. `python scripts/validate_design.py`（PASSED）
   - **真机验证（只装隔离包 `com.lemonsleet.minusic.ringdemo`，加 `--android-project-arg=ringDemoApplicationIdSuffix=ringdemo`；正式包 `com.lemonsleet.minusic` 不动）**：
     - Demo 里切换 `smoothTempo` 与 `beatWave` 两形态，用 90/128/160 BPM 模拟源分别抓两帧验证波纹按对应频率推进/逐拍外扩；抓真机截图与语义 XML。
     - 完整播放器隔离包：分别验证 MediaStore `content://` 曲目与 SAF 曲目，确认首次后台预分析在**零权限弹窗、零麦克风权限**下完成并产生律动；点环 `media_session` `PLAYING(3) ↔ PAUSED(2)` 正常；拖动进度条（seek）后 `waveEpoch` 触发清波并在 0.5 秒内对上节拍、不爆发连波；关闭播放页回列表再进入，确认缓存已写盘直接秒开律动。
     - **120 秒温控复测**（同亮度、同 USB 充电、先熄屏冷却 3 分钟）：分别在 `smoothTempo` 和 `beatWave` 纯净视图跑 120 秒并记录电池/GPU/CPU CSV（并把首次预分析阶段的瞬时温度也单列一段观察）。目标：稳态 GPU **≤48°C**（对比 D7 基准 45.5°C 温升 ≤2.5°C，绝不回到 60°C 区间），电池温升 **≤0.8°C**。不达标先排查功耗源头，不达标不报可实装。
     - 证据归档到 `docs/qa/evidence/` 下节奏专项目录并附 `README.md` SHA-256 清单与验证报告 `docs/qa/reports/2026-12-31-holographic-ring-rhythm-sync.md`，同步 `STATUS.md` / `HANDOFF.md` / `INDEX.md`。

---

## 10. 风险、例外与待维护者拍板项

### 10.1 如实告知的风险与例外

1. **BPM/鼓点识别定位**：本方案用 4 频段能量起音 + 自相关 + 梳齿相位 + 峰值拾取（轻量、零模型、省电），对流行、电子、摇滚、嘻哈、R&B 等鼓组清晰的歌曲效果好；对无明确鼓点的古典、纯氛围、人声清唱会进入低置信度回退态（慢速均匀玻璃流，不硬凑鼓点波纹）。
2. **首次播放未缓存歌曲的分析窗口**：为杜绝 CPU/IO 抢播放导致发热与卡顿，首次后台预分析采用 25× 实时限速平滑解码，一首 3 分钟歌约需 **7 秒左右**跑完（不是 1 秒瞬间解完）。期间环保持正常玻璃流动，完成后平滑切入律动；之后重播读 20KB 缓存秒开。退出播放页不会打断这一次已开始的分析（它会低优先级跑完写缓存），连续切歌才取消前一首。加密 `.kgg` 打不开则安静退回普通玻璃环。
3. **声画延迟**：蓝牙音箱/耳机输出缓冲延迟因设备而异。组件与 Demo 预留 `latencyOffsetMs`（正值画面提前、负值画面延后，默认 0ms，Demo 提供 `-150..+150ms` 滑杆），试听定准后可回填默认常量。
4. **温控是否达标以实测为准**：离线预分析只在每首新歌首次出现后的几秒跑一次；最终能否长期边听边跑不发热，以 §9 的 120 秒真机温控实测数据为准，达标才交付。
5. **Git 边界**：延续 D6 默认不 commit / push；若要提交分支或推远端需主人明确发话。

### 10.2 请主人拍板的 5 个小项（均有明确推荐值，回一句“按推荐来”即可全按推荐执行）

- **Q1（技术路线）**：
  - 推荐：**C 路线——不新增任何 `pubspec` 第三方依赖**，在自有 Kotlin 桥里借鉴 `just_waveform`（MIT）解码循环 + 4 频段能量提取 + 纯 Dart BPM/鼓点算法（附 MIT 署名与 `LICENSES.md` 登记）。
  - 备选：A 路线硬引 `just_waveform`（接受临时文件拷贝与不可取消缺陷，**不推荐**）。
- **Q2（节拍模型定位）**：
  - 推荐：用 4 频段能量起音 + 自相关 + 梳齿相位 + 峰值拾取（纯 Dart 自研），低置信度曲目自动退回温和慢波，不引 FFmpeg/TFLite 或 GPL 库。
- **Q3（正式播放页默认形态）**：
  - 推荐：正式播放页默认 **`smoothTempo`（BPM 平滑变速 + 低频呼吸）**（最耐看、不晕）；`beatWave`（每声鼓点一圈波纹）在 Demo 一键切换深度体验。若你更想让正式播放页默认用 `beatWave` 或默认关闭律动，也可一句话指定。
- **Q4（提交策略）**：
  - 推荐：延续 D6，实施与真机验证完成后代码留在工作区给你先验收，暂不 `git commit` / `git push`。
- **Q5（控制器生命周期与后台预分析策略）**：
  - 推荐：`RhythmController` 挂 `rhythmControllerProvider`（App 会话级单例），首次打开播放页即初始化；关播放页后当前这首已在跑的限速预分析继续低优先级跑完写缓存（方便下次秒开），切歌立即取消上一首；25× 限速解码防抢 I/O 与防发热突刺。
