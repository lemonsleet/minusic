---
id: SPEC-2026-12-31-HOLO-RING-OPENSOURCE-PKG
title: 开源 Flutter 插件包 holographic_ring（光学玻璃环 + 免麦克风离线节拍律动）与 minusic 外部接入方案
status: approved
owner: 项目维护者
version: 1.0.0
updated: 2026-12-31
supersedes: docs/superpowers/specs/2026-12-31-holographic-ring-rhythm-sync-design.md
tags: [design, open-source, flutter-plugin, shader, beat-detection, offline, no-mic-permission, handoff]
---

# 开源插件包 `holographic_ring` 设计与跨会话施工交接方案（交给指定独立会话实施）

> **状态与授权边界（实施者开工前必读）**：
> - 本文 `status: approved` 表示**维护者已于 2026-12-31 批准本方案的设计与实施内容**，并明确决定：**由维护者另开的独立 agent 会话按本文实施本开源插件包；原会话（`lead`）不实施本包**。
> - **本文是一份写给零会话上下文实施者的完整自包含施工交接文档**：不依赖任何口头历史，包含实测环境路径、基线源码 SHA-256、精确目录与接口签名、已验证的算法参数、TDD 任务与测试断言、跨会话防冲突协议、真机温控与权限门禁、发布前合规清单。
> - **授权分级硬红线（高于一切默认规则）**：
>   - ✅ 允许：在本文指定的独立目录创建开源包、写代码/测试/文档、本地运行 `flutter create` / `pub get` / `analyze` / `test` / `gradlew testDebugUnitTest`、按本文第二阶段接入 minusic 并在隔离包 `com.lemonsleet.minusic.ringdemo` 上安装测试。
>   - ⛔ **未经维护者当次明确指令，严禁**：
>     - 创建任何 GitHub 远端仓库（公开或私有）、执行 `git push`、执行 `dart pub publish`（正式发 pub.dev）；
>     - 合并 `main`、打 git tag、改写 git 历史（`reset --hard` / `rebase` / `filter-branch`）、在 minusic worktree 执行 `git clean` / `git checkout -- .` / `git stash`（禁止破坏原会话基线分支与工作区状态！）；
>     - 覆盖安装或卸载维护者的正式包 **`com.lemonsleet.minusic`**（只准安装隔离包 `com.lemonsleet.minusic.ringdemo`）；
>     - 申请或使用 `android.permission.RECORD_AUDIO`（麦克风权限），或使用系统 `Visualizer`、`AudioRecord`、FFmpeg 二进制、GPL 许可证代码。
>   - **本地 `git commit`**：开源包在独立新目录内可在本地 `git init` 并做本地 commit 以保存阶段成果；**不 push**。minusic 仓库侧的 D7 玻璃环代码基线已由原会话按维护者指令在本地提交为 **`ac7d3bb`**（`ac7d3bb9639e17f1b6063c5884978f3094a92447`，分支 `feat/player-hyperos-charging-ring`，**未 push**）；阶段二接入推荐从该提交（或分支最新本地提交）**另建独立 worktree/分支**施工，除本地 commit 外任何 push 仍需维护者当次明确同意。

---

## 0. 跨会话隔离与硬件占用协议（防止两个 agent 会话互相踩踏）

当前同时存在两个工作流：
- **会话 A（原 `lead` 会话，负责玻璃环本体）**：工作区在 `E:\deepseek-harness\work-workspace\local-music-player-hyperos-ring`，分支 `feat/player-hyperos-charging-ring`。已验证 D7 温控与去文字的玻璃环代码**已本地 commit（代码提交 `ac7d3bb`，未 push；工作区干净）**。下方 SHA-256 与该 commit 中的文件逐字节一致：

| 文件（位于上述 minusic worktree 内） | 字节数 / 行数 | 当前 SHA-256（大写） |
|---|---|---|
| `app/lib/features/player/ui/holographic_charging_ring.dart` | 24896 B / 711 行 | `6D3C27E85C824C8B789BD3E96336754EBBF3DE990DA523582866AD78EB8CA252` |
| `app/shaders/holographic_charging_ring.frag` | 17104 B / 425 行 | `E2FE844559C52696F1066B3C044FB9AD7155BB8E260AB1586D52DA3C80BC76D4` |
| `app/test/features/player/ui/holographic_charging_ring_test.dart` | 8247 B / 226 行 | `E67260ACD636B678DAD26087D109CD333B3C25186CF83F401AE90F9436BC0ED6` |
| `app/test/features/player/ui/holographic_charging_ring_render_test.dart` | 7011 B / 208 行 | `52E593C823C2CBF49413C78C07D7738CE9FF89CA2703D2285CC643EF03EF87BD` |
| `app/lib/features/player/ui/debug/holographic_demo_backgrounds.dart` | 纯 Dart 测试背景绘制器（仅 import `dart:math`/`dart:ui`/`material.dart`，零业务依赖，可原样复用进包 `example/`） | 复制时保留原文件不动 |

- **会话 B（你——读本文档的执行会话，负责开源插件包）**：分两阶段施工，严格遵守下列隔离规则：
  1. **阶段一（开源包独立开发，完全不写 minusic 仓库任何文件）**：在独立新目录 **`E:\deepseek-harness\work-workspace\holographic_ring`**（与 minusic worktree 平级，互不包含）创建包。只从上述路径**只读复制**玻璃环 `.dart` 与 `.frag` 作为起点（复制后先核对 SHA-256 与上表一致，再开始改造；若不一致说明原会话又更新了文件，以最新文件为准并在交付报告注明新 SHA-256）。此阶段**不碰 `local-music-player-hyperos-ring` 下的任何代码文件**。
  2. **阶段二（minusic 外部包接入）**：只有阶段一包门禁全绿后才开始。为避免和会话 A 同时改同一文件：
     - 接入前先在 minusic worktree 执行只读 `git status --short` 并记录到施工报告；只修改本文 §11 列出的 minusic 文件，且只准逐处精确 `edit`/`apply_patch`（**绝不用全文件覆盖方式重写 `player_page.dart`、`app_shell_test.dart` 或 `pubspec.yaml`**）。
     - 若发现会话 A 正在同一时间写 `player_page.dart` 或 `pubspec.yaml`（如文件在 60 秒内仍在变动或锁冲突），暂停接入并报告维护者协调，不要强行覆盖。
  3. **手机真机互斥协议（小米 `2201122C` 只有一台）**：
     - 任何真机操作（安装 APK、`am force-stop`、熄屏、跑温控 soak）前，先检查锁文件 **`E:\deepseek-harness\work-workspace\.device-zeus.lock`**：
       - 若锁文件存在且内容里的时间戳距今 **< 45 分钟**，且不是自己本轮写入的 token，说明另一会话正在跑真机长测/温控测试，**等待或先做 PC 端门禁**，不得 `adb install` / `am force-stop` 打断别人。
       - 自己需要独占真机时创建该文件，内容写一行：`token=<包路径或会话标识> started=<ISO8601>`；真机测试全部结束（包括后台定时任务）后**立即删除自己写入的该锁文件**（删除前核对路径与内容确实是自己的 token）。
     - 小米安装弹窗（`com.miui.securitycenter/.permcenter.install.AdbInstallActivity`）由脚本读取「继续安装/同意」按钮坐标自动点击通过；若自动点击失败，**停下来告诉维护者**，不要绕过，也不要重装到正式包。

---

## 1. 产品定位、开源宣传口径与使用场景

### 1.1 定位（维护者已定：纯玻璃环 + 随节拍律动功能合并成一个开源包）
开源一个 MIT License 的 Flutter 插件包 `holographic_ring`（包名已于 2026-12-31 13:26 与 13:33 两次查询 pub.dev 官方 API 确认返回 **HTTP 404 未注册**；正式实施 `pub get` / 发布前再查一次）：
- 提供一颗高质感折射/色散/虹彩/星点光学玻璃环 Widget（基于 Flutter Impeller RuntimeEffect GLSL `.frag` 单 pass 渲染，内置静态降级绘制器兜底）；
- 内置**免麦克风权限**的离线节拍分析（Android 系统 `MediaExtractor + MediaCodec` 低优先级限速解码 → 4 频段能量包络 → 纯 Dart BPM 与逐拍鼓点时间戳算法 → 本地磁盘缓存）；
- 支持两种运行时直接切换的律动形态（`HolographicRhythmMode`）：
  1. `smoothTempo`（默认推荐）：波动推进频率随整体节奏/BPM 平滑变速 + 低频鼓点驱动光效强度平滑呼吸（相位积分防跳变）；
  2. `beatWave`：每一声鼓点直接向外发射一圈向外扩散的玻璃波纹。

### 1.2 宣传口径红线（维护者已知悉并同意，不要写「全球首个 / first」）
- **禁止在 README、pubspec `description`、发布公告里写未经证实的「全球首个 / world first」**。已核实存在的公开先例：
  - `aubio`（https://github.com/aubio/aubio ，GPL-3.0）与 `BTrack`（https://github.com/adamstark/BTrack ，GPL-3.0）早已支持离线逐拍跟踪；
  - Web 端 `web-audio-beat-detector`（https://github.com/chrisguttandin/web-audio-beat-detector ，683 stars）与 `off-by-some/music-viz`（https://github.com/off-by-some/music-viz ，已做频谱通量 kick 检测驱动圆形扩散可视化）；
  - Flutter 开源播放器 `Losses/rune`（https://github.com/Losses/rune ，MPL-2.0，1043 stars）内置节拍跟踪驱动 `FragmentProgram` GLSL 场景（见 PR #325：https://github.com/Losses/rune/pull/325 ）。
- **采用可验证的差异化硬指标宣传（直接写进 `pubspec.yaml` 的 `description` 与 `README.md` 首段）**：
  - 中文核心卖点（「四无两有」）：**无麦克风权限（不申请 `RECORD_AUDIO`、不用 `Visualizer`）、无 FFmpeg 二进制打包、无 GPL 许可证传染、无播放期双路实时解码开销；有本地缓存的整曲逐拍时间轴、有 BPM 变速呼吸 / 逐拍鼓点波纹双模式 GLSL 玻璃光学环**。
  - `pubspec.yaml` 英文 `description` 建议文案（约 170 字符，符合 pub.dev 60–180 字符建议区间）：
    `A glass ring widget with mic-free offline beat analysis: cached per-beat timelines, content:// decoding, and BPM flow or beat-ripple modes.`
    （字符数约 149，实施时核对在 60–180 字符内）

