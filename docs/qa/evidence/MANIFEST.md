---
id: DOC-QA-EVIDENCE-MANIFEST
title: QA 证据登记清单（Task 7）
status: current
owner: 项目维护者
version: 1.2.0
updated: 2027-01-01
tags: [evidence, manifest, task-7]
---

# QA 证据登记清单（`docs/qa/evidence/`）

本文件按 `README.md` 的证据管理规范登记本目录证据。每条证据均关联：对应功能/问题、生成时间、测试环境、来源命令或脚本、结果及任务/文档编号。

## 通用测试环境

- 设备：Xiaomi 2201122C（代号 `zeus`），Android 15（API 35），MIUI / HyperOS 系统权限管理器（包名 `com.lbe.security.miui`）。
- ADB 连接：`adb -s ae7b51b1`（主机路径 `C:\Users\cried\AppData\Local\Android\Sdk\platform-tools\adb.exe`）。
- App 包名：`com.lemonsleet.minusic`；release 证书 SHA-256：`8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce`。
- 涉及构建：
  - 最终提交 `d0a76bf` 构建的可复现签名 release 包：`0.2.0+2`（SHA-256 `A52BA979...`）与 `0.2.0+3`（SHA-256 `ABE43B7B...`），已完成干净安装 v2 → 关于页 → 覆盖升级 v3 → 关于页 → 降级拒绝复验（见验证报告第 5 节）。
  - 同运行时代码的 Task 7 前序 release 构建：`0.2.0+2`（SHA-256 `48B08897...`）与 `0.2.0+3`（SHA-256 `14B833F5...`）。与最终包的唯一源码差异是 `build.gradle.kts` 中未使用的 `-Pminusic.keyProperties` 相对路径覆盖解析方式，不影响任何 Dart/Kotlin 运行代码、资源或 Manifest。
  - 采集到 `0.2.0+2`/`0.2.0+3` 在 11:36–12:47 之间的恢复流程截图时，包构建为当日早些时候的 `0.2.0+3` release 构建（备份恢复代码在后续终审修复中未改动）。
- 可追溯记录文件（位于工作区仓库外 `.tools/minusic-qa/`，不入 Git）：`final_apk_build_and_verify.json`、`task7_upgrade_e2e.json`、`task7_v3_matrix.json`、`task7_v3_extra.json`、`task7_v2_verify_clean.json`。
- 像素说明：当前执行模型不具备图像输入能力，未用视觉模型查看像素；每张截图在截取的同一时刻均伴随 `uiautomator dump` 语义树断言（下表「同时语义树断言」列记录实测文本）。

## 证据登记表

