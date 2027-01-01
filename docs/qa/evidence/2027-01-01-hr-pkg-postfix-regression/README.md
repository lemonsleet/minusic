# 验收证据索引：holographic_ring `52d66ca` 审查后 `.ringdemo` 真机回归与收尾

- **对应功能/问题**：开源插件包 `holographic_ring` 审查修复提交 `52d66ca`（新增 Pigeon `getAudioFileStat`、32 位 FNV 缓存文件名/`uriHash`、`roundToInt`、条件导入与 isolate 安全入口）在 minusic 外部接入隔离包上的端到端真机补测，验证此前仅审查前构建做过真机验证的缺口。
- **任务 / 规格编号**：`SPEC-2026-12-31-HOLO-RING-OPENSOURCE-PKG`（§0 设备锁与隔离包协议、§11 阶段二）。
- **关联报告**：`docs/qa/reports/2026-12-31-holographic-ring-pkg.md`（本批结果见该报告追加的「审查后真机回归与 git tag 依赖发布补记」章节）。
- **本批证据采集与收尾时间窗口**：安装 2026-12-31 22:06:44（UTC+8）；测试主体 2026-12-31 22:06–23:04（UTC+8）；会话隔夜间隔后完成最后一项 seek 与清理收尾 2027-01-01 08:40–08:46:04（UTC+8）。
- **执行者隔离声明**：本会话所有手机写操作只针对隔离包 `com.lemonsleet.minusic.ringdemo` 与我们自建测试文件/MediaStore 行 `_id=1000002146`/自己的设备锁 token。正式包 `com.lemonsleet.minusic` 全程零写入；本批采集开始时正式包已处于外部会话覆盖后的状态，并在测试中途于 `2026-12-31 22:14:11` 被另一外部 Codex 会话（worktree `C:\Users\cried\.codex\worktrees\c2aa\transition-trio`）再次 `adb install -r` 覆盖一次（`versionCode=9`、`firstInstallTime` 仍 `20:31:47`、`DEBUGGABLE` 不变，未再清数据），此后至清理结束正式包保持该外部状态完全未变。按维护者当次决定「正式包先不动」，本会话未回滚或重装正式包。

## 测试环境与版本

- **设备**：Xiaomi 12 Pro `2201122C`（代号 `zeus`），Android 15（API 35），屏幕 override `1080×2400`、density `420`，渲染后端 Impeller（Vulkan）。
- **被测包**：`com.lemonsleet.minusic.ringdemo`，`0.2.0+9` profile 构建（`ringDemoApplicationIdSuffix=ringdemo`），构建源为包 `holographic_ring` 精确提交 **`52d66ca3cf6dd56af7361f3ece66621d7dd47bee`** + minusic `feat/player-holographic-ring-pkg`（接入代码提交 `315fe41`，后接文档提交 `a4cb7dd`；构建工作区干净）。
- **被测 APK**：`ringdemo-player-profile-postfix.apk`，大小 **109,092,279 B**，SHA-256（Python 直读文件字节）**`05996A8E29A1AF377089B741B566EC2C30B6FCAD5366FD5DB04847C2DEBCC557`**（与 `postfix_build_artifacts.json` 记录一致；原文件构建后未安装，本次由归档原样取出安装）。
- **SAF 样本**：`hr_saf_beat120.mp3`（合成 120 BPM 底鼓每 500ms 一击 + 反拍 hi-hat，60s，MP3 192kbps，1,441,375 B，SHA-256 与宿主 DB `content_hash` `6e956f44…a3043` 一致），经系统 SAF 选择器 `com.google.android.documentsui` 导入，URI 为 `content://com.android.providers.downloads.documents/document/msf%3A1000002146`，由宿主 `MainActivity.takePersistableUriPermission` 持久化授权。
- **本批时前缓存基线**：安装前 `files/holographic_ring_cache/` 为空目录（19:31 上一会话已清空），测试曲目 `01.夜曲` 与 SAF 曲目 `track-e388…` 在库页冷启动恢复会话时由插件自动离线分析写盘。

## 核心结论速览（全部为本批在 `52d66ca` 构建上实测）