### 1.3 三层解耦（决定使用场景宽度的关键）
1. **视觉层（纯 Dart + GLSL，全平台可编译）**：`HolographicRing` Widget 不 import `dart:io`、不 import 平台插件类。可脱离节拍源单独当玻璃装饰环用（`rhythm: null`）。
2. **节拍源抽象层（纯 Dart）**：`RhythmSignalSource` 接口 + 三个实现：
   - `OfflineRhythmSource`：调插件离线分析 + 磁盘缓存（Android 原生开箱即用；其他平台未实现原生解码时安静回退）；
   - `TimelineRhythmSource`：外部直接传入 `beatsMs` 列表（或固定 `bpm`）+ `bass` 包络（可选），别人用 Python `librosa` 离线导出的 `beats.json` 也能驱动；
   - `SyntheticRhythmSource`：内置固定 BPM 模拟鼓机（任何平台开箱即跑 Demo 与测试）。
3. **播放器适配层（不放进包 `dependencies`）**：**包不依赖 `just_audio`**（避免与使用者播放器版本冲突）。`RhythmController` 只接收 `uri` 和 `updatePositionMs(...)` 回调。`just_audio` 仅放进 `example/pubspec.yaml` 与包 `dev_dependencies`（或 example 自带依赖）用于演示怎么接；README 给出 `just_audio` 和通用 `Stream<Duration>` 播放位置的两段接入示例。

---

## 2. 实测开发环境（全部在本机验证过，直接用下列路径）

| 工具/配置 | 实测可用值（PowerShell 设置环境变量用） |
|---|---|
| Flutter SDK | `E:\deepseek-harness\work-workspace\.tools\flutter-3.50.4`（Flutter `3.50.4` / Dart `3.14.4`）。将 `E:\deepseek-harness\work-workspace\.tools\flutter-3.50.4\bin` 加到 `$env:Path` 最前 |
| JDK | `E:\deepseek-harness\work-workspace\.tools\jdk-21`（设 `$env:JAVA_HOME` 为该路径） |
| Gradle 用户目录 | `E:\deepseek-harness\work-workspace\.tools\gradle-upgrade-home`（设 `$env:GRADLE_USER_HOME` 为该路径，与 minusic 保持一致，避免重新下 Gradle 发行版） |
| Android SDK | `C:\Users\cried\AppData\Local\Android\sdk`（设 `$env:ANDROID_HOME` 与 `$env:ANDROID_SDK_ROOT` 为该路径） |
| ADB | `C:\Users\cried\AppData\Local\Android\Sdk\platform-tools\adb.exe`（注意这里是大写 `Sdk` 的 platform-tools，也存在；统一用此绝对路径调用即可） |
| AGP / Kotlin | 本机 `flutter create --template=plugin --platforms=android`（Flutter 3.50.4）生成的插件模板实测为 **AGP `9.3.1`**、Kotlin Gradle Plugin **`2.4.20`**、`compileSdk = 36`、`minSdk = 24`、`JavaVersion.VERSION_17` / `jvmTarget = JVM_17`，与 minusic（AGP `9.3.1` / Kotlin `2.4.20` / compileSdk `37` / minSdk `26`）完全同代兼容 |
| 插件通道方式 | Flutter 3.50.4 插件模板**默认带 Pigeon**（`pigeon: ^29.0.1` dev 依赖、`plugin_platform_interface: ^2.0.2`），生成 `HolographicRingPluginApi` 接口与 `Messages.g.kt`。可直接沿用模板默认的 Pigeon 类型安全通道（推荐，比手写字符串 MethodChannel 更稳） |
| 参考探针归档 | `E:\deepseek-harness\_archive\2026-12-31-ring-rhythm-lib-research\hr_plugin_probe` 存有本机实测生成的完整模板（含 `pubspec.yaml`、`android/build.gradle.kts`、`Messages.g.kt` 与 `HolographicRingPlugin.kt`），可直接查看参考 |
| minusic release 签名 | keyProperties 路径：`E:/deepseek-harness/work-workspace/local-music-player/app/android/key.properties`（已实测 release 签名证书 SHA-256 为 `8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce`，证书 DN `CN=minusic, OU=Mobile, O=lemonsleet`） |
| minusic worktree 路径 | `E:\deepseek-harness\work-workspace\local-music-player-hyperos-ring`（app 代码在其 `app/` 子目录） |
| 测试真机 | 小米 12 Pro `2201122C`（`zeus`），Android 15（API 35，`AQ3A.250226.002`），override `1080×2400`、density `420`，Impeller 后端 logcat 实测为 `Using the Impeller rendering backend (Vulkan)`（Adreno 730） |

### 2.1 包放置位置与初始化命令（阶段一）

包目录固定为：**`E:\deepseek-harness\work-workspace\holographic_ring`**（不要建在 minusic 的 `app/` 目录里面）。

```powershell
$env:Path = 'E:\deepseek-harness\work-workspace\.tools\flutter-3.50.4\bin;' + $env:Path
$env:JAVA_HOME = 'E:\deepseek-harness\work-workspace\.tools\jdk-21'
$env:GRADLE_USER_HOME = 'E:\deepseek-harness\work-workspace\.tools\gradle-upgrade-home'
$env:ANDROID_HOME = 'C:\Users\cried\AppData\Local\Android\sdk'
$env:ANDROID_SDK_ROOT = $env:ANDROID_HOME

Set-Location 'E:\deepseek-harness\work-workspace'
flutter create --template=plugin --platforms=android --project-name holographic_ring --org com.lemonsleet E:\deepseek-harness\work-workspace\holographic_ring
Set-Location 'E:\deepseek-harness\work-workspace\holographic_ring'
git init   # 本地独立 git 仓（不添加 remote、不 push）
```

- 初始化后立即在本地做一次 `git add -A && git commit -m "chore: initial flutter plugin scaffold for holographic_ring"`（这是包自己独立新仓的初始模板提交，与 minusic 的 D6 不冲突；若维护者另有交代从其交代）。
- `pubspec.yaml` 修改要求：
  - `version: 0.1.0`（首发不用 `1.0.0`，给接口留社区反馈余地）；
  - `description` 用上文英文推荐文案；
  - `homepage: https://github.com/lemonsleet/holographic_ring`、`repository: https://github.com/lemonsleet/holographic_ring`（**这是拟建仓库的目标地址，写入 pubspec 前先提醒维护者后续建同名仓库；本地联调阶段不影响**）；
  - `environment`: `sdk: '>=3.9.0 <4.0.0'`（或 `^3.9.0`，确保覆盖 Dart 3.14.4；不要用低于模板默认 API 依赖的约束）、`flutter: '>=3.27.0'`（项目 D7 用到了 `FilterQuality`、`UniformVec4Slot` 等 API，用 `>=3.27.0` 稳妥；本机 Flutter 3.50.4 满足）；
  - `dependencies` 只保留 `flutter`（sdk）、`plugin_platform_interface: ^2.0.2`、`path_provider: ^2.1.0`（已实测 minusic 用 `^2.1.7`，MIT License）。**不要加 `just_audio`、`fftea`、`ffmpeg_kit`、`record`、`permission_handler`**。
  - `dev_dependencies` 保留 `flutter_test`（sdk）、`flutter_lints`（或 `lints`）、`pigeon: ^29.0.1`，另加 `just_audio: ^0.10.6` **仅限 example 使用的话放 `example/pubspec.yaml`**（放包根 `dev_dependencies` 也可以用于测试适配器，但 example 独立声明更清晰——建议放 `example/pubspec.yaml`）。
  - `flutter` 段新增：
    ```yaml
    shaders:
      - shaders/holographic_ring.frag
    ```
    保留模板生成的 `plugin: platforms: android: package: com.lemonsleet.holographic_ring, pluginClass: HolographicRingPlugin`（**只声明 `android`**，不虚假声明 ios/macos/windows/linux 原生解码插件平台）。
  - `android/build.gradle.kts`：保持模板 `namespace = "com.lemonsleet.holographic_ring"`、`compileSdk = 36`（不要写 37，避免使用者机器没装 API 37 平台导致编译失败）；`defaultConfig { minSdk = 26 }`（`MediaFormat.KEY_PCM_ENCODING` API 24 可用，26 与 minusic 对齐最省心）；保留 `testOptions.unitTests.all { it.useJUnitPlatform() }` 和 `testImplementation("org.jetbrains.kotlin:kotlin-test")`（模板已配好 JUnit5 单测环境）。

---

## 3. 包目录结构与文件职责（阶段一目标结构）

