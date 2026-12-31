# 独立代码审查记录与处置说明（2026-12-31）

- 审查方式：1 个独立 `general-purpose` 子代理严格只读审查（未改文件、未跑 git 写操作、未碰手机），覆盖包仓 `ba19220..64187de` 与 minusic 相对 `21f04eb` 的未提交接入 diff。
- 审查结论：`With fixes`（1 Critical / 3 Important / 若干 Minor）。
- 主代理复核后全部用 TDD 红绿验证并在包仓本地提交 `52d66ca`（`fix: harden cache fingerprinting, isolate-safe entry point and request IDs`）。

## 逐项处置

| 审查项 | 级别 | 核实结论 | 处置（commit `52d66ca`） |
|---|---|---|---|
| 主入口传递依赖 `dart:io`/`dart:isolate` 与 64 位整数字面量导致 `flutter build web`（dart2js）编译失败 | Critical | 属实；PC 实测 `flutter build web` 退出码 1（见 `review_web_build_red_before_fix.txt`） | 已修：新增 `cache_store_base.dart` / `cache_store_io.dart` / `cache_store_stub.dart` 与 `rhythm_defaults_io.dart` / `rhythm_defaults_stub.dart`，经 `if (dart.library.io)` 条件导入；IO 平台仍走 `Isolate.run` 与磁盘缓存，非 IO 平台缓存为空实现 stub、离线源默认不支持。`fileNameFor` 与 `uriHash` 改为纯 32 位 FNV-1a 分 16 位肢精确乘法（无 64 位字面量、无 JS 位移截断）。修复后 `flutter build web` 通过（含 Wasm dry run，见 `pkg_web_build_green.txt`）。 |
| 生产读缓存恒传 `sizeBytes: 0, mtimeMs: 0`，size/mtime 校验失效 | Important | 属实 | 已修：Pigeon 新增 `getAudioFileStat(uri)` 返回 `AudioFileStat(sizeBytes, mtimeMs, durationMs)`，Kotlin `RhythmDecoder.statUri` 逐列独立查询（避免部分 SAF provider 缺列导致整行失败）并支持 `file://`；`loadOfflineTrack` 先取 stat 再读缓存。stat 查询异常时回退 size/mtime=0（仅 `uriHash` + duration ±2000ms 校验）。单测覆盖「size 不符绕过旧缓存重新解码」与「指纹全匹配命中缓存」。 |
| 多 `RhythmController` 实例 `requestId` 均从 `hr-1` 递增，跨实例误取消 | Important | 属实（两实例共用插件级 `cancelled` 集合） | 已修：实例级唯一前缀 `hr<instance36>_<random36>_` + 实例内自增序号。单测断言两实例 requestId 不同且取消互不波及。 |
| 时钟插值测试空壳（仅断言非空）；160 BPM 断言放宽 | Important | 属实 | 已修：时钟测试断言 200ms 后插值位置（含 `latencyOffsetMs`）区间、跨拍发射与暂停冻结；160 BPM 测试用同步 100ms 步进（规避 Windows 定时器抖动）断言 3s 精确 8 拍且相邻拍间隔 `375±40ms`（新增 `@visibleForTesting` 只读观测 getter `debugQueryPositionMs()` / `debugLastBeatTimeMs`）。 |
| `fileNameFor` 出现 `-` 前缀与变长（`toUnsigned(64)` 在 VM 上对有符号 64 位无效） | Minor | 属实 | 已修：改为 4 个 32 位 FNV-1a 拼接成固定 32 个小写 hex 字符 + `.v1.bin`，无 `-`。 |
| 损坏缓存声明超大 `beatCount`/`bassLen` 先大额分配 | Minor | 属实 | 已修：分配前按剩余字节数校验上下限，varint 读取有边界与移位上限。 |
| 暂停/reduced-motion 停 Timer 时移除 `rhythm` 残留 bass/波纹幅值 | Minor | 属实 | 已修：`didUpdateWidget` 在 `rhythm == null || rhythmAmount <= 0` 时立即 `_resetRhythmUniforms()`；新增 widget 测试验证。 |
| `RhythmFrameView.beatEnvelope` 注释写 attack 25ms / release 320ms 与实现不符 | Minor | 属实（实现为 40ms smoothstep + 110ms 时间常数指数释放） | 已修注释。 |
| `RhythmBandFilter.quantise` 用 `.toInt()` 而非 SPEC 的 `roundToInt()` | Minor | 属实 | 已改为 `roundToInt()`（SPEC §4.3 对齐），Kotlin 8 项 JVM 单测全过。 |
| `RhythmDecoder` PCM 输出缓冲超 64KB 截断；格式变化直接重建 filter 丢 hop；`SIZE` 与 `DATE_MODIFIED` 合并查询易受 SAF 缺列影响 | Minor | 部分触发条件罕见但代码路径成立 | 已修：超 64KB 动态分配精确大小缓冲；仅在采样率真正变化时重建 filter；`statUri` 逐列查询并对秒/毫秒 `DATE_MODIFIED` 做阈值判断。 |
| `holographic_ring.frag` `dHdth` 漏极小的 `0.55*dM_drr*dwob*waveH` 项 | Minor | 审查员自评视觉影响可忽略 | 未改（保持与 D7 已验收视觉基线逐像素一致，避免引入未真机对比的 shader 改动）。 |

## 审查修复后的验证边界（如实记录）

- 真机验证（example 真歌/暖缓存/seek/120s 温控、`.ringdemo` 播放器点环/seek/SAF、Demo 三态与双模式温控）均在审查修复前的构建上完成（包侧 `a3134af`/`cfb4b49` 代码基线；当时 SAF 缓存文件名为 `-603c1e59e3c336db-6119211114d8b50b.v1.bin`、FNV-1a-64 `uriHash` = `d8302bd0e1e73e8f`）。
- `52d66ca` 将 `fileNameFor`/`uriHash` 改为 32 位算法后，同一 SAF 曲目（trackId `track-e3887746560711148a24502d68daf9a8`、URI `content://com.android.providers.downloads.documents/document/msf%3A1000002146`）的新文件名为 `383bdaa5bcbbaee11357e337eb762875.v1.bin`、新 `uriHash` 十六进制为 `b0d16b8f52fde5f9`（按 `rhythm_cache.dart` 相同整数运算计算；缓存读写共用同一函数，不影响命中）。旧命名缓存文件不会被新查询命中，随 LRU 300 上限自然淘汰。
- **`52d66ca` 及 post-fix minusic APK 未重新安装到手机**，因此 `getAudioFileStat` Pigeon 通道与新缓存格式的真机端到端运行未重测（PC 单测、Kotlin 单测、release/profile 编译与签名权限核验均已通过）。
- 额外自加的 Chrome 无头测试（`flutter test --platform chrome`，非 SPEC 门禁项）在本机出现 `Iframe JS Execution Stalled` 超时（exit 1，见 `pkg_web_chrome_smoke_env_stall.txt`），未通过；Web 平台结论仅限「主入口 `flutter build web` 编译通过（含 Wasm dry run）」。