1. **新缓存文件名与 SAF `uriHash` 硬复现**：SAF 曲目缓存文件名为 `383bdaa5bcbbaee11357e337eb762875.v1.bin`（32 位小写 hex 无 `-`），头内 `uriHash` 十六进制为 **`b0d16b8f52fde5f9`**，与 `52d66ca` 算法推导值逐字一致；解码 BPM `119.9998`、置信度 `0.8359`、119 拍、间隔中位数 `500ms`、前 10 拍 `500..5000ms`。注意 SAF Downloads 文档的 `OpenableColumns`/日期列里 `DATE_MODIFIED` 查询结果为 0（`statUri` 单列容错设计），故 SAF 缓存头 `mtimeMs=0`，而 `sizeBytes=1441375` 非零且参与指纹比对（见下条失效实验）。
2. **冷缓存命中（miss 真解码）**：`whispers-from-the-void` 在确认无旧缓存情况下切歌，**7.08s** 后落盘 `4349f49ba77a6a670ed6e6d13e0c65eb.v1.bin`（`uriHash=cc8151de447b54d8` 匹配 MediaStore URI，`sizeBytes=3661367`、`mtimeMs=1797939242000` 精确写入）。
3. **暖缓存命中（`getAudioFileStat` 读路径指纹通过）**：在同一进程已实例化 `rhythmControllerProvider` 后，从曲目 B（`whispers`）切到曲目 A（`01.夜曲`），会话元数据于 **0.44s** 内切到 A 的同时 A 缓存文件被 `touch`（mtime 秒级值 `1798728934` → `1798729044`），**inode 恒为 `105826`、文件 SHA-256 不变**——排除了 `.tmp` 重写 rename 导致 inode 变化的路径，证明走的是 `_cache.read` 命中 + `_store.touch` 分支，且 `getAudioFileStat` 返回的非零 `sizeBytes`/`mtimeMs` 与缓存头一致通过校验。
4. **`getAudioFileStat` 失效语义实证**：将我们自建的测试 mp3 字节数从 `1,441,375` 改为 `1,443,423`（追加 2048 个 `0x00`）后重载 SAF 曲目，SAF 缓存因 `sizeBytes` 不匹配而 **miss 并重解码**，写盘后 inode 由 `108209` 变为 `125082`、缓存头 `sizeBytes` 更新为 `1443423`，`uriHash` 仍为 `b0d16b8f52fde5f9`、BPM 仍 `119.9998`。测试后已将原始 `1,441,375 B` mp3 字节原样推回并触发媒体扫描，MediaStore `_size` 与 `date_modified` 均恢复为 `1441375` / `1798707174`。
5. **点环双向切换与律动刷新**：播放页点环中心 `(540,679)`（节点 bounds `[115,254][965,1105]`，`content-desc='播放hr_saf_beat120'`）实测 `PLAYING(3) → PAUSED(2) → PLAYING(3)` 双向切换通过（起始 6.4s 短间隔落在恢复后窗口内，状态码翻转严格成立）；SAF 播放时 350ms 间隔环带平均像素差 **8.003**（两张原始截图留存可复核）。
6. **Seek 无连波且位置严格单调**：暂停态读取滑块语义坐标 `y=1995` 后点环恢复播放并拖动 `(250,1995) → (636,1995)`，0.5/1.5/2.5/3.5s 四次 `dumpsys media_session` 采样均为 `PLAYING`，位置 **`137614 → 138814 → 139814 → 140732 ms`** 严格递增，2.0s 窗口推进 1918ms（`SEEK_NO_BURST_OK=True`）。
7. **宿主懒加载 Provider 边界（实测观察，非包缺陷）**：`rhythmControllerProvider` 为非 autoDispose 普通 `Provider`，仅 `player_page.dart` 中 `ref.watch(rhythmControllerProvider)` 触发首次实例化。实测发现若冷启动后从未打开过播放页（一直在库页/搜索页点歌），离线分析不会提前启动；首次进入播放页 `watch` 后即立即按当前曲目开始加载/分析。这符合宿主现有接入口径，已在报告中记录供维护者知悉。
8. **测试过程中的自动化根因记录（如实说明）**：本批早期几轮「切歌未触发加载/未写缓存」经 `systematic-debugging` 逐层排查确认全部是脚本自身问题而非包缺陷：① `adb shell input text` 为追加输入而搜索页重进保留旧词，未点「清除搜索」导致拼成 `whisperswhispers…` 搜不到曲目；② 按 `content-desc` 宽泛匹配误点顶部搜索框节点；③ 同曲重复点击不触发宿主 `t.id != lastTrackId || t.uri != lastTrackUri` 切歌条件。修正为「先点『清除搜索』并断言 `EditText.text == 目标词`、只点列表宽行按钮、每次切歌硬断言 `session` 元数据切换」后全部稳定复现。全程 0 ANR、0 FATAL。
9. **设备清理闭环**：见 `07_device_cleanup_and_lock_release.json`——屏幕恢复 `21 / 0 / 60000`，`/sdcard` 与 `Download` 测试 mp3 删除且全目录无 `hr_*` 残留，MediaStore 中 `_id=1000002146` 与 `hr_saf_beat120.mp3` 行均为 0，`.ringdemo` 的 4 个测试 `.v1.bin` 全部清空（回退方式：均为可再生离线缓存，宿主下次播放相关曲目会自动重新分析生成），核对自有 token `hr_pkg_regress_52d66ca_session_lead` 后释放设备锁（`lockFileExistsAfter=false`）。