```text
E:\deepseek-harness\work-workspace\holographic_ring\
├─ pubspec.yaml
├─ LICENSE                                  # MIT，Copyright (c) 2026 lemonsleet
├─ NOTICE                                   # 存放 just_waveform MIT 版权归属声明（见 §8）
├─ README.md                                # 中英简介、动图、平台矩阵、快速上手、just_audio/外部时间线示例、限制与许可
├─ CHANGELOG.md                             # 0.1.0 首版变更记录
├─ analysis_options.yaml                    # 包含 flutter_lints
├─ pigeons/
│  └─ messages.dart                         # Pigeon 定义（见 §4.2），生成 Dart 与 Kotlin 通道代码
├─ lib/
│  ├─ holographic_ring.dart                 # 库入口：export 公共 API（UI 组件 + 节奏模型/控制器/枚举），不 export 私有实现
│  └─ src/
│     ├─ ui/
│     │  ├─ holographic_ring.dart           # HolographicRing StatefulWidget（复制自基线 holographic_charging_ring.dart 改名改造）
│     │  └─ holographic_ring_painter.dart   # 若基线文件内 HolographicRingPainter 与 Widget 在同一文件，可保留同文件或拆分（保持职责单一；不要求强拆）
│     ├─ rhythm/
│     │  ├─ rhythm_models.dart              # RhythmCurve、RhythmFrameView、RhythmSignalSource、HolographicRhythmMode、RhythmBandData
│     │  ├─ rhythm_analyzer.dart            # 纯 Dart 频通量/自相关 BPM/梳齿相位/峰值拾取（不依赖 Flutter 插件）
│     │  ├─ rhythm_cache.dart               # 可注入 directoryProvider 的二进制缓存与 300 首 LRU
│     │  ├─ rhythm_platform_api.dart        # 纯 Dart 抽象接口 RhythmPlatformApi + 默认 Pigeon 实现（便于单测注入 fake，零 MissingPluginException）
│     │  └─ rhythm_controller.dart          # RhythmController（实现 RhythmSignalSource）+ Offline/Timeline/Synthetic 源封装
│     └─ platform/
│        └─ messages.g.dart                 # Pigeon 生成文件（或按 pigeon 配置放在 lib/src/platform/）
├─ shaders/
│  └─ holographic_ring.frag                 # 从基线 .frag 复制并改造双模式律动
├─ android/
│  ├─ build.gradle.kts
│  └─ src/
│     ├─ main/kotlin/com/lemonsleet/holographic_ring/
│     │  ├─ HolographicRingPlugin.kt        # 模板插件类：继承 FlutterPlugin, HolographicRingPluginApi，管理取消与线程池释放
│     │  ├─ RhythmBandFilter.kt             # 纯 JVM（不引用 android.*）：4 biquad、hop 分帧能量、PCM 16/24/32int/32float 解码与压缩量化
│     │  ├─ RhythmDecoder.kt                # MediaExtractor + MediaCodec 解码 + 25× pacing + 取消/看门狗 + ContentResolver 文件尺寸查询
│     │  └─ messages.g.kt                   # Pigeon 生成
│     └─ test/kotlin/com/lemonsleet/holographic_ring/
│        └─ RhythmBandFilterTest.kt         # JVM 单测（android.jar 用 Robolectric 或纯 JVM 测试——见下方注意）
└─ example/
   ├─ pubspec.yaml                          # example 独立依赖：holographic_ring (path: ../)、just_audio: ^0.10.6（演示接真实播放器）
   ├─ lib/main.dart                         # 可直接运行的官方演示：双模式切换、BPM 模拟源滑杆、真歌选择（MediaStore）、律动深浅与延迟滑杆
   ├─ lib/demo_backgrounds.dart             # 从 minusic holographic_demo_backgrounds.dart 复制（纯绘图无业务依赖）
   └─ pubspec.yaml 中 android/app/src/main/AndroidManifest.xml 声明 READ_MEDIA_AUDIO（Android 13+）与 READ_EXTERNAL_STORAGE（maxSdkVersion 32）——注意：权限声明只在 example App 上，插件自身 android/src/main/AndroidManifest.xml 必须保持 0 权限！
```

> **Kotlin 单测注意事项（避免踩 JUnit5 + Android API 桩坑）**：
> - 模板生成的 `HolographicRingPluginTest.kt` 在 `unitTests.isIncludeAndroidResources = true` + JUnit5 `useJUnitPlatform()` 下默认能跑（可先在包初始化后跑一次 `cd example/android; ./gradlew.bat :holographic_ring:testDebugUnitTest` 验证模板自带测试基线是否通过；若 Gradle 子项目名不是 `:holographic_ring`，用 `./gradlew.bat projects` 查看包含的包名再跑）。
> - 纯 JVM 的 `RhythmBandFilter.kt` **不要引用任何 `android.*` 类**（包括 `android.util.Log`、`android.media.AudioFormat`——在 `RhythmBandFilter.kt` 里把 PCM 编码常量定义为纯 Int 常量：`const val PCM_16BIT = 2, PCM_FLOAT = 4, PCM_24BIT = 3, PCM_32BIT = 1`，数值与 Android `AudioFormat` 常量对齐：`ENCODING_PCM_16BIT=2`, `ENCODING_PCM_24BIT=3`, `ENCODING_PCM_FLOAT=4`, `ENCODING_PCM_32BIT=1`），这样单测在没有模拟器/Robolectric 的普通 JVM 下也能直接运行，绝不会报 `Method ... not mocked`。

---

## 4. 插件通道与原生解码桥（标准 `FlutterPlugin` 自动注册，不改宿主 `MainActivity`）

### 4.1 自动注册机制（与私有方案的硬性区别）
- 必须实现 `FlutterPlugin` 接口的 `onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding)` / `onDetachedFromEngine(binding)`，在 attach 时用 `binding.applicationContext`（上下文句柄）与 `binding.binaryMessenger` 建立通道，在 detach 时取消全部正在运行的解码任务、关闭 `ExecutorService`、清理 `Context` 引用。
- **使用者不需要改自己 App 的 `MainActivity`**。包自身的 `android/src/main/AndroidManifest.xml` **不声明任何 `<uses-permission>`**（模板生成默认就是空权限，保持为空）。

### 4.2 Pigeon 消息契约（`pigeons/messages.dart`）

运行 `dart run pigeon --input pigeons/messages.dart` 生成（在 `pigeons/messages.dart` 顶部用 `@ConfigurePigeon(PigeonOptions(...))` 指定 `dartOut: 'lib/src/platform/messages.g.dart'`、`kotlinOut: 'android/src/main/kotlin/com/lemonsleet/holographic_ring/Messages.g.kt'`、`kotlinOptions: KotlinOptions(package: 'com.lemonsleet.holographic_ring')`，确保生成的文件名与 `Messages.g.kt` 或模板原有文件不重复冲突——**若新生成的文件名与模板的 `Messages.g.kt` 不同，删除模板自带未用的 `Messages.g.kt` 并把插件类里 `HolographicRingPluginApi` 对齐到新接口名**）。

接口定义建议：
```dart
// pigeons/messages.dart（示意，按 Pigeon v29 语法写）
class BandExtractRequest {
  BandExtractRequest({required this.requestId, required this.uri});
  String requestId;
  String uri;
}

class BandExtractResult {
  BandExtractResult({
    required this.durationMs,
    required this.frameRateHz,
    required this.bands,      // Uint8List：每帧 4 字节 [b0,b1,b2,b3]
    required this.sizeBytes,  // 尽力获取，取不到为 0
    required this.mtimeMs,    // 尽力获取，取不到为 0
  });
  int durationMs;
  int frameRateHz;
  Uint8List bands;
  int sizeBytes;
  int mtimeMs;
}

@HostApi()
abstract class HolographicRingPluginApi {
  @async
  BandExtractResult extractBands(BandExtractRequest request);

  @async
  void cancelExtract(String requestId);
}
```
- Pigeon 会把 Dart `Uint8List` 映射为 Kotlin `ByteArray`（类型安全，已避免 Base64）。
- 错误通过抛异常返回（Kotlin 侧抛自定义异常并在 Pigeon 生成的 bridge 中映射为 `FlutterError`——注意模板 Pigeon 生成的异常封装类是 `FlutterError(code, message, details)`，可直接 `throw FlutterError("cancelled", "cancelled", null)`，具体以 Pigeon v29 生成类名为准，实施时读一眼生成的 `messages.g.kt` 中错误类定义）；Dart 侧捕获后按 `code` 分支处理：`cancelled` 静默忽略，其余错误视为不可离线分析并触发回退。

### 4.3 原生解码实现（`RhythmDecoder.kt` + `RhythmBandFilter.kt`）

- **并发与取消**：
  - `HolographicRingPlugin` 持有 `Executors.newSingleThreadExecutor()`（单线程串行队列，最多只有一首在分析）+ `ConcurrentHashMap.newKeySet<String>()` 存 `cancelled` 请求 ID。
  - `extractBands` 在 Executor 中异步执行，工作线程 `android.os.Process.setThreadPriority(android.os.Process.THREAD_PRIORITY_LOWEST)`（nice 19），完成后切主线程（`Handler(Looper.getMainLooper()).post`）回调 Pigeon 的 result callback。Pigeon 的 `@async` HostApi 在 Kotlin 接口里签名是 `fun extractBands(request: BandExtractRequest, callback: (Result<BandExtractResult>) -> Unit)`（以生成代码为准）。
  - `cancelExtract(requestId)` 把 `requestId` 放进 `cancelled` 集合并立即在 `callback(Result.success(Unit))` 返回。
- **URI 与文件信息**：`extractor.setDataSource(appContext, Uri.parse(request.uri), emptyMap<String, String>())`（直接支持 `content://` MediaStore 与已授权 SAF URI）。用 `appContext.contentResolver.query(uri, arrayOf(OpenableColumns.SIZE), null, null, null)` 尽力取 `sizeBytes`（包 try/catch，失败为 0）；`mtimeMs` 尝试查询 `MediaStore.Audio.Media.DATE_MODIFIED` 或返回 0（用 `uri` 字符串哈希 + `sizeBytes` + `durationMs` 兜底指纹足够识别常见文件替换）。
- **25× 实时限速平滑解码（防 CPU 突刺发热、防抢 ExoPlayer I/O）**：
  - 维护 `decodedAudioUs` 与起始墙钟 `startWallUs`（`SystemClock.elapsedRealtimeNanos() / 1000`）；每次处理完一批 PCM 后计算目标耗时 `targetUs = (decodedAudioUs / 25.0).toLong()`，若实际已耗时 `< targetUs`，执行 `Thread.sleep(sleepMs, sleepNs)` 补足差值。一首 180 秒的歌约 **7.2 秒**均匀跑完，不抢播放线程与磁盘带宽。
- **PCM 位宽兼容（严禁硬编码 `asShortBuffer()`）**：
  - 按输出 `MediaFormat.getInteger(MediaFormat.KEY_PCM_ENCODING, AudioFormat.ENCODING_PCM_16BIT)` 分支：
    - `ENCODING_PCM_FLOAT`（=4）：4 字节 little-endian float，直接 clamp 到 `[-1,1]`；
    - `ENCODING_PCM_16BIT`（=2）：`short`（2 字节）`/ 32768.0`；
    - `ENCODING_PCM_24BIT`（=3）：每样本 3 字节小端组装 24 位整数（符号扩展：若第 3 字节最高位为 1 则最高字节填 `0xFF`）后右移 8 位换算 `/32768.0`（或 `/8388608.0`）；
    - `ENCODING_PCM_32BIT`（=1）：4 字节 int `/ 2147483648.0`（注意该常量=2^31）；
    - 其他编码抛异常返回 `decode_failed`（不硬读错位）。
  - 多声道交错按 `sampleIndex` 跨 `channelCount` 取均值合成单声道。遇到 `MediaCodec.INFO_OUTPUT_FORMAT_CHANGED` 更新采样率/声道数和 biquad 系数。