| 文件 | 大小 / SHA-256 | 生成时间 | 对应功能与版本 | 来源命令/脚本 | 同时语义树断言 / 验收结果 |
|---|---|---|---|---|---|
| `task7/mine_v2_baseline.png` | 111,051 B / `8629D317E7FB0129A7965D366F41169192BD41D468D7A426D300985A0A294BA7` | 2026-12-25 15:02:39 | 升级前基线（收藏/最近/歌单）：release `0.2.0+2` | `.tools/minusic-qa/task7_upgrade_e2e.py` | 我的页显示：`收藏 / 1 首 / QA Perf Track 0749`、`最近播放 / 1 首 / QA Perf Track 0749`、`歌单 / 1 个 / QA-UPG`；`versionCode=2` |
| `task7/about_v2.png` | 90,158 B / `394FB1CA96A00764CEAC621EC39E3F725A02B25657119DF78392E2B994D18A77` | 2026-12-25 14:56:21 | 关于页读取真实 `PackageInfo` 版本（`0.2.0+2`） | `task7_v2_verify_clean.py`（`screencap -p`） | 关于页语义标签：`版本 0.2.0+2`；另外最终包 `0.2.0+2`（`A52BA979`）在 `final_apk_build_and_verify.py` 中也断言到 `['版本 0.2.0+2']` |
| `task7/about_v3.png` | 88,470 B / `9A6643080BEA3303DEDBF06B8BB5689C4A3B572F1E6D9B4D683645E8016AAE1B` | 2026-12-25 15:03:35 | 覆盖升级到 `0.2.0+3` 后关于页版本更新 | `task7_upgrade_e2e.py` | 关于页显示 `版本 0.2.0+3`，`dumpsys package` 为 `versionCode=3`；最终包 `0.2.0+3`（`ABE43B7B`）亦复验通过 |
| `task7/mine_v3_after_upgrade.png` | 114,744 B / `F52A2DDB14363EC7CEFEB2182F37DA342F545FB1D92564D1B1CE727A986E84F2` | 2026-12-25 15:13:14 | `0.2.0+2 → 0.2.0+3` 覆盖升级后用户数据保留 | `capture_clean_mine_and_tidy.py` | 截图前语义树精确匹配：`收藏 / 1 首 / QA Perf Track 0749`、`最近播放 / 1 首 / QA Perf Track 0749`、`歌单 / 1 个 / QA-UPG`（与 v2 基线完全一致） |
| `task7/matrix_360_1x_home.png` | 184,764 B / `BBD9A832AAF235AB994EE30B8FAC187DF5F1187224DA22A3A8C7F63C9204444D` | 2026-12-25 15:06:16 | 360dp @ 1.0× 首页与曲目菜单 48dp 触控（`versionCode=3`） | `task7_v3_matrix.py` | 首页「全部歌曲」加载，全部完整可见行 `更多歌曲操作` 尺寸均为 `48.0×48.0dp`，`RenderFlex overflowed` 0 条 |
| `task7/matrix_360_1x_about_v3.png` | 85,784 B / `E0496384F4C513CA4ED249688626EF86877A040CC48CA19B1C6CEE084221F6AC` | 2026-12-25 15:06:57 | 360dp @ 1.0× 关于页与版本号 | `task7_v3_matrix.py` | 关于页 `about_ok=True`，显示 `版本 0.2.0+3`，溢出 0 |
| `task7/matrix_480_1x_home.png` | 192,853 B / `4092726D9F4293B7E32930C3A1E99766FA449C84CBE5799036B6DD81C51E1D23` | 2026-12-25 15:08:07 | 480dp @ 1.0× 首页排版（`versionCode=3`） | `task7_v3_matrix.py` | 首页加载，完整可见菜单按钮 `48.0×48.0dp`，溢出 0 |
| `task7/matrix_480_1x_backup_v3.png` | 109,216 B / `1BBD6D0C5F64BB7126E3F40FFF2DF3CD2D4D7440EF3A4749D91F2564FB8E7943` | 2026-12-25 15:08:26 | 480dp @ 1.0× 备份页 | `task7_v3_matrix.py` | 备份页 `导出备份` 存在，备份/恢复/关于链路溢出 0 |
| `task7/restore_360_1x_v3.png` | 66,433 B / `EFD21937161BA531D0EEA3B8DAD3015DFC7DFD69E60B9CB3FCE8E7E2D15C9DEF` | 2026-12-25 15:11:01 | 360dp @ 1.0× 恢复页可达与排版（补测） | `task7_v3_extra.py` | 经 设置→本地备份与恢复→恢复备份 进入恢复页，标签含 `恢复备份`、`选择备份文件`，`overflow=0` |
| `task7/matrix_360_2x_settings.png` | 203,841 B / `27F429627DEDF86AA3AE696615F9A9D342287B0C096E3B4EA8712A2E90A618B0` | 2026-12-25 15:09:13 | 360dp @ 2.0× 大字体设置页 | `task7_v3_matrix.py` | 设置页正常加载 `本地备份与恢复`，溢出 0 |
| `task7/matrix_360_2x_backup_v3.png` | 144,645 B / `FBA3600155A528F92881EB15A793DB00013976B6C050A9633E7D95B3CB907A27` | 2026-12-25 15:09:19 | 360dp @ 2.0× 大字体备份页与 48dp 菜单 | `task7_v3_matrix.py` | 备份页加载，完整可见行菜单按钮 `48.0×48.0dp`，关于页可达且显示 `版本 0.2.0+3`，溢出 0 |
| `task7/settings_after_restore.png` | 203,343 B / `400B4B78C39A70DC14325E29AAAEC624AB22631828EB5D1F8A73FD197E7704FF` | 2026-12-25 11:48:05 | 真实 SAF 恢复成功与设置页一次性内嵌横幅（较早同日 `0.2.0+3` 构建） | `.tools/minusic-qa/verify_after_restore.py` | 恢复后设置页展示安全备份位置；后续 `verify_banner_once.py` 验证离开重进不复现旧横幅（一次性横幅） |
| `task7/restore_ghost_blocked.png` | 235,916 B / `45EE1DDC1D5D80D2B68DD8D6EDE8F94849594D07974D499BA3DB932B54208C52` | 2026-12-25 12:47:43 | 幽灵 `trackId` 恢复拦截（`ghost-nonexistent-track-999999`） | `.tools/minusic-qa/test_ghost.py`（备份样本 `qa-ghost.json`） | 备份含当前曲库不存在的 `trackId` 时预览阻止确认替换，显示未解析歌曲提示；另有单测与 Widget 测试覆盖 |