## 逐文件清单与 SHA-256

以下字节数与 SHA-256 由 Python 直接读取落盘文件原始字节计算（不经 PowerShell 字符串管道），覆盖本目录除 `README.md` 自身外的全部文件：

| 文件 | 字节数 | SHA-256（大写） | 功能/问题 | 采集时间（UTC+8） | 来源命令/方法 | 实测结果 |
|---|---:|---|---|---|---|---|
| `01_install_postfix_player_profile.json` | 1315 | `800F24E626F3AE99A5C14F0E834226FFFB3505042198BAD50051EFBC7AD93A34` | 安装审查后隔离包 | 22:06:30–22:06:44 | adb install -r -t（aapt badging 校验包名 .ringdemo，未触发 MIUI 额外拦截） | APK 109,092,279 B，rc=0 Success，.ringdemo lastUpdateTime 更新为 22:06:44；正式包未变 |
| `02_saf_and_ms_postfix_cache_inspection.json` | 1270 | `89BC75E682947586DDED7CB47F8EC9A1E1B1D2E683F8D0F97269D7DD7925F430` | 新缓存格式 / SAF uriHash / 32 位 FNV 文件名 | 2026-12-31 22:32 | 解析设备 run-as cat 读取的 HR01 缓存头 + Python 复算 fileNameFor/uriHash | SAF 文件名 383bdaa5bcbbaee11357e337eb762875.v1.bin、uriHash=b0d16b8f52fde5f9 与推导完全一致；BPM 119.9998/conf 0.8359/119 拍/间隔中位数 500ms；01.夜曲 size=8984434、mtimeMs=1797939700000（非零真实值） |
| `03_cold_cache_whispers_result.json` | 2750 | `1F42DA56E8AB0ED49E4F346DBAA3B4FB5E9348D9BD4EDBC4484B29EF385ACD3B` | 真歌冷缓存端到端分析（未命中走解码） | 2026-12-31 22:40 | 删除测试曲旧缓存后通过搜索页精确输入 whispers 点行切歌，轮询 .v1.bin 完整落盘 | whispers-from-the-void 冷分析 7.08s 落盘 4349f49ba77a6a670ed6e6d13e0c65eb.v1.bin（32 hex 名），uriHash=cc8151de447b54d8 匹配、size=3661367、mtimeMs=1797939242000 |
| `04_warm_cache_hit_ms_result.json` | 776 | `F34A8EC3BD4BA5218AEBB5AA1D599CF87257C86A6741C9BBEFEDC1686D31F2FB` | 暖缓存命中（getAudioFileStat 读路径 size/mtime 指纹通过） | 2026-12-31 22:57 | 确认上一曲为 B(whispers) 后切 A(01.夜曲)，0.2s 级轮询 stat inode/mtime 与 SHA-256 | 切歌 0.44s 内 A 缓存被 touch：mtime 1798728934→1798729044，inode 105826 不变、SHA-256 不变（排除重解码 .tmp rename 重写），证明缓存命中 |
| `05_saf_warm_stat_and_ring_result.json` | 3845 | `CC4AAAD4B4891C0E5E9822EC39E6DC2A30DE61C22F6A00D0FA41B01B82E1D6F8` | SAF 暖命中 + size 指纹失效重分析 + 点环双向切换 + 律动像素差 | 2026-12-31 23:02–23:03 | 搜索第 2 行（SAF 副本）载入 SAF 曲目；把测试 mp3 追加 2048B 改 size 后重载再恢复原字节；点环中心(540,679)切播放/暂停；双帧 screencap 求像素差 | SAF 暖命中 inode 108209 不变；size 1,441,375→1,443,423 触发缓存 miss 重分析、inode 变 125082、头 sizeBytes 更新 1443423；恢复原始 mp3 后 MediaStore size 回到 1441375；点环 PLAYING→PAUSED→PLAYING OK；环带差 8.003。注：本文件内 seek 子字段为 null/slider 未找到（播放态 uiautomator 未取全进度条），seek 以 06 号专项验证为准 |
| `06_seek_no_burst_verified.json` | 700 | `D41E3351867AE7D91CCC020AB7BA06B39E538E197D69791E20BFB12C8E59F402` | Seek 无连波与位置单调推进（审查后构建） | 2027-01-01 08:45 | 暂停态读滑块坐标 y=1995，点环恢复播放后 swipe (250,1995)→(636,1995) 并采样 0.5/1.5/2.5/3.5s media_session | 四次全 PLAYING，位置 137614→138814→139814→140732ms 严格单调，2.0s 窗口推进 1918ms，SEEK_NO_BURST_OK=True |
| `07_device_cleanup_and_lock_release.json` | 904 | `5AC63B8390269C16E520BB57DA5C3E39D867D6B53F25275960D6CABA88DD8B01` | 设备清理与设备锁释放 | 2027-01-01 08:45:55–08:46:04 | 还原亮度/息屏设置、删测试 mp3、按 item URI 删 MediaStore _id=1000002146、清 4 个测试 .v1.bin、核对 token 后删锁 | 屏幕 21/0/60000；/sdcard 与 Download 零 hr_*；MediaStore 测试行 0；.ringdemo 缓存目录空；锁已释放 lockFileExistsAfter=false；正式包未变 |
| `08_saf_playing_player_a.png` | 516483 | `E2D641C4A3E7FC55A1A89220C4E0BA0D51FB4A1BD9EF83B5F6B6B10231686C8C` | SAF 曲目播放态玻璃环截图 A（律动双帧之一） | 2026-12-31 23:02 | adb exec-out screencap -p（内存直接写盘，无 /sdcard 临时文件） | 与 09 号截图间隔 350ms，环带矩形 [254:1105, 115:965] 平均像素差 8.003 |
| `09_saf_playing_player_b.png` | 519610 | `8B766D310ECD88CCC1751DA5225F579C9D8B00D3645A245E13BF58960164DF0A` | SAF 曲目播放态玻璃环截图 B（律动双帧之二） | 2026-12-31 23:02 | adb exec-out screencap -p | 与 08 号截图间隔 350ms，环带差 8.003，证明玻璃环随律动持续刷新 |

## 复算口径

- `fileNameFor(trackKey)`：对 `trackKey` UTF-8 字节分别以种子 `0x811c9dc5`、`0x9e3779b9`、`0x85ebca6b`、`0xc2b2ae35` 做精确 16 位 limb 乘法（`_mul32`）的 32 位 FNV-1a，各取 8 位小写 hex 拼接后加 `.v1.bin`（总长 39 字符）。
- `uriHash`：对 `uri` UTF-8 字节分别以种子 `0x811c9dc5` 与 `0x01000193` 做同算法 32 位 FNV-1a，各 8 位 hex 拼接为 16 位 hex 字符串写入两个 `uint32` 大端字段。
- 本批脚本与原始中间日志全部 Move 归档至 `E:\deepseek-harness\_archive\2027-01-01-hr-pkg-postfix-regression\`（不入 Git、无永久删除），需要复核脚本细节时可在该归档目录读取。