- **循环与资源释放**：参照 `just_waveform` MIT 解码循环（署名见 §8）使用 `dequeueInputBuffer`/`dequeueOutputBuffer`。每步检查取消标志与 60 秒墙钟看门狗。`MediaCodec` 和 `MediaExtractor` 在 `finally` 中分别 `try { ... } catch` 安全 `release()`。
- **4 个 RBJ biquad 带通 + 帧量化**：
  - 频带参数：`b0` = 80Hz (`Q=1.2`，kick 核心)、`b1` = 180Hz (`Q=1.0`，低频贝斯)、`b2` = 900Hz (`Q=0.8`，军鼓)、`b3` = 6500Hz (`Q=1.0`，hi-hat)。
  - 每 10ms 一帧：`hopSamples = sampleRate / 100`（余数跨输出 buffer 累加，不每 buffer 清零重算 hop 计数）。
  - 每帧累计 4 频带 `meanSquare` 到全曲 `FloatArray`（帧索引 = 已完成的 hop 序号，保证 10ms 网格全局时间对齐）；解码结束后计算全曲非零帧功率的 **95 分位数 `refPower`**（全曲口径，不用前 20 秒），每帧字节值 = `(sqrt(power / refPower).coerceIn(0.0, 1.5) / 1.5 * 255).roundToInt()`（先 sqrt 能量转幅度压缩再量化，保护弱信号量化精度）。输出 `Uint8List`（长度 = `frameCount * 4`）。

---

## 5. 纯 Dart 节奏曲线算法、缓存与控制器（包核心逻辑层）

### 5.1 `RhythmSignalSource` 与复用快照视图（`rhythm_models.dart`）

组件每帧只调用一次 `readFrame()`，返回同一个复用视图引用（调用方禁止跨帧修改，实现内原地更新字段，不 new 对象）：
```dart
enum HolographicRhythmMode { smoothTempo, beatWave }

abstract interface class RhythmSignalSource {
  RhythmFrameView readFrame();
}

class RhythmFrameView {
  double flowRate = 1.0;      // 平滑后的波动速率倍率（范围约 0.6..1.9）
  double bass = 0.0;         // 平滑低频能量 0..1
  double beatEnvelope = 0.0; // 平滑鼓点呼吸包络 0..1（attack 25ms / release 320ms）
  int waveEpoch = 0;         // 切歌或 seek >120ms 时自增；组件据此清空在途波纹槽
  final List<double> newBeats = <double>[]; // 本帧跨过的鼓点力度（0.5..1.0），每帧开头清空重写
}
```

### 5.2 离线曲线算法（`rhythm_analyzer.dart`，纯 Dart）

- 频带字节 `byte / 255.0` 得 `E_b`，对数能量 `L_b = ln(1 + 20*E_b)`，起音通量：
  `flux[i] = 2.4*max(0, ΔL0) + 1.2*max(0, ΔL1) + 0.6*max(0, ΔL2) + 0.2*max(0, ΔL3)`，再去局部均值（±0.4s 窗口）。
- **BPM 自相关**：帧率 100Hz，`BPM = 6000 / lagFrames`。搜索范围 BPM 65..180 对应 **`lag = 33..92` 帧**（严禁写成 8..92）。加柔和周期先验（中心 120 BPM，σ = 0.35 log2 octave）防八度错误，70..160 BPM 甜区取主峰并抛物线插值得小数 lag → `bpm = 6000.0 / lagRefined`。
- **置信度（单调正向，值越大越可信）**：
  - `peakNorm` = 主峰原始归一化自相关值（0..1）；
  - `second` = 与主峰 lag 相距 `±12%` 之外且不在 `0.5x`/`2x` 八度邻域内的最强次峰（无则 0）；`distinct = (1 - second / max(bestAc, 1e-6)).clamp(0, 1)`；
  - `tempoConfidence = (0.6 * peakNorm + 0.4 * distinct).clamp(0.0, 1.0)`。`< 0.35` 判为弱节奏曲目，不强行 BPM 变速，`flowRate` 保持 0.85–1.0 微浮动，波纹只响应少量强起音。
- **网格相位 `t0` 与逐拍 `beatsMs`**（自相关只给周期不给起点，必须算相位）：
  - `T_frames = 6000.0 / bpm`（120 BPM 时 50 帧），相位 `p` 从 `0` 到 `T_frames` 步进 0.5 帧计算梳齿得分 `comb(p) = Σ_k fluxInterpolated(p + k*T_frames)`，取最大者得 `t0Ms = pBest * 10.0`。
  - 每个预测拍点 `tPred = t0Ms + k * T_ms`（`T_ms = 60000 / bpm`）：在 `[tPred - 0.30*T_ms, tPred + 0.30*T_ms]` 窗口内找最大 `flux` 峰（需超过局部 ±0.45s 均值 `1.35` 倍且下限 >0.06；无达标峰则该拍留空不造假波）。
  - 去抖最小间隔 `refractoryMs = 0.35 * T_ms`（数学保证：相邻窗口内两峰最小距离 `0.40*T_ms > 0.35*T_ms`，180 BPM 快歌也不会误删合法相邻拍）。
  - 输出升序 `beatsMs: Int32List` 与 `beatStrengths: Uint8List`（0.5..1.0 映射为 0..255 存字节），`bass` 取 `b0` 频带 3 帧滑动平均的 `Uint8List`。

### 5.3 二进制缓存（`rhythm_cache.dart`）

- 构造函数：`RhythmCache({Future<Directory> Function()? directoryProvider})`，默认 `() async => getApplicationSupportDirectory()`（来自 `path_provider`）。缓存子目录 `<supportDir>/holographic_ring_cache/`。
- 文件名：`<sha256_or_safeHashOf(trackKey)>.v1.bin`（包对外 API 用 `trackKey` 字符串作键，调用方传 `track.id` 或 uri；文件内部计算安全短哈希避免任意字符串路径穿越，例如 FNV-1a 64 位 hex 两次拼接 16hex+16hex）。
- 头部包含：魔数 `'HR01'`、格式版本 1、`durationMs`、指纹（`uri` 哈希 + `sizeBytes` + `mtimeMs` + `durationMs` 混合）、`frameRateHz = 100`、`bpm`、`tempoConfidence`。
- 数据体：`bass` `Uint8List` + `beatsMs` 差分 varint + `beatStrengths` 字节（3 分钟歌约 20KB）。
- 原子写：先写 `.tmp` 再 `rename`；损坏文件视为 miss。按最后修改时间 LRU 保留最多 **300** 个缓存文件。

### 5.4 `RhythmController` 与外部调用接口（`rhythm_controller.dart`）

**调用方直接持有/调用它即可使用节奏功能，无需任何设置开关：**
```dart
enum RhythmSourceKind { none, offline, timeline, synthetic }

class RhythmController implements RhythmSignalSource {
  RhythmController({
    RhythmPlatformApi? platformApi,   // 默认 Pigeon 实现；单测注入 fake（返回合成 bands 或 null）
    RhythmCache? cache,               // 测试注入临时目录 cache
    bool Function()? isPlatformSupported, // 默认 Platform.isAndroid（在底层封装，不在 UI 文件里 import dart:io）
  });

  // 只读状态（供 UI 文本显示；轮询或变化监听由调用方决定，组件 paint 路径绝不触发 notify）
  bool get isReady;
  bool get isAnalyzing;
  double get estimatedBpm;
  double get tempoConfidence;

  /// 声画延迟偏移（毫秒）：正值 = 提前查询曲线（画面提前触发），负值 = 延后查询曲线。
  double latencyOffsetMs = 0.0;

  /// 离线分析模式：指定音频文件路径或 content:// URI 与曲目键。
  /// 同 trackKey+uri 重复调用为幂等空操作；切歌自动 cancel 上一个未完成 requestId。
  Future<void> loadOfflineTrack({
    required String trackKey,
    required String uri,
    int durationMs = 0,
  });

  /// 外部时间线模式：直接喂 BPM（固定节奏）或逐拍毫秒时间戳 + 可选 bass 包络（0..1 按 10ms 或自定义 hop）。
  void useTimeline({
    double? bpm,
    List<int>? beatTimesMs,
    List<double>? bassEnvelope,
    int envelopeHopMs = 10,
  });

  /// 模拟鼓机模式（Demo 默认用）：纯本地固定 BPM 生成鼓点脉冲与 bass 包络，不访问平台通道。
  void useSynthetic({required double bpm});

  /// 清空当前源，回到静止/匀速中性状态。
  void clear();

  /// 外部播放器周期调用（建议 100~250ms 一次即可，内部插值平滑）。绝不 notifyListeners、绝不 setState。
  void updatePosition(
    Duration position, {
    required bool isPlaying,
    double playbackRate = 1.0,
  });

  /// 组件 Timer tick 调用（实现 RhythmSignalSource）：
  /// 内部推算插值位置 queryPos = mediaPos + latencyOffsetMs，
  /// 仅将 (lastQueryPos, queryPos] 区间内跨过且 !isPlaying==false 的鼓点放入 newBeats。
  /// 暂停时 queryPos 不动 -> newBeats 恒为空，绝不积累到恢复时连发。
  @override
  RhythmFrameView readFrame();

  void dispose(); // 幂等；取消未完成平台请求并标记 disposed，所有回调检查 disposed
}
```

**防错细节（必须全部写进单测）**：
1. 时钟插值：每次 `updatePosition` 记录 `(anchorPosMs, anchorWallUs, isPlaying, rate)`；当前媒体位置 = `isPlaying ? anchorPosMs + elapsedWallMs * rate : anchorPosMs`。
2. Seek 判定：新 `updatePosition` 到来时 `|incomingPos - predictedPos| > 120ms` → 判为 seek，更新锚点后把 `_lastQueryPosMs` 直接设为新 `queryPosMs`（不在该帧吐出跳点间的大量鼓点），并 `_waveEpoch++`。偏差 `<=120ms` 仅重锚不清空。
3. 切歌（`loadOfflineTrack` 的 `trackKey+uri` 改变）：先 `unawaited(platformApi.cancelExtract(oldRequestId).catchError(...))`，再发新分析；所有分析 Future 放在同一个 async 函数 `try { ... } on Object { ... }` 中捕获（含平台未注册异常、Pigeon 抛错、磁盘 IO 错），完成后检查 `requestId == _activeRequestId && !_disposed` 才写入当前曲线；任何过期结果直接丢弃，绝不覆盖新歌；切歌同样 `_waveEpoch++` 清空旧波纹。
4. 曲线未就绪（`isReady == false`）且非模拟/时间线模式时，`readFrame()` 返回 `flowRate = 1.0, bass = 0, beatEnvelope = 0, newBeats = []`（但 `waveEpoch` 仍正常透传，保证切歌清波信号不丢）。