## 不入库但有价值的命令/JSON 结果（位置与说明）

以下机器可读结果保存在工作区 `E:\deepseek-harness\work-workspace\.tools\minusic-qa\`（仓库外，不入 Git）：
- `final_apk_build_and_verify.json`：最终提交源码重建的 `0.2.0+2`/`0.2.0+3` SHA-256、证书指纹、可复现性（`true`）、真机安装/升级/降级命令与退出码。
- `task7_upgrade_e2e.json`：`0.2.0+2 → 0.2.0+3` 升级数据保留对比及降级拒绝原始输出。
- `task7_v3_matrix.json`、`task7_v3_extra.json`：冷启动、权限撤权/重授、360/390/480 × 1.0/2.0 矩阵结果与恢复的设备系统设置快照。

## 已归档/清理说明

- 3 张已被新构建截图取代的早期截图（`matrix_360_2x_backup.png`、`matrix_480_1x_backup.png`、`settings_base.png`）已**移出仓库**至 `E:\deepseek-harness\work-workspace\.tools\minusic-qa\_superseded_evidence\` 留档，不提交到 Git。
- 设备上用于性能测试的 1000 首合成 MP3（`/sdcard/Music/qa-task7-perf/`）、4 首测试音频（`/sdcard/Music/qa-task7-samples/`）及测试备份 JSON 已全部删除，并清理对应 MediaStore 记录（清理后剩余音频行 38 条，无 `qa_perf_`/`QA-` 残留），主人原有音乐与 M0 既有样本（`m0-samples`、`m0-noidx` 中原文件）未触碰。

## M1.1 体验救火证据（2026-12-25）

| 文件 | 大小 / SHA-256 | 对应功能与来源 | 同时语义树断言 / 结果 |
|---|---|---|---|
| `m11/home_0.2.0+4.png` | 165,276 B / `FB3CA33927A4E056974B7A666772C3D45426C77FC64306A2A3F6CEBA0D2A42CB` | 首屏收敛：`0.2.0+4`，Xiaomi 2201122C / Android 15；`m11_capture_evidence.py` 在覆盖安装后 `screencap -p` 获取 | 首页直接出现 `全部歌曲 / 搜索 / 歌手 / 分类 / 按标题 / 01.夜曲 / arctsound...`，无流派胶囊平铺 |
| `m11/home_0.2.0+4_semantics.json` | 947 B / `A0C03C2E207648C442610A0A365710CB27AD88EC9BC76C2A57A52E66A00275E4` | 与上张截图同一时刻 `uiautomator dump` | `no_genre_chips=true`；保留首页完整语义标签供复核 |
| `m11/device_playback.json` | 589 B / `296CA3376E07979AA9ADDC3BE91F9F8B3FC3F58CD768F61123D40327A608BDF4` | 第一首播放、下一首顺序、切回不重扫；来自验证过程实际 `dumpsys media_session` 与 `uiautomator` 输出的整理摘要（不是完整原始日志） | `01.夜曲` PLAYING → 点击真实「下一首」→ `arctsound-arabian-cinematic-trailer-653497` PLAYING；切回无 `已处理/正在扫描` |

说明：早期把键值 85（播放/暂停）误用作下一首以及坐标变化导致的无效尝试，已排除，不作为通过证据。上述最终结论只采用真实播放页「下一首」点击后的系统媒体元数据。完整命令和排除说明见 `docs/qa/reports/2026-12-25-m11-ux-firefighting.md`。

## 2026-12-30 P0 UX 批次（小米 12 Pro 2201122C / Android 15 / App 0.2.0+9）

来源命令、环境、排除的中间尝试与结果明细见 `docs/qa/reports/2026-12-30-p0-ux-batch.md` 与目录内 `README.md`（`results.json` 为合并后的正式结果汇总）。

| 文件 | 字节 / SHA-256 | 来源 | 结果摘要 |
|---|---|---|---|
| `2026-12-30-p0-ux-batch/01-home-minusic-brand-pinned-search.png` | 298199 B / `10C0A074A939EF7CE9F7CABF21B04D544587FAB515AF4F9B53AD87E75D8BFE26` | adb exec-out screencap -p 真机截屏 | PASS（关联 BUG-039~050，详见报告与 results.json） |
| `2026-12-30-p0-ux-batch/02-keyboard-tabbar-not-pushed-up.png` | 296783 B / `5266318C0FC56ADA7A104005B7450653D871A5B2F287708AFA1AB9AFEFA16E82` | adb exec-out screencap -p 真机截屏 | PASS（关联 BUG-039~050，详见报告与 results.json） |
| `2026-12-30-p0-ux-batch/03-appearance-accent-initial.png` | 187250 B / `FD9217A9A45D50DBB6179C07A34EBDF8E578E2165C34DDCBC3F191F168D4BDF0` | adb exec-out screencap -p 真机截屏 | PASS（关联 BUG-039~050，详见报告与 results.json） |
| `2026-12-30-p0-ux-batch/04-appearance-accent-zhuxian-bg.png` | 187507 B / `2F72A0B64D60695BC7222140C95071195FBE7F70CEFAF6202CDFC540DE93D6BA` | adb exec-out screencap -p 真机截屏 | PASS（关联 BUG-039~050，详见报告与 results.json） |
| `2026-12-30-p0-ux-batch/05-appearance-accent-zizhu-bg.png` | 187433 B / `EFE857DAD9BCDD5217AA37D11977F227074461D2FAB2E883D5EE5735EF03C462` | adb exec-out screencap -p 真机截屏 | PASS（关联 BUG-039~050，详见报告与 results.json） |
| `2026-12-30-p0-ux-batch/06-en-appearance-palette-segmented.png` | 196283 B / `BB836BB94D6E83421CD2EA57CAF6CA872AECA127515E48EDAE5E0642FFA67FFB` | adb exec-out screencap -p 真机截屏 | PASS（关联 BUG-039~050，详见报告与 results.json） |
| `2026-12-30-p0-ux-batch/07-en-playback-transition-horizontal-cards.png` | 232626 B / `EDCE2BA9F3B07E467E91A2C71A6717CD8F9AB5E99DF292B38945113D8B1712D0` | adb exec-out screencap -p 真机截屏 | PASS（关联 BUG-039~050，详见报告与 results.json） |
| `2026-12-30-p0-ux-batch/07b-en-transition-off-card-after-swipe.png` | 229449 B / `5DFD43892FA9FBBD35171DB9105F780CDC4AADDDBFDC571D806FA661B52D7A8B` | adb exec-out screencap -p 真机截屏 | PASS（关联 BUG-039~050，详见报告与 results.json） |
| `2026-12-30-p0-ux-batch/08-player-single-play-parallel-buttons.png` | 996976 B / `7F42C962AB6CD944D8FF37109DCE5B203C3E1F92B9BD720A6FA49B42A5AFFF2D` | adb exec-out screencap -p 真机截屏 | PASS（关联 BUG-039~050，详见报告与 results.json） |
| `2026-12-30-p0-ux-batch/09-bottom-sheet-no-x-opaque.png` | 155276 B / `BD4FEBBD6539F1B480C2C9A1F7BA03297E010CA293BF3481BE97E5E40793AA1D` | adb exec-out screencap -p 真机截屏 | PASS（关联 BUG-039~050，详见报告与 results.json） |
| `2026-12-30-p0-ux-batch/10-sources-page-no-mini-disc.png` | 58528 B / `72D9D69C3537A5ED97546B24F9870931D39195939446DFE07722624288A27CD2` | adb exec-out screencap -p 真机截屏 | PASS（关联 BUG-039~050，详见报告与 results.json） |
| `2026-12-30-p0-ux-batch/11-mini-disc-8x-pass-home.png` | 297147 B / `8E4B5D1E5CC85675A9C54904DE08E63C500BC3CD535B00030A03C4730FCD4FBD` | adb exec-out screencap -p 真机截屏 | PASS（关联 BUG-039~050，详见报告与 results.json） |
| `2026-12-30-p0-ux-batch/results.json` | 4687 B / `AE4C5FF8130622897BA108C171E83C029DCA6A79A3F7FB214D29246F7D0CED29` | 脚本汇总（综合 uiautomator、dumpsys、像素采样与 logcat） | PASS（关联 BUG-039~050，详见报告与 results.json） |

## 2026-12-30 P0 UX 批次 exact-head 补充

- 最终 exact-head：`606c80c56619b2ac80986c594c5188f148e5775e`，CI `52714375414` `success`（<https://github.com/lemonsleet/minusic/actions/runs/52714375414>）；装机 release APK `0.2.0+9` SHA-256 `1B0FA7A50709F9DCEF36799B9F4E6848A4257DC5B565B855C5750435E68F38FE`（67,932,592 B），已装至小米 12 Pro 并通过纯物理点按 10/10 验证。

| 文件 | 字节 / SHA-256 | 来源 | 结果摘要 |
|---|---|---|---|
| `2026-12-30-p0-ux-batch/12-final-head-appearance-4x2.png` | 187403 B / `32BA6999B774728B3A27F4CC7C67779A9BE1E3DE8F4280DA739EB2A423FC3F61` | 最终提交 `606c80c` 装机包实测 | PASS |
| `2026-12-30-p0-ux-batch/results.json` | 6265 B / `F322BD2292E497ED6E0D9211C775527A430890FF6E35632CDE97FC10581A4A47` | 最终提交 `606c80c` 装机包实测 | PASS |
| `2026-12-30-p0-ux-batch/README.md` | 3584 B / `2CF03514164A388279355971E0674B41A0CF603883A9139E82A560B030FB3E5F` | 最终提交 `606c80c` 装机包实测 | PASS |

## 2026-12-31 `holographic_ring` 开源包与 minusic 外部接入精选证据

- 对应规格：`SPEC-2026-12-31-HOLO-RING-OPENSOURCE-PKG`；实施报告：`docs/qa/reports/2026-12-31-holographic-ring-pkg.md`。
- 本批次共 74 份证据文件 + 1 份 `README.md`（逐文件字节数与 SHA-256 完整表见 README）；此处登记 README 校验值与目录入口。
- 关键口径提醒：真机证据采集于代码审查修复前构建；审查修复提交包 `52d66ca` 已完成全部 PC 门禁与签名权限核验，但未重新装机回归。正式包在 19:31:29 释放设备锁后被外部 ADB 会话于 20:31/20:59 覆盖安装 debug 包并清数据（非本会话操作，只读证据已入库）。

| 文件 | 字节 / SHA-256 | 来源 | 结果摘要 |
|---|---|---|---|
| `2026-12-31-holographic-ring-pkg/README.md` | 23588 B / `AC389576374EE02E2510331ECED038CF144E04D120F0B396E8193F8FE4BAEC2A` | 包 `52d66ca` + minusic `feat/player-holographic-ring-pkg`（仅本地 commit 未 push）测试与真机验证证据汇总 | PASS（未测项与审查后未装机边界见报告 §9） |

## 2027-01-01 `holographic_ring` `52d66ca` 审查后真机回归证据

- 对应规格：`SPEC-2026-12-31-HOLO-RING-OPENSOURCE-PKG`；实施报告：`docs/qa/reports/2026-12-31-holographic-ring-pkg.md` §11。
- 本批次共 9 份证据文件 + 1 份 `README.md`（逐文件字节数与 SHA-256 完整表见该 README）；此处登记 README 校验值与目录入口。
- 关键口径：本批全部真机证据在审查修复提交包 `52d66ca` 构建的隔离包 `.ringdemo` 上实测；正式包未触碰。测试跨午夜后最后一项 seek 与清理于 2027-01-01 08:40–08:46 完成，收尾后锁已释放、屏幕恢复 21/0/60000。

| 文件 | 字节 / SHA-256 | 来源 | 结果摘要 |
|---|---|---|---|
| `2027-01-01-hr-pkg-postfix-regression/README.md` | 13324 B / `205B4D6F67CADBE247A577A5C8255D77D50171512DE11B5D8F2534D1913F2198` | 包 `52d66ca` + minusic `feat/player-holographic-ring-pkg` 隔离包 `.ringdemo` 回归 | PASS（冷/暖缓存、`getAudioFileStat` 指纹失效、SAF `uriHash`、点环/seek、清理闭环全通过） |