---

## 6. 玻璃环组件与 Shader 改造（严格守住 D7 省电与画质成果）

### 6.1 迁移基线并做以下机械调整

1. 把 minusic 基线 `app/lib/features/player/ui/holographic_charging_ring.dart` 复制为包 `lib/src/ui/holographic_ring.dart`：
   - 类名 `HolographicChargingRing` → **`HolographicRing`**（保留原构造函数参数名不变，只是类名去掉 `Charging` 更通用；`typedef` 或别名不需要额外暴露）；key 常量改为 `const holographicRingKey = Key('holographic-ring');` 与 `const holographicRingPaintKey = Key('holographic-ring-paint');`（组件内部 `visual` 改用 `holographicRingKey`）。
   - **去掉顶层 `dart:io` 依赖**：基线文件第 1–5 行有 `import 'dart:io';` 和第 33 行的 `decodeRingImageFromFile(String path, ...)` 用了 `File(path)`。**把这个顶层 `decodeRingImageFromFile` 函数从包的 UI 组件文件里移到 `lib/src/rhythm/image_decode_io.dart`（一个单独显式用 `dart:io` 的可选工具库，库入口 `holographic_ring.dart` 默认不 export 它，或单独通过 `package:holographic_ring/io_image.dart` 导出）**——保证主 UI 文件和 `holographic_ring.dart` 主入口在 Web/桌面端 import 编译零 `dart:io` 障碍。minusic 里的 `player_page.dart` 若调用该函数，第二阶段改为从包的该可选导出引入（见 §11）。
   - Shader asset key（**最关键硬坑，已查本机 `flutter_tools/lib/src/asset.dart` `_resolveAsset` 与 `sky_engine/lib/ui/painting.dart` 源码证实**）：
     - 包内 `shaders/holographic_ring.frag` 声明在包自己的 `pubspec.yaml` 的 `flutter: shaders:` 下后，打进宿主的 bundle key 是 **`packages/holographic_ring/shaders/holographic_ring.frag`**；
     - `ui.FragmentProgram.fromAsset` 原样按字符串查表，不自动补前缀。
     - 因此包内加载代码必须改为：
       ```dart
       ui.FragmentProgram.fromAsset('packages/holographic_ring/shaders/holographic_ring.frag')
       ```
       注意：**测试环境（`flutter_tester`）加载外部包 shader 也是这个带 `packages/holographic_ring/` 前缀的 key**——阶段一拷贝测试进包内后，先跑一次基线测试验证包内 shader 在 `flutter test` 下能真正初始化 `FragmentProgram`（基线测试里本身有用例验证真 Shader 初始化并离屏渲染非空像素，若包内 asset key 写错该用例会失败或走 fallback，务必检查 painter 的 `_shader != null` 而非只看没报错！）。

### 6.2 `HolographicRing` 新增 3 个可选参数

在基线构造函数参数表末尾追加（既有参数及默认值完全不变，`rhythm == null` 时输出与基线 D7 **完全一致**）：
```dart
this.rhythm,                              // RhythmSignalSource?，默认 null
this.rhythmMode = HolographicRhythmMode.smoothTempo,
this.rhythmAmount = 1.0,                  // double，0..1 律动深浅
```

### 6.3 Timer tick 与 `paint()` 职责（对齐基线真实代码结构）

基线事实（已逐行核实）：
- `_frameTimer`（`Timer.periodic` 按 `targetFrameRate` 默认 30 FPS）每 tick 只做 `_virtualTime += dt * animationSpeed`、赋给 `_ringPainter.time`、`_syncBackgroundMapping()`、`_framePulse.emitFrame()`。
- **所有 uniform 都在 `HolographicRingPainter.paint()` 内写**（`b.intensity.set(intensity)`、`b.refraction.set(refractionStrength)`、`b.glow.set(glowStrength)` 等），驻波系数 `wa` 在 `paint()` 里从局部变量 `waveAmp` 计算 `a2c..b5s` 写进 `u_wobA/u_wobB`（没有单独的 `u_waveAmp` uniform）。
- 所以挂点必须按下面做（否则 Timer 写的 uniform 会被 `paint()` 用未调制值覆盖）：
  1. **Timer tick 内**：
     - 若 `widget.rhythm != null && widget.rhythmAmount > 0`：调一次 `final view = widget.rhythm!.readFrame()`，把 `(view.flowRate, view.bass, view.beatEnvelope, view.waveEpoch, view.newBeats)` 存到 `_ringPainter` 的**新增独立字段**（`rhythmFlowRate` 等，默认 `1.0/0/0`），同时更新组件本地的在途波纹槽（`beatWave` 用，见 §6.5）。
     - `_virtualTime` 积分：
       - `smoothTempo` 模式：`_virtualTime += dt * widget.animationSpeed.clamp(0.0, 8.0) * _lerp(1.0, _lastFlowRate, widget.rhythmAmount)`（**相位积分**，绝不拿可变倍率去乘总时间 `t`）。
       - `beatWave` 模式：基底波纹流用平缓速率 `_virtualTime += dt * widget.animationSpeed.clamp(0.0, 8.0) * _lerp(1.0, 0.65, widget.rhythmAmount)`；在途鼓点波纹槽的 `age` 按真实秒数 `age += dt` 推进（水波传播速度稳定，不随歌曲 BPM 忽快忽慢）。
     - `widget.rhythm == null` 或 `widget.rhythmAmount == 0` 时：原 `_virtualTime += dt * widget.animationSpeed.clamp(0.0, 8.0)` 代码一字不动，`_ringPainter` 的新节律调制字段全保持中性值（`bass=0, beatEnv=0, flowRate=1`），并每帧把 `ampEff` 清零。
  2. **`paint()` 内写 uniform 时乘倍率（不覆写 painter 基础字段本身）**：
     - `b.intensity.set(intensity * (1.0 + widgetRhythmAmount * (0.12 * rhythmBass + 0.10 * rhythmBeatEnv)))`；
     - `b.refraction.set(refractionStrength * (1.0 + widgetRhythmAmount * 0.08 * rhythmBass))`；
     - `b.glow.set(glowStrength * (1.0 + widgetRhythmAmount * 0.14 * rhythmBeatEnv))`；
     - 局部 `final wa = waveAmp * (1.0 + widgetRhythmAmount * 0.15 * rhythmBass);`（只改局部变量 `wa`，**不改 `painter.waveAmp` 字段**，既有测试对 painter 字段精确相等的断言继续通过）；
     - 当 `rhythmBass = 0, rhythmBeatEnv = 0` 时，上述倍率全部为精确 `1.0`，写进 uniform 的值与基线逐位一致。
  - `paint()` 中还给 painter 增加回调或直接在 `paint()` 读最新在途波纹 uniform（因为波纹槽状态也只在 Timer tick 更新并存到 painter 的预分配数组里，`paint()` 读它们写 uniform 即可；注意确保 `paint()` 里不调用 `readFrame()`，否则外部非 Timer 重绘会额外推进平滑状态）。

### 6.4 `smoothTempo` 包络来源（`RhythmController.readFrame` 内部）

`RhythmController` 内部根据当前 `queryPos` 计算平滑包络：
- `bass`：从缓存 `bass` 包络按插值位置线性插值取值，再做一阶低通（τ≈80ms），范围 0..1。
- `beatEnvelope`：以最近一个已跨过鼓点时间 `tBeat` 计算 `dtBeat = queryPosMs - tBeat`：若 `dtBeat < 0` 则为 0；`dtBeat` 在 `0..40ms` 为上升段 `smoothstep(0, 40, dtBeat)`，超过 40ms 后乘 `exp(-(dtBeat - 40) / 110.0)`（阻尼释放约 320ms 视觉余韵），力度乘该拍 `beatStrengths`（0.5..1.0）。禁止硬阶跃到 1 立刻跳 0 造成闪烁。

### 6.5 `beatWave` 8 槽波纹与 GLSL 解析梯度挂点（已核实坐标与变量名）

1. **Dart 侧状态**：组件 State 持有预分配 `Float64List(8)` `_waveAges` 与 `Float64List(8)` `_waveEffectiveAmps`（另有 `_waveBaseAmps` 记录原始力度），写指针 `_waveWriteIndex`。
   - 每帧 Timer tick：先检查 `view.waveEpoch != _lastSeenWaveEpoch` → 若是，全部槽 `ampEff = 0` 并更新 `_lastSeenWaveEpoch`（切歌/seek 瞬间清旧波）。
   - 将 `view.newBeats` 逐个写入环形槽：`age = 0, baseAmp = strength`。
   - 对非空槽：`age += dt`；`fade = smoothstep(0, 0.045, age) * exp(-age * 3.2)`；`ampEff = baseAmp * fade * widget.rhythmAmount`；若 `0.136 + age * 0.38 > 0.47` 或 `fade < 0.01` 则 `ampEff = 0`（槽位空闲）。
   - **fade 已在 Dart 乘进 `ampEff`，传给 Shader 的 `u_waveAmps` 就是最终幅度，GLSL 里绝不再乘第二次 fade**。
2. **新增 uniform（在 `_RingShaderBindings` 初始化时获取并缓存 5 个 `UniformVec4Slot`）**：
   - `u_waveAges01` = `(age0, age1, age2, age3)`
   - `u_waveAmps01` = `(ampEff0, ampEff1, ampEff2, ampEff3)`
   - `u_waveAges23` = `(age4, age5, age6, age7)`
   - `u_waveAmps23` = `(ampEff4, ampEff5, ampEff6, ampEff7)`
   - `u_rhythmFlags` = `(beatWaveModeActive ? 1.0 : 0.0, 0.0, 0.0, 0.0)`（`beatWaveModeActive` = `widget.rhythm != null && widget.rhythmAmount > 0 && widget.rhythmMode == HolographicRhythmMode.beatWave`）。
3. **GLSL 坐标与融合位置（严格按基线 `.frag` 变量名）**：
   - `.frag` 中 `renderRing` 有 `vec2 p = (fragPx - u_ringCenter) / u_ringScale; float r = length(p);`，硬边界 `r >= 0.440` 和 `r < 0.132` 直接返回背景色；`evalField` 内 `r` 已是同一归一化坐标，`innerM = smoothstep(0.145,0.245)`、`outerM = 1 - smoothstep(0.355,0.438)`，`M = innerM * outerM`，`dM_drr` 已算好，最后梯度 `grad = (dHdr * er) + ((dHdth / r) * et)`（`grad` 是 `vec2`，**不存在 `gradR` 变量**）。
   - 因此波纹前端 `front = 0.136 + age * 0.38` **直接使用归一化 `r` 空间，绝不再乘 `u_ringScale`**（乘像素尺度会飞出屏幕）：
     - `age=0` 时从 `r=0.136`（内孔外沿 `0.132` 之外）出现，约 `0.80s` 扩散到 `0.44` 外沿，`>0.440` 区域被 `renderRing` 原边界自然裁成背景，内孔与外圈背景零改动、零接缝。
   - 在 `evalField` 中（已有 `M` 与 `dM_drr` 的作用域内）增加：
     ```glsl
     float waveH = 0.0;
     float waveDhdr = 0.0;
     if (u_rhythmFlags.x > 0.5) {
       for (int i = 0; i < 8; i++) {
         float age = (i < 4)
             ? ((i == 0) ? u_waveAges01.x : ((i == 1) ? u_waveAges01.y : ((i == 2) ? u_waveAges01.z : u_waveAges01.w)))
             : ((i == 4) ? u_waveAges23.x : ((i == 5) ? u_waveAges23.y : ((i == 6) ? u_waveAges23.z : u_waveAges23.w)));
         float amp = (i < 4)
             ? ((i == 0) ? u_waveAmps01.x : ((i == 1) ? u_waveAmps01.y : ((i == 2) ? u_waveAmps01.z : u_waveAmps01.w)))
             : ((i == 4) ? u_waveAmps23.x : ((i == 5) ? u_waveAmps23.y : ((i == 6) ? u_waveAmps23.z : u_waveAmps23.w)));
         if (amp <= 0.001) continue;
         float front = 0.136 + age * 0.38;
         float width = 0.018 + 0.022 * min(age, 1.0);
         float q = (r - front) / width;
         float bell = 1.0 / (1.0 + 3.0 * q * q);
         waveH += bell * amp;
         waveDhdr += (-bell * bell * (6.0 * q / width)) * amp;
       }
     }
     float Hw = M * waveH;
     float dHw_dr = dM_drr * waveH + M * waveDhdr;
     ```
     然后把原有 `H` 与 `dHdr` 计算改为叠加 `H += 0.55 * Hw; dHdr += 0.55 * dHw_dr;`（注意保持原有 `dHdth` 公式里的 `M` 与 `dM_drr` 逻辑自洽：`dHdth` 对径向独立波纹 `d/dθ = 0`，不用改！因为 `waveH` 只依赖 `r`，所以方位角导数 `dHdth` 原样正确，链式法则精确闭合），`grad = (dHdr * er) + ((dHdth / r) * et)` 保持原句不动。
   - 光晕微光：波纹环带内给光效一个极克制的冷色增量（如 `glow` 累加 `min(waveH * 0.06, 0.08) * u_intro` 级别的上限保护），保持玻璃清透，最终仍走现有 `1.0 - exp(-c)` 色调映射，**绝不出现死白闪屏**。
   - **零额外 draw pass、零 GLSL 循环内 `exp`**（循环内只有 1 次除法 + 乘加；`u_rhythmFlags.x == 0` 时整段跳过，非律动模式与 D7 像素完全一致）。

---

## 7. 包 `example/` 演示 App（独立体验入口，不依赖 minusic）

`example/lib/main.dart` 做成一个开箱即跑的高颜值演示（遵守简洁克制 UI，不用 minusic 私有 token）：
- 主页中央大号 `HolographicRing`（复用从 minusic 复制进 `example/lib/demo_backgrounds.dart` 的 5 种测试纹理背景，或用 `pageGradientBlend` 背景模式 + 一张渐变纹理）。
- 控制面板（放在底部卡片，支持「隐藏面板」纯净预览，双击恢复）：
  1. 律动源：`模拟鼓机` / `固定时间线(BPM)` / `本地真歌` 切换；
  2. 律动模式三态胶囊：`关闭`（`rhythm: null`）/ `变速呼吸`（`smoothTempo`）/ `鼓点波纹`（`beatWave`），默认 `变速呼吸`；
  3. 模拟 BPM 滑杆 `60..180`（默认 120）；
  4. `rhythmAmount` 滑杆 `0.0..1.5`（默认 1.0）；
  5. `latencyOffsetMs` 滑杆 `-150..+150ms`（步长 10，默认 0；标签写「声画偏移：正值提前 / 负值延后」）；
  6. 真歌演示：点击「选一首本机音乐」→ 请求 `READ_MEDIA_AUDIO`（Android 13+）或 `READ_EXTERNAL_STORAGE`（≤API 32，**权限只加在 `example/android/app/src/main/AndroidManifest.xml`**），用 `just_audio`（`example/pubspec.yaml` 依赖 `just_audio: ^0.10.6`）播放选中歌曲，`AudioPlayer.positionStream` / 播放状态流回调 `rhythmController.updatePosition(pos, isPlaying: playing)`，调 `rhythmController.loadOfflineTrack(trackKey: songId, uri: contentUri, durationMs: ms)`。
  7. 状态行实时显示：`BPM xx.x · 置信度 xx% · 状态 就绪/分析中/回退` + 光栅 p50 ms（参考 minusic Demo 的 `SchedulerBinding.instance.addTimingsCallback` 做法）。
- `example` 本身 `minSdk` 设 26；构建演示 APK 验证编译与运行（`example/android/app/build.gradle.kts` 设 `applicationId = "com.lemonsleet.holographic_ring_example"`）。

---

## 8. 许可证、版权署名与开源合规（必须原样执行）

1. **包根 `LICENSE`**：标准 MIT License 全文，首行 `MIT License`，版权行：
   `Copyright (c) 2026 lemonsleet`
2. **`NOTICE` 文件与源码注释**：
   - 由于 `RhythmDecoder.kt` 的 `MediaExtractor/MediaCodec` 循环结构借鉴了 `just_waveform`（Ryan Heise，MIT License），在 `RhythmDecoder.kt` 文件头注释和包根 `NOTICE` 中放入以下声明（符合 MIT 要求保留版权声明的义务）：
     ```text
     Portions of the MediaExtractor/MediaCodec decoding loop structure are adapted
     from just_waveform (https://github.com/ryanheise/just_waveform),
     licensed under the MIT License:

     MIT License

     Copyright (c) 2021 Ryan Heise and the project contributors

     Permission is hereby granted, free of charge, to any person obtaining a copy
     of this software and associated documentation files (the "Software"), to deal
     in the Software without restriction, including without limitation the rights
     to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
     copies of the Software, and to permit persons to whom the Software is
     furnished to do so, subject to the following conditions:

     The above copyright notice and this permission notice shall be included in all
     copies or substantial portions of the Software.

     THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
     IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
     FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
     AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
     LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
     OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
     SOFTWARE.
     ```
3. **零传染依赖核对**：
   - 包 `dependencies` 只含 `flutter`（BSD-3）、`plugin_platform_interface`（BSD-3，模板自带）、`path_provider`（BSD-3）；无 GPL/LGPL、无 FFmpeg、无 JitPack 外部 Maven 仓库（`android/build.gradle.kts` 里只保留 `google()` 与 `mavenCentral()`，严禁加 `maven { url = uri("https://jitpack.io") }`）。
   - 包插件 `android/src/main/AndroidManifest.xml` **无任何 `<uses-permission>`**，写单测/脚本读取断言其不包含 `RECORD_AUDIO`。
   - 所有公开类/方法/字段写英文或中英双语 `///` dartdoc 注释（目标公开 API dartdoc 覆盖率 ≥ 50%，满足 pub.dev 满分档）。

---

## 9. 阶段一测试计划（TDD，全部在包目录内执行，零宿主耦合）

在包根 `test/` 下新建测试（**先把基线拷贝来的测试适配到包内**，再新增节奏测试）：

### 9.1 视觉组件基线测试迁移
- 把 minusic 的 `holographic_charging_ring_test.dart`（6 项）与 `holographic_charging_ring_render_test.dart`（2 项）复制到包 `test/ui/holographic_ring_test.dart` 与 `test/ui/holographic_ring_render_test.dart`：
  - import 改为 `package:holographic_ring/holographic_ring.dart`；
  - 类名/常量名改为 `HolographicRing` / `holographicRingKey`；
  - 若基线测试里用到了 `decodeRingImageFromFile`，从新位置导入（或改用 `MemoryImage`/`ui.Image` 直接构造测试纹理）；
  - **所有原断言保留**（外圈无缝像素差 <1、内孔无扭曲差 <2、网格折射位移差 >20、30 FPS 限帧测试、暂停冻结、reduced-motion 等），先跑通证明包内 shader key `packages/holographic_ring/shaders/holographic_ring.frag` 在 `flutter_tester` 中真正编译并渲染成功（断言 `painter.hasShader` 或测试内显式验证 `FragmentProgram` 非空且画面非 fallback）。若基线 painter 私有 `_shader` 不可访问，可暴露只读 `bool get debugHasActiveShader` 供测试断言使用，避免「加载失败静默降级导致测试假通过」。

### 9.2 新增 Dart 单测（`test/rhythm/`）
1. `rhythm_analyzer_test.dart`：
   - 合成 90 / 120 / 160 BPM 的 `b0` 脉冲包络（每拍 20ms 上升 + 120ms 指数衰减，`b3` 混入每 1/2 拍的随机 hi-hat 毛刺），断言 `estimatedBpm` 误差 `< 1.5 BPM`，前 8 个 `beatsMs` 与合成时刻误差 `< 30ms`；
   - 纯白噪声/缓慢正弦环境音输入：`tempoConfidence < 0.35`（走弱节奏回退）；
   - 180 BPM 快歌：`beatsMs` 相邻间隔中位数接近 `333ms`（验证 `refractory = 0.35*T_ms` 没有误删相邻拍）。
2. `rhythm_cache_test.dart`：注入 `Directory.systemTemp` 下的唯一子目录作 `directoryProvider`，测试序列化/反序列化往返相等、改 `sizeBytes` 指纹后缓存失效、坏头文件不抛异常视为 miss、301 个条目触发 LRU 淘汰到 ≤300。
3. `rhythm_controller_test.dart`（**用 fake `RhythmPlatformApi` 纯内存测试，绝不触真 Pigeon 通道**）：
   - 时钟插值：`updatePosition(Duration(milliseconds: 1000), isPlaying: true)` 后推进 `fakeAsync` 时间 200ms，`readFrame` 查询位置约 1200ms + `latencyOffsetMs`；
   - **暂停不积累事件**：暂停期间多次 `readFrame()`，`newBeats` 恒空；恢复后不会一次喷出暂停期间错过的鼓点；
   - **Seek 清波不补发**：从 1s 跳变到 40s（偏差 >120ms），当帧 `waveEpoch` 比上一帧 +1 且 `newBeats` 为空，下一帧恢复从 40s 之后的新拍触发；
   - 切歌取消与过期丢弃：song A 分析未完成时 `loadOfflineTrack` song B，fake 让 A 晚于 B 返回结果，断言 `isReady` 与曲线对应的是 song B 而非 A，且 fake `cancelledIds` 包含 A 的 requestId；
   - 通道异常安全：fake `extractBands` 抛 `PlatformException` 与 `MissingPluginException` 时 `setTrack`/`loadOfflineTrack` Future **正常完成不抛异常**，`isReady == false`；
   - `useSynthetic(bpm: 160.0)`：3 秒播放时间内产出 8±0.5 拍（间隔 375ms±40ms）。

### 9.3 原生 Kotlin JVM 单测（`RhythmBandFilterTest.kt`）
放在 `android/src/test/kotlin/com/lemonsleet/holographic_ring/RhythmBandFilterTest.kt`（纯 JVM 类测试，不调用 `android.*` 运行时方法）：
- 验证 PCM 解码纯函数对 16-bit（`0x7FFF` → ≈1.0，`-32768` → -1.0）、24-bit（3 字节小端正负峰值符号扩展正确，不错位）、32-bit int、32-bit float 解码值误差 `< 1e-3`，以及双声道交错均值正确；
- 合成 80Hz 正弦输入 1 秒：`b0` 频段平均能量比 `b3` 高一个数量级以上（比值 > 10）；合成 6500Hz 正弦则 `b3` 显著高于 `b0`；
- 非整数 hopSamples 的余数累加：跑 44100Hz 采样率 100 个 hop 总样本数精确等于 44100（不多不少）。

---

## 10. 阶段一验收门禁（全部实跑 exit 0 才可进入阶段二）

在包目录 `E:\deepseek-harness\work-workspace\holographic_ring`（已配好 §2 环境变量）实跑并保存日志：
1. `dart format lib test example/lib pigeons` → `dart format --output=none --set-exit-if-changed lib test example/lib pigeons`（0 changed）。
2. `flutter analyze`（包含包根与 `example/`，或分别进入两个目录跑 `flutter analyze`，No issues found）。
3. 包根 `flutter test --concurrency=1`（全部通过，含真 shader 离屏渲染测试）。
4. 原生单测：`cd example/android; ./gradlew.bat :holographic_ring:testDebugUnitTest`（若任务路径名不同，以 `./gradlew.bat projects` 实际插件子项目名为准；要求 `BUILD SUCCESSFUL`，无测试 skipped 冒充通过）。
5. 构建 example release/profile APK 验证插件自动打包：
   `cd example; flutter build apk --profile`（不带任何 `MainActivity` 手动注册代码！验证标准 `FlutterPlugin` 机制自动生效）。
6. **真机验证（严守 §0 设备锁协议）**：
   - 装 `example` 包到手机（包名 `com.lemonsleet.holographic_ring_example`，与 `minusic.ringdemo` 和正式 `minusic` 均不冲突）；
   - 实跑「变速呼吸」和「鼓点波纹」两形态各抓 2 张间隔 ~300ms 的截图，验证鼓点波纹确实随时间从环心外扩、变速呼吸速率随 BPM 档位改变（用 Python PIL/numpy 算环带两帧像素差 > 5）；
   - 用 `adb shell uiautomator dump` 验证按钮语义可读、双击可纯净预览；
   - 真歌测试：选一首本机 `content://` 歌曲播放，确认无「允许麦克风」权限弹窗（用 `adb shell dumpsys package com.lemonsleet.holographic_ring_example | grep permission` 核对 App 没有 `RECORD_AUDIO` 权限），观察首次预分析完成后（约 `时长/25` 秒）鼓点波纹节奏与音乐鼓点主观对齐（拍 30–60 秒录屏视频或连续帧像素能量峰值与音频峰值对齐验证）；
   - **温控快测**：在纯 30 FPS `beatWave` 连续跑 120 秒（前先熄屏冷却 3 分钟，屏幕亮度固定），电池温升目标 `≤ 0.8°C`，稳态 GPU 目标 `≤ 48°C`（参考基线：D7 无律动版同机 120s 电池 39.6°C 零变化、GPU 44.8–45.5°C）。
7. 测试结束后删除 `.device-zeus.lock` 锁文件，清理 App 内临时测试文件；调试产生的中间脚本/截图移动到 `E:\deepseek-harness\_archive\2026-12-31-holographic-ring-pkg-dev\`，有验收价值的精选证据放入包仓库 `doc/evidence/` 或 minusic `docs/qa/evidence/2026-12-31-holographic-ring-pkg/`（按维护者归属，附 `README.md` 记录设备型号/系统版本/包版本/生成时间/SHA-256）。

---

## 11. 阶段二：minusic 改为外部引入 `package:holographic_ring`

> 阶段一全部验收通过后再做本阶段。先检查 §0 防冲突协议，并记录 minusic worktree 当前 `git status --short`（原会话未提交 D7 文件必须完整保留）。

### 11.1 `app/pubspec.yaml` 改动（串行精确 edit，勿全文件重写）
在 `dependencies:` 内加入（本地联调先用相对路径）：
```yaml
  holographic_ring:
    path: ../../holographic_ring
```
（校验：`app/pubspec.yaml` 位于 `E:\deepseek-harness\work-workspace\local-music-player-hyperos-ring\app`，`../../holographic_ring` 解析到 `E:\deepseek-harness\work-workspace\holographic_ring`，正确。）
在 `flutter:` 段**删除**基线加的 3 行：
```yaml
  shaders:
    - shaders/holographic_charging_ring.frag
```
保留 `uses-material-design: true` 等原有内容不动。然后跑 `flutter pub get`（首次改动依赖树会更新 `pubspec.lock` 与 `.dart_tool/package_config.json`，正常预期）。
> 未来 GitHub 公开仓与 pub.dev 就绪后（由维护者决定并另行授权），把这 3 行 `path:` 依赖换成 `holographic_ring: ^0.1.0`（pub.dev）或 git tag 依赖即可，届时使用本包的人无需再复制源码。

### 11.2 本地旧组件与 shader 迁移清理（按 AGENTS 不可恢复删除保护规则，一律先归档再移除）
- 需要移除的 minusic 文件（组件已搬进外部包）：
  - `E:\deepseek-harness\work-workspace\local-music-player-hyperos-ring\app\lib\features\player\ui\holographic_charging_ring.dart`
  - `E:\deepseek-harness\work-workspace\local-music-player-hyperos-ring\app\shaders\holographic_charging_ring.frag`
- **不得直接 `Remove-Item` 删除**：先把它们**移动（Move-Item）**归档到 `E:\deepseek-harness\_archive\2026-12-31-holographic-ring-moved-to-pkg\`（保留原相对目录结构），并在施工报告中列出完整绝对路径与 SHA-256 及回退方式（从该归档或从 `holographic_ring` 包反向拷贝还原）。
- 原组件测试文件 `app/test/features/player/ui/holographic_charging_ring_test.dart` 和 `holographic_charging_ring_render_test.dart`：**不要删掉**，把测试保留并改为调用外部包的 `HolographicRing`（作为 minusic 集成冒烟测试，断言点按、生命周期和 key 仍正常），或把其中已在包内重复的单测精简为集成测试——遵守「不删除、不弱化、不注释存量测试断言」原则：保留原有测试场景仅改 import 与类名/key 名指向外部包是最稳妥、零争议的做法！

### 11.3 同步 import 与 API 名称的 6 个文件
原仓 grep 已确认共 6 个文件 import 了旧 `holographic_charging_ring.dart`（加上第 7 个 `debug` 文件见下核对）：
1. `app/lib/features/player/ui/player_page.dart`：`import 'package:minusic/features/player/ui/holographic_charging_ring.dart';` 改为 `import 'package:holographic_ring/holographic_ring.dart';`（若 `decodeRingImageFromFile` 改放到包的 `io` 可选导出，则在此处一并 import `package:holographic_ring/io_image.dart` 或把第 125 行附近的本地解码逻辑原地写在 minusic 侧）。
2. `app/lib/features/player/ui/player_disc_flight.dart`：同样改 import，组件外观类名改 `HolographicRing`。
3. `app/lib/features/player/ui/debug/holographic_ring_demo_page.dart`：改 import 与类名/key 名；**在此 Demo 面板里增加双模式切换胶囊（关闭 / 变速呼吸 / 鼓点波纹）与模拟 BPM 按钮，直接调用 `RhythmController` 接入 `HolographicRing` 的 `rhythm` / `rhythmMode` 参数**（供维护者亲手体验两形态）。
4. `app/test/features/shell/app_shell_test.dart`：只把 import 从旧路径改为 `package:holographic_ring/holographic_ring.dart`，`holographicChargingRingKey` 改为 `holographicRingKey`（或包导出的同名兼容常量）——**所有 `testWidgets(...)` 断言代码一行不动**。
5. `app/test/features/player/ui/holographic_charging_ring_test.dart`：改 import/类名/key 名，保留全部原测试断言。
6. `app/test/features/player/ui/holographic_charging_ring_render_test.dart`：同上。
（注：早期 grep 还显示 `app/lib/main_ring_demo.dart` 若 import 了 `debug/holographic_ring_demo_page.dart` 不需要改路径；若它也直接 import 了组件文件，一并改 import 即可。实施前再跑一次全仓 `grep "holographic_charging_ring"` 确保 0 残留旧 import。）

### 11.4 minusic 接入 `RhythmController`（播放页绑定，代码留在 minusic 侧）
- 在 minusic `app/lib/features/player/rhythm/` 新建一个适配文件 `playback_rhythm_provider.dart`（或放进 `player_providers.dart` 尾部）：
  - 用 `playerUiControllerProvider` 驱动（该 provider 在 `player_providers.dart:111` 定义，`PlayerUiState` 含 `track`（`Track` 有 `id/uri/durationMs`）与 `snapshot`（`positionMs`、`status`，播放中为 `PlaybackStatus.playing`））：
    - 创建 `rhythmControllerProvider = Provider<RhythmController>((ref) { ... })`，内部：
      - `controller` 用默认构造（它内部自动只在 Android 走离线分析；fake 测试可 override）；
      - 初始 `ref.read(playerUiControllerProvider)` 立即同步一次当前 `track` 与 `positionMs/status`（不能漏掉「打开播放页时歌已经在播」的场景）；
      - `ref.listen(playerUiControllerProvider, (prev, next) { ... })`：若 `track?.id` 或 `track?.uri` 变化且非 null → `unawaited(controller.loadOfflineTrack(trackKey: t.id, uri: t.uri, durationMs: t.durationMs ?? next.snapshot.durationMs))`；同时每次回调调用 `controller.updatePosition(Duration(milliseconds: next.snapshot.positionMs), isPlaying: next.snapshot.status == PlaybackStatus.playing)`；
      - `ref.onDispose(() => controller.dispose())`。
  - **`RhythmController` 内部保证不向外抛出任何未捕获异常**（平台未注册、磁盘错、解码错全部静默回退），确保**不修改 `app_shell_test.dart` 的任何 mock 或断言**也能全量通过测试。
- `player_page.dart` 的 `HolographicRing`（原 `HolographicChargingRing`）调用处参数保持原样（`size`、`backgroundImage: _coverImage`、`backgroundMode: pageGradientBlend`、`pageGradientColors`、`pageGradientRect`、`backgroundCoverRect`、`ringScaleFactor: 1.06`、`isAnimating: isPlaying`、`progress`、`semanticsLabel`、`onTap` 一个都不改），**只新增**：
  - `rhythm: ref.watch(rhythmControllerProvider)`
  - `rhythmMode: HolographicRhythmMode.smoothTempo`（正式播放页默认主形态；Demo 可切换体验 `beatWave`）
  - `rhythmAmount: 1.0`
- 原会话 D7 玻璃环组件的 `isAnimating`、`onTap` 切播放/暂停（点环 `media_session` `PAUSED(2) ↔ PLAYING(3)`）、`_discKey` 飞行外观均保持原行为；`vinyl_disc.dart`、`app_shell.dart`、路由文件不改。

### 11.5 阶段二全量门禁（与仓库 AGENTS.md 对齐，全部实跑 exit 0）
环境同 §2（另需 keyProperties 绝对路径供 release 签名）：
1. minusic `app/` 下 `dart format lib test` 后执行 `dart format --output=none --set-exit-if-changed lib test`（0 changed）。
2. `flutter analyze --no-pub`（No issues found）。
3. 全量 `flutter test --concurrency=4 --reporter compact`（D7 基线 720 项 + 迁移测试全部通过；不允许改动或弱化任何存量断言）。
4. minusic 原生 Kotlin 单测：`cd android; ./gradlew.bat :app:testDebugUnitTest`（BUILD SUCCESSFUL——本阶段未给 minusic 加原生代码，验证无回归）。
5. 正式 release 签名构建（**只构建核验签名与权限，绝不安装到正式包**）：
   `flutter build apk --release --android-project-arg=minusic.keyProperties=E:/deepseek-harness/work-workspace/local-music-player/app/android/key.properties`（带 pub 跑，若刚跑完 test 因 GeneratedPluginRegistrant 报错就按规则不带 `--no-pub` 跑）。构建后：
   - 用 `apkanalyzer`（在 `C:\Users\cried\AppData\Local\Android\sdk\cmdline-tools\...\bin\apkanalyzer.bat` 或 Android Studio 的 SDK tools 下，找不到就用 `aapt2 dump permissions` / `aapt dump permissions` 在 `build-tools/<版本>/` 下找）dump APK 权限列表，断言：
     - 无 `android.permission.RECORD_AUDIO`；
     - 合并权限集合与 D7 release APK（修改前先对原 `app-release.apk` 备份并记录权限列表）相比**零新增权限**（因离线解码读的是播放器本就有权访问的 `content://` URI，SAF/MediaStore 权限沿用已有声明）。
   - `apksigner verify --print-certs` 确认证书 SHA-256 仍为 `8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce`。
6. `python scripts/validate_design.py`（在 minusic 仓库根跑，PASSED）。
7. 真机隔离包验证（**严格装 `.ringdemo`，加 `--android-project-arg=ringDemoApplicationIdSuffix=ringdemo`，严守 §0 设备锁协议**）：
   - 构建完整播放器 profile 包：`flutter build apk --profile --android-project-arg=ringDemoApplicationIdSuffix=ringdemo`（构建完整 App 用默认 target `lib/main.dart`），装到 `com.lemonsleet.minusic.ringdemo`；
   - 播放一首 MediaStore 歌曲：验证首次后台预分析约 7 秒完成后玻璃环随节拍律动；选一首 SAF 导入歌曲验证 `content://` 读取分析同样正常；拖动进度条 seek 验证无连波爆发、0.5s 内重对齐；点玻璃环用 `dumpsys media_session` 验证 `PLAYING(3) ↔ PAUSED(2)`；
   - 在 Demo（`.ringdemo` 的 `main_ring_demo.dart` 入口构建 profile 包）验证三种律动切换按钮；
   - 双模式各跑 120 秒温控测试（冷却 3 分钟后，纯净视图 30 FPS，固定亮度），记录 CSV（电池/GPU/CPU 每 10s 采样），目标电池温升 ≤0.8°C、稳态 GPU ≤48°C；
   - 测试后确认 `com.lemonsleet.minusic`（正式包）`versionCode=9` 与 `lastUpdateTime=2026-12-30 16:54:27` **完全没变**，清理手机临时 xml/png、删除 `.device-zeus.lock`。
8. 文档交付与证据归档：
   - 在 minusic `docs/qa/reports/2026-12-31-holographic-ring-pkg.md` 写实施与验证报告（区分「阶段一包门禁」和「阶段二 minusic 集成门禁」的全部真实退出码与日志摘要，附温控 CSV 与证据目录 SHA-256 清单）；
   - 在 minusic `docs/STATUS.md` 和 `docs/HANDOFF.md` 追加一段本次接入结果说明（覆盖原节奏私有方案被本开源包方案取代的说明）；
   - 包仓库内写好 `README.md`（含真实使用代码片段、平台支持矩阵、权限与隐私声明、已知限制：弱节奏曲目回退慢波、加密 `.kgg` 无法解码回退、Android 首发内置离线解码其他平台可喂时间线曲线、MIT 与 `NOTICE` 说明）与 `CHANGELOG.md`；
   - 若 README 需要 GIF：用 `adb shell screenrecord` 录 8–12 秒真机画面（或使用连续 `screencap`），用 FFmpeg（PC 端工具用现有或说明未做）转成 ≤5MB GIF 放到包 `doc/` 暂存（本地联调 README 可先引用相对路径 `doc/demo.gif`，并注明正式发布前换成 GitHub raw URL）。

---

## 12. 给维护者的后续事项（实施会话不要代做）

实施会话完成阶段一与阶段二并报告后，以下动作必须留待维护者明确发话后才执行：
1. **GitHub 建仓与推送**：在 `lemonsleet` 账号下创建公开仓库 `holographic_ring`，添加 remote、push 包代码；把 minusic `pubspec.yaml` 的 `path:` 依赖切为 git tag 依赖或 pub.dev 版本依赖。
2. **pub.dev 发布**：维护者本机运行 `dart pub publish --dry-run` 检查无误后，运行 `dart pub publish`——命令会拉起浏览器 Google OAuth，**必须由维护者本人登录 Google 账号并确认授权**；且 pub.dev 已发布版本内容不可修改，首发 `0.1.0`。
3. **正式包覆盖安装**：将集成后的 release APK 覆盖安装到 `com.lemonsleet.minusic`（保留曲库数据），需维护者单独批准；当前基线 `app/build/app/outputs/flutter-apk/app-release.apk` 是「仅玻璃环、无律动」的 D7 构建产物，不要误当成本次含律动集成包安装。

---

## 13. 风险与已知边界（实施报告与 README 如实写明）

1. **BPM 识别为轻量信号处理非 AI 源分离**：对鼓组清晰的流行/电子/摇滚/嘻哈效果最佳；古典、氛围、清唱等低置信度曲目自动回退慢波，不硬凑鼓点波纹。若真实曲库测试误检率偏高，可在不改变对外 API 的前提下微调阈值参数（保持单测全过），不要为过测试硬编码特定假数据。
2. **首次预分析窗口**：25× 限速解码一首 3 分钟歌约 7.2 秒，期间玻璃环平滑正常流动，就绪后 0.35s 平滑切入律动；退出播放页若 `rhythmControllerProvider` 为非 autoDispose 单例，任务会继续低优先级跑完写缓存，切歌则立即取消。
3. **`.kgg` 等加密私有格式**：系统 `MediaExtractor` 打不开，返回错误码静默回退普通玻璃环，不影响正常播放。
4. **非 Android 平台**：包 `plugin.platforms` 只声明 Android 原生离线解码；核心视觉与 `Timeline`/`Synthetic` 节拍源在其他平台可用，README 如实说明。
