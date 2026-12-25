---
id: QA-2026-12-25-TASK7
title: Task 7 全量验收与发布候选验证报告
status: release-candidate-verified-pending-maintainer-release-approval
owner: 项目维护者
version: 1.0.0
updated: 2026-12-25
tags: [task-7, release-candidate, device-qa, signing, independent-review]
---

# Task 7 全量验收与发布候选验证报告

## 1. 结论与交付边界

- **结论**：M1 Task 7 全量验收与发布候选已完成——独立终审的 1 Critical + 2 Important 及可低成本闭环的 Minor 全部修复并回归；签名门禁 fail-closed；同证书递增 `versionCode` 双 release 包在 Android 15 真机完成干净安装、覆盖升级数据保留与降级拒绝验证；最终独立只读复核结论 **Ready to release: Yes**（未修复 Critical 0、Important 0）。
- **未越界事项**：本报告只证明「发布候选（RC）代码与验证包可用」。**正式发布（对外分发定版）、合并 `main`、打 tag 仍需项目维护者批准**。
- 分支：`feat/task-7-release-candidate`；起点 BASE：`4af1e93`；Task 7 计划提交 `d224c0d`；终审修复代码提交 `d0a76bfce704cdac09d902e096b487540f600901`（`d0a76bf`）。
- Drift `schemaVersion` 保持 **7**，Task 7 未做数据库结构迁移。

## 2. 代码、测试与构建变更清单（自包含）

### 2.1 发布前小修（Task 1，已在 `d224c0d` 及 `d0a76bf` 落地）
- **关于页真实版本号 + 分层合规**：新增 `app/lib/features/settings/data/app_version_repository.dart`（`AppVersionRepository` 接口 + `MethodChannelAppVersionRepository`，支持可选 `MethodChannel` 构造注入；返回 `versionName+versionCode`；捕获 `PlatformException`/`MissingPluginException`；对载荷用 `is String`/`is int` 判定，类型不符或空值回退 `null`）。`AboutPage` 改为 `ConsumerWidget`，通过 `appVersionRepositoryProvider` 读取（移除 UI 直连 `MethodChannel`），失败回退内置常量 `appVersion = '0.2.0+3'`（与 `pubspec.yaml` 一致）；`showLicensePage` 与显示文本共用同一版本。
- **原生 `getAppVersion` 兼容与容错**（`MainActivity.kt`）：`API 33+` 使用 `PackageManager.PackageInfoFlags.of(0)`；`API 28+` 用 `longVersionCode`，`API 26–27` 用 `versionCode.toLong()`；外层 `try/catch (Exception)` 捕获后回调 `result.error("version_unavailable", ...)`，不会向 Dart 抛未捕获 `NoSuchMethodError`（`minSdk = 26` 合规）。
- **Task 5 六项遗留 Minor 清理**（`d224c0d`）：
  1. 歌单创建查重与插入放进同一 Drift `transaction`（`playlist_dao.dart`）。
  2. 取消收藏撤销恢复原 `addedAt` 而非跳到最前（`favorite_dao.dart`/`favorite_repository.dart`/`player_providers.dart`/`track_actions_sheet.dart`，`InsertMode.insertOrIgnore` 防冲突）。
  3. 歌手搜索 LIKE 通配符转义（`library_dao.dart` `_likePattern` 转义 `%`、`_`、`\` 配 `ESCAPE '\'`；`d0a76bf` 补齐含 `\` 歌手 `A\B` vs `AXB` 的真实断言）。
  4. 排序面板改为 `RadioGroup` + `RadioListTile` 单选语义（`sort_sheet.dart`）。
  5. 歌单重复提示增加 `Semantics(liveRegion: true)`（`playlist_picker_sheet.dart`）。
  6. 未分类说明仅在未分类视图显示（`genre_detail_page.dart`）。
- **触控与撤销加固**（`d0a76bf`）：
  - `TrackTile` 更多操作 `IconButton` 显式 `minimumSize: Size(48, 48)` + `MaterialTapTargetSize.padded`（真机矩阵曾实测原按钮高 25.5dp 不足 48dp）。
  - `TrackTile.trailingText` 加 `ConstrainedBox(maxWidth: 96)`、`maxLines: 1`、`ellipsis`，防 360dp + 2× 大字体 + 红心 + 菜单共存溢出。
  - `player_providers.dart`：`addToPlaylist` 清空 `_undoAddedAt = null`；`undo()` 复用 `_favoritePending` 互斥并在 `try/finally` 中复位，避免双击/并发撤销竞态。

### 2.2 Release 签名门禁（`app/android/app/build.gradle.kts`）
- 四键校验：`storeFile`、`storePassword`、`keyAlias`、`keyPassword` 均须 `isNullOrBlank() == false`，且 `rootProject.file(storeFile).isFile` 为真。
- 相对路径解析：`storeFile` 与 `-Pminusic.keyProperties` 统一经 `rootProject.file(...)` 按 `app/android/` 解析（`key.properties` 与默认 keystore 相对约定一致）。
- 任务门禁：`releaseSigningTasks = {validateSigningRelease, packageRelease, packageReleaseBundle, signReleaseBundle, bundleRelease}`，通过 `tasks.matching { it.name in releaseSigningTasks }.configureEach { doFirst { ... } }` 惰性挂载；缺配置时不创建 `release` `signingConfig`（`signingConfig` 保持 `null`，绝不回退 debug）。
- 独立复核补充说明（非阻断）：`validateSigningRelease` 与 `signReleaseBundle` 在 AGP 8.9.1 中仅当 `signingConfig?.isSigningReady() == true` 时才注册；缺签名时若显式运行 `validateSigningRelease` 会因任务不存在以非零退出失败（同样 fail-closed，只是不打印自定义文案），而 `packageRelease` 必定注册并在打包前被我们的 `doFirst` 阻断。
- `app/android/.gitignore` 新增 `.kotlin/`，防止 Kotlin 编译会话缓存（`kotlin-compiler-*.salive`）误入仓库。

### 2.3 测试变更
- `app_version_repository_test.dart`（新增）：平台返回 `name+code`、空串/null/错误类型载荷（如 `versionName: 123`）返回 `null`、`PlatformException` 回退 `null`。
- `about_page_test.dart`（重写）：通过 `overrideWithValue(_FakeVersionRepo(...))` 注入替身；断言显示仓库版本 `0.2.0+7` 且不显示兜底版本，以及 `null` 时显示 `0.2.0+3`；「第三方许可」点击打开 `LicensePage` 且无异常。
- `track_tile_test.dart`（新增）：360×800 dp 下菜单按钮 ≥48×48dp；360dp + `TextScaler.linear(2.0)` + 超长标题 + 长 `trailingText` + `isFavorite` + `onMenu` 共存时 `takeException() isNull` 且菜单按钮 ≥48×48dp。
- `browse_repository_test.dart`：补反斜杠歌手 `r'A\B'` 与 `AXB` 样本，断言搜索 `r'\'` 仅命中 `r'A\B'`。

## 3. 独立代码与设计复核轮次

| 轮次 | 审查代理与对象 | 发现 | 处置与结论 |
|---|---|---|---|
| 第 1 轮终审 | `task7-final-review`：`4af1e93..d224c0d` + 当时未提交改动（纯静态只读） | 1 Critical（`MainActivity.kt:33` API 26–27 直接调 `longVersionCode`）+ 2 Important（签名门禁不校验字段/文件且钩子不全；`getAppVersion` 缺异常捕获与 API 33 flags）+ 8 Minor（Dart 强转 TypeError、trailingText 约束、`undo` 竞态、`_undoAddedAt` 残留、LIKE 测试名实不符等） | 全部 Critical/Important 与可闭环 Minor（#4、#5、#7、#9）在 `d0a76bf` 修复；补原生 lint 验证无 `NewApi` |
| 第 2 轮验证复核 | `task7-review-verify`：最终代码 diff + 未跟踪代码文件（纯静态只读） | **Critical: 0，Important: 0**；非阻断 Minor：`.kotlin/` 未忽略（已加 `.gitignore`）、`-Pminusic.keyProperties` 相对路径 `file()` 与 `rootProject.file()` 小不一致（已统一为 `rootProject.file()`）、文档登记待收口（本次文档提交收口） | **Ready to release: Yes** |

## 4. 本地自动门禁与签名门禁（实际命令与退出码）

环境：Flutter 3.35.7 / Dart 3.9.2，Windows 11 本机。Flutter 命令统一用 SDK snapshot 入口（`dart.exe --packages=<flutter_tools>/package_config.json <flutter_tools.snapshot> <args>`）。以下结果均在最终代码状态下执行：

| 命令（工作目录） | 实际输出摘要 | 退出码 |
|---|---|---|
| `gen-l10n`（`app/`） | 成功生成 `app_localizations*.dart` | 0 |
| `dart format .` → `dart format --output=none --set-exit-if-changed .`（`app/`） | `Formatted 140 files (0 changed)` | 0 |
| `analyze`（`app/`） | `No issues found!` | 0 |
| `test`（`app/`） | **`00:31 +269: All tests passed!`（269/269）** | 0 |
| `./gradlew.bat testDebugUnitTest :app:lintDebug :app:lintRelease --rerun-tasks`（`app/android/`） | `BUILD SUCCESSFUL`（679 actionable tasks 全部执行）；XML 共 33 项测试、0 failures、0 errors、0 skipped（其中 `:app` 20 项） | 0 |
| 单独强制回归 `./gradlew.bat :app:testDebugUnitTest :app:lintDebug --rerun-tasks`（`app/android/`） | `BUILD SUCCESSFUL`；无 `NewApi` 等 Error（`MainActivity.kt` 的 API 分支被 Lint 验证通过） | 0 |
| `./gradlew.bat :app:lintRelease`（`app/android/`） | `BUILD SUCCESSFUL`（release lint XML 8 条非 Error 提示、0 Error/Fatal） | 0 |
| `build apk --release`（`app/`） | `√ Built build\app\outputs\flutter-apk\app-release.apk` | 0 |
| `python scripts/validate_design.py`（仓库根） | `DESIGN VALIDATION PASSED: tokens, pages, flows, prototype and links are consistent` | 0 |
| `git diff --check`（仓库根） | 无空白错误 | 0 |

### 4.1 签名门禁负向实测（fail-closed 验证）
在 `app/android/` 通过 `./gradlew.bat :app:packageRelease` 指定临时 `-Pminusic.keyProperties` 实测：
1. 文件不存在：exit `1`，`Execution failed for task ':app:packageRelease'`，`Release signing is not configured: ... Refusing debug-signed release.`
2. 仅有 `storeFile=missing.jks`（缺其余三键）：exit `1`，`Release signing is incomplete in ...: missing storePassword, keyAlias, keyPassword. Refusing debug-signed release.`
3. 四键齐全但 keystore 文件不存在：exit `1`，`Release signing keystore not found: ... Refusing debug-signed release.`
4. 对照组（相同坏 `key.properties` 下跑 `:app:testDebugUnitTest`）：exit `0`，`BUILD SUCCESSFUL`（debug 不受阻断，且未产生 debug 签名 release）。

### 4.2 双版本同签名 Release APK 与可复现性
构建命令（`app/`）：`build apk --release --build-name=0.2.0 --build-number=2` 与 `--build-number=3`。

| 版本 | 本机文件（仓库外） | 大小 | SHA-256 | 证书 SHA-256 |
|---|---|---|---|---|
| `0.2.0+2` | `E:\deepseek-harness\work-workspace\.tools\minusic-release-0.2.0+2.apk` | 63,483,431 | `A52BA97966BD6EC616D8ACCA5EE831E6AEB745D2667AE32A458F02B4CFA23796` | `8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce` |
| `0.2.0+3` | `E:\deepseek-harness\work-workspace\.tools\minusic-release-0.2.0+3.apk` | 63,483,435 | `ABE43B7BF456088512719518769102CD89C09056C129FD538D13D65E667BF5B8` | `8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce` |

两包在最终源码（与提交 `d0a76bf` 内容一致）上构建；`0.2.0+3` 连续两次同参数构建 SHA-256 完全一致（`reproducible_same_flags: true`）。两包均位于 `app/android/app/build.gradle.kts` 的 `rootProject.file(keyPropertiesOverride)` 统一之后构建，因此与最终提交源码一一对应。

## 5. Android 真机全量验收（Xiaomi 2201122C / Android 15 API 35 / adb `ae7b51b1`）

### 5.1 双版本干净安装、覆盖升级与降级拒绝（最终可复现包 `A52BA979` / `ABE43B7B`）
`final_apk_build_and_verify.py` 在最终构建的两个 APK 上实际执行：
1. `adb uninstall com.lemonsleet.minusic` → `Success`（exit 0）。
2. 安装 `0.2.0+2`（`A52BA979`）→ `Success`（exit 0，脚本对 MIUI「继续安装」按钮自动点击 1 次通过）；`dumpsys package` `versionCode=2`；进入关于页实测文本 **`['版本 0.2.0+2']`**。
3. `adb install -r` 覆盖安装 `0.2.0+3`（`ABE43B7B`）→ `Success`（exit 0，无需卸载，证明同签名）；`dumpsys package` `versionCode=3`；关于页实测文本 **`['版本 0.2.0+3']`**。
4. 在已装 `0.2.0+3` 上执行降级 `adb install -r 0.2.0+2.apk`（不带 `-d`）→ **exit 1**：
   `Failure [INSTALL_FAILED_VERSION_DOWNGRADE: Downgrade detected: Update version code 2 is older than current 3]`；执行后 `versionCode` 仍为 `3`。证明系统拦截降级直装，`RUNBOOK.md` 的回滚流程（先备份 → 卸载 → 装旧版 → 恢复）是必要的正确做法。

### 5.2 覆盖升级用户数据保留（同运行时代码构建 `48B08897` → `14B833F5` 深矩阵验证）
在深矩阵阶段安装 `0.2.0+2`（`48B08897`）后通过真实 UI 写入数据并导出/核对，再覆盖升级 `0.2.0+3`（`14B833F5`）：
- v2 基线（`mine_v2_baseline.png` + 语义树）：收藏 `1 首`（`QA Perf Track 0749`）、最近播放 `1 首`（`QA Perf Track 0749`，由真实点击播放后生成，`play_history` 落库）、歌单 `1 个`（`QA-UPG`，内含曲目条目）。
- 升级 `0.2.0+3`（`adb install -r` exit 0）后：
  - 我的页实测：`['收藏\n1 首\nQA Perf Track 0749', '最近播放\n1 首\nQA Perf Track 0749', '歌单\n1 个\nQA-UPG']`（三项全保留）；
  - 歌单 `QA-UPG` 详情内仍含 `QA Perf Track 0749` 条目；
  - 关于页显示 `版本 0.2.0+3`；截图 `mine_v3_after_upgrade.png`（同时刻语义树核对一致）。
- 前序会话亦验证过包含**重复歌单项（同一曲出现 2 次）+ 另一曲、失联/离线引用、手动分类覆盖、收藏与最近播放**的备份 JSON 往返与升级保留（`backup-baseline-v2.json`）。

### 5.3 权限流与 MIUI 特性观察
- 权限允许：授予 `READ_MEDIA_AUDIO` 后 `全部歌曲` 正常扫描展示。
- 权限撤销与重授：执行 `pm revoke com.lemonsleet.minusic android.permission.READ_MEDIA_AUDIO` 并重启 App 后，设备弹出的是 **MIUI 权限管理器界面（前台包 `com.lbe.security.miui`，而非 AOSP `permissioncontroller`）**，语义文本为 `['允许“minusic”访问设备上的音乐和音频？', '拒绝', '始终允许']`。
- 重授后（`pm grant` 并授予通知权限、重启 App）：`全部歌曲` 正常加载（`regrant_has_tracks_ui: True`），且收藏 `1 首`、最近播放 `1 首`、歌单 `1 个 QA-UPG` 在撤权/重授过程中全部保留。
- 提示给后续自动化：在小米 HyperOS/MIUI 上测试权限弹窗时，自动化脚本必须兼容包名 `com.lbe.security.miui`，不能只找 `com.android.permissioncontroller`。

### 5.4 千级曲库性能实测（1042 首规模）
测试样本：设备原有 42 首媒体库音频 + 用 `ffmpeg` 1 秒静音 MP3 模板配唯一 ID3v2.3 标签（TIT2/TPE1/TCON/TALB 编号唯一，确保内容 SHA-256 各异）生成的 1000 首 `qa_perf_*.mp3`，放入专用目录 `/sdcard/Music/qa-task7-perf/`（未触碰主人原有音乐）。
- MediaStore 索引：目录内 1000 个文件经媒体卷扫描后全部进入 `external/audio/media`（查询 `qa_perf_` 计数 = 1000，媒体库总音频行 1042）。
- App 全量扫描入库（计算内容哈希、标签/封面读取、Drift 批量 upsert）：首次扫描在约 **42.9s** 完成（轮询进度由 `已处理 225/1042` 递增到 `1000/1042` 直至完成标识消失）；重启后再次扫描的完成等待观测约 **41.7s**。扫描期间界面显示真实已处理数与「取消扫描」，不伪造百分比。
- **冷启动首屏就绪**（`adb shell am start -W` 的 `TotalTime`，在 1042 首已入库状态下 5 次测量）：
  - 实测值：`[460, 458, 414, 455, 463] ms`；中位数 **458 ms**，最大值 **463 ms**（远小于 SLO `cold_start_p95_ms: 2000`）。
  - 区分说明：该指标为 Activity 首帧绘制完成时间，不等同于后台完整扫描耗时；`TotalTime` 与 `am start` 包含 MIUI 显示合成开销，5 次样本仅作千级规模冒烟，不外推为全机型严格 P95。
- 内存：1042 首加载并扫描完成后前台 `dumpsys meminfo` 的 `TOTAL PSS` 为 **155.9 MB**（其他观测点 157.5 MB，搜索态一度 175.9 MB），均在 SLO `idle_workset_mb: 350` 预算内。
- 搜索正确性与响应：在 1042 首中输入 `0749` 能精确命中 `QA Perf Track 0749`（标签歌手 `QA Perf Artist 50`、专辑 `QA Perf Album 10` 正确），也可命中中文名 `七里` 等。
  - 测量口径诚实说明：本机单次 `uiautomator dump` 耗时均值达 **2,219 ms**（5 次：2238/2242/2201/2213/2202 ms），因此用「输入到 `uiautomator` 轮询发现」的原始时间（约 2.31–2.34s）直接当搜索耗时会严重失真；按 `uiautomator` 快照起始时间折算的首屏命中估算约 **94–124 ms**，但因采样粒度受单次快照开销限制，**不将其当作严格的 SLO `search_first_screen_p95_ms: 250` P95 统计证明**。列表分页（keyset 60/100 条一页）与防抖查询已有 269 项 Flutter 测试覆盖，帧级精确 P95 需用 `gfxinfo`/Systrace 或 Performance Overlay 另行测量。

### 5.5 UI / 适配 / 无障碍矩阵（v3 发布包）
通过 `wm size` / `wm density 420` / `settings put system font_scale` 覆盖，测后在 `finally` 块恢复原有 `Override size: 1080x2400`、`Override density: 420`、`font_scale 1.0`（已核对 `restored_settings` 与测试前一致，TalkBack 已恢复关闭）：

| 配置 | 首页 | 设置页 | 备份页 | 关于页（`版本 0.2.0+3`） | 恢复页（`选择备份文件`） | `RenderFlex overflowed` / 未捕获异常 | 完整可见行菜单按钮 |
|---|---|---|---|---|---|---|---|
| 360dp @ 1.0× | 通过 | 通过 | 通过 | 通过 | 通过（补测 `360dp`） | 0 条 | `48.0×48.0dp` |
| 390dp @ 1.0× | 通过 | 通过 | 通过 | 通过 | 静态覆盖（见注） | 0 条 | 完整可见行 `48.0×48.0` |
| 480dp @ 1.0× | 通过 | 通过 | 通过 | 通过 | 通过（补测 `480dp`） | 0 条 | 完整可见行 `48.0×48.0` |
| 360dp @ 2.0× | 通过 | 通过 | 通过 | 通过 | 静态覆盖（见注） | 0 条 | 完整可见行 `48.0×48.0` |

- 注：矩阵脚本首轮在进入备份页后先按了返回键导致脚本未点到恢复页按钮（属脚本步骤顺序问题），已在 `task7_v3_extra.py` 中修正路径（设置→本地备份与恢复→恢复备份）并在 `360dp` 与 `480dp` 实测到达恢复页且显示 `选择备份文件`、`overflow=0`；`390dp@1×` 与 `360dp@2×` 的恢复页在修复前的上一轮会话（13:05 `matrix_results.json`，同为当时 `0.2.0+3` 构建）已验证 `loaded=True`、`overflow=[]`，且恢复页本身在 `d0a76bf` 中无任何代码改动。
- 关于 uiautomator 底部按钮高度：列表最底部仅露出一半高度的行在 `uiautomator` 中返回被视口裁剪后的可见矩形（如高 21.3dp），非控件自身尺寸缩小；完整可见行的按钮全部实测 `48.0×48.0dp`，Widget 测试亦锁定 ≥48dp。
- **减少动态**：App 代码读取 `MediaQuery.disableAnimationsOf(context)` 与 `platformDispatcher.accessibilityFeatures.disableAnimations`（`floating_nav_bar.dart`、`app_router.dart`、`player_page.dart`）。Android 上 `animator_duration_scale = 0` 对应 Flutter 引擎的 `DISABLE_ANIMATIONS` 特性；实测设 `animator_duration_scale=0`、`transition_animation_scale=0`、`window_animation_scale=0` 后首页正常加载、溢出 0，测后删除自定义覆盖恢复原值；Widget 测试另有停止旋转断言。
- **TalkBack 冒烟**：开启 `TalkBackService` 后 `dumpsys accessibility` 确认服务启用（`service_in_dumpsys: true`），首页语义节点有标签节点存在（8/25 有标签，其余多为容器合并节点），键盘 TAB 后无障碍焦点移动无异常；测后 `accessibility_enabled` 恢复为 `0`、服务列表清空。**未做全程逐句人工听读遍历**，此项如实保留为发布前人工补充项。

### 5.6 格式、后台、媒体键、坏源与断连防外放
- Task 7 当日在 `ae7b51b1` 上执行的集成测试有效通过记录（日志位于 `.tools/minusic-qa/`）：
  - 格式矩阵（`fmt_itest.log`）：`TASK3_FORMATS S-FMT-AAC=playing:1171 S-FMT-ALAC=playing:1205 S-FMT-M4A=playing:1205 S-FMT-OGG=playing:1205 S-FMT-OPUS=playing:1204 S-FMT-WAV=playing:1205 S-U59=playing:1172 S-TAG-MULTI=playing:1189`，`00:12 +1: All tests passed!`（覆盖 AAC、ALAC、M4A、OGG、OPUS、WAV、FLAC（`S-U59`）、MP3（`S-TAG-MULTI`）共 8 种格式全部播放且进度前进）。
  - 坏源恢复（`badsource_clean.log`）：`TASK3_BAD_SOURCE_POSITIONS=16:4985`，`00:16 +1: All tests passed!`（坏源加载失败后恢复原曲与原播放位置）。
  - 后台与系统媒体键（`itest_mediakeys_final.log`）：Home 后台 + `MEDIA_PAUSE` → PAUSED + `MEDIA_PLAY` → PLAYING，`00:33 +1: All tests passed!`。
- 播放/暂停/定位/最近播放：本次在深矩阵 v2 release 包上通过点击曲目真实播放 `QA Perf Track 0749`，约 4 秒后暂停，Mine 页「最近播放」正确生成 `1 首 QA Perf Track 0749`（证明最近播放历史按真实收听计时写入）。
- **输出断连防外放（如实标注）**：Task 7 尝试用 `adb shell am broadcast` 发送 `AUDIO_BECOMING_NOISY` 模拟断连，但受保护广播在 Android 15 上不能由 shell 有效触发给应用，集成测试 `output disconnect pauses and explicit resume works` 在打印 `TASK3_DISCONNECT_READY` 后等待超时未完成（因此本报告不引用那几次失败尝试作为通过证据）。真实 A2DP 蓝牙断连自动暂停与手动恢复已在**同一台设备**的 Task 3 验收中实测通过（`382ba06`，报告 `2026-12-24-flutter-task3-playback-engine.md`），且 Task 7 未修改 `AudioSession`/断连处理代码。**Task 7 未在最终 RC 包上重新插拔蓝牙耳机实测**，列为残余风险而非已测项。

### 5.7 真实 SAF 备份与恢复矩阵（DocumentsUI）
当日早些时候的 `0.2.0+3` release 包在真实系统 DocumentsUI 上执行并留存文件/截图：
- 真实导出：SAF 创建文件 `minusic-20261225-113646.json`（3,116 bytes，`format=minusic-backup, version=1, appSchemaVersion=7`），内容包含重复歌单项（同一 `trackId` 两个不同 `position` 条目 + 第三条曲目项）、收藏、手动分类覆盖（`genreOverrides`）与 13 条最近播放记录（含 `id` 与 `playedAtMs`）。
- 安全备份文件：恢复流程生成 `.safety.json`（`minusic-20261225-114730.safety.json`，2,997 bytes）。
- 取消安全备份：在 DocumentsUI 取消安全备份文件创建后提示「已取消安全备份，未修改任何数据」且不执行替换（`test_cancel_safety.py` / `finish_cancel_safety.py`）。
- 损坏备份：选择 `qa-bad.json`（`format: "broken"`）被格式校验拒绝，不显示确认替换按钮。
- 幽灵 `trackId` 拦截：`qa-ghost.json` 含 `ghost-nonexistent-track-999999`，预览页提示未解析引用并拦截替换（`restore_ghost_blocked.png`）。
- 恢复成功与一次性横幅：真实恢复后返回设置页显示成功横幅与安全备份位置（`settings_after_restore.png`），离开设置页再进入不复现旧横幅（`verify_banner_once.py`）。

### 5.8 合并后发布包权限核查
检查 `app/build/app/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml` 与 `packaged_manifests/.../AndroidManifest.xml`：
- 权限为：`READ_MEDIA_AUDIO`、`READ_EXTERNAL_STORAGE`（`maxSdkVersion=32`）、`POST_NOTIFICATIONS`、`FOREGROUND_SERVICE`、`FOREGROUND_SERVICE_MEDIA_PLAYBACK`、`WAKE_LOCK`、`ACCESS_NETWORK_STATE`（由 `androidx.media3:media3-common:1.4.1` / `media3-exoplayer:1.4.1` 合并引入）与应用私有 `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`。
- **无 `android.permission.INTERNET`**，也无 `MANAGE_EXTERNAL_STORAGE`；已据此撰写准确的 `PRIVACY.md` 与 `LICENSES.md`。

## 6. 测试环境恢复与临时调试文件清理

### 6.1 设备端清理（仅清理 Task 7 自造测试数据，不动主人音乐）
- 删除路径（均经绝对路径核对，只包含 Task 7 生成的测试文件/目录）：
  - `/sdcard/Music/qa-task7-perf/`（1000 个合成 1 秒静音测试 MP3，约 3.9MB）
  - `/sdcard/Music/qa-task7-samples/`（4 个合成测试音频 `QA-ALAC-STEREO.m4a`、`QA-CBR60.mp3`、`QA-LONG60.mp3`、`QA-MULTIGENRE.mp3`）
  - `/sdcard/Music/m0-noidx/minusic-20261225-113646.json`、`minusic-20261225-114730.safety.json`、`qa-bad.json`、`qa-ghost.json`
  - 对应 MediaStore 音频记录：执行 `content delete --uri content://media/external/audio/media --where relative_path='Music/qa-task7-perf/'` 与 `'Music/qa-task7-samples/'`（均返回 0）。
  - `/data/local/tmp/` 下本次创建的临时 UI dump XML（`u.xml`、`u2.xml`–`u6.xml`、`u3.xml`、`u4.xml`、`u5.xml`、`qa_u.xml`、`qa_ui.xml`、`t_ui.xml`、`inst_ui.xml`、`ci_ui.xml`、`m_ui.xml`、`ui_guard.xml`、`final.xml` 等）；系统 `dalvik-cache` 与 `sky.*` 未触碰。
- 回退限制：全部为无个人内容的合成测试数据；千级性能音频如需复测，保留的生成脚本 `E:\deepseek-harness\work-workspace\.tools\minusic-qa\gen_perf1000.py`（固定算法与 ID3 序列）可在数秒内重新生成完全同构的 1000 个文件。
- 清理后核验：MediaStore 音频行回到 38 条、剩余 `qa_perf_`/`QA-` 行 0；`/sdcard/Music/m0-noidx/` 仅剩原有的 `.nomedia` 和 `S-NOIDX.mp3`；`/sdcard/Download` 中主人 11 首音乐文件完整未动；App 内测试歌单与测试收藏已清理，并执行 `pm clear` 重置了包含千首合成离线索引的测试库后重新正常授权扫描——最终 App 首页干净显示主人原有歌曲（如 `01.夜曲` 周杰伦、`nile-dawn`），`HAS_OFFLINE_BANNER: False`、`HAS_QA_LEFTOVER: False`。设备保留安装的是**最终发布候选 `0.2.0+3`（`versionCode=3`，SHA-256 `ABE43B7B...`）**；系统 `wm size`、`wm density`、`font_scale`、TalkBack 均已恢复到测试前状态。

### 6.2 PC 本地调试文件清理与归档
- 已删除（绝对路径前缀均为 `E:\deepseek-harness\work-workspace\.tools\minusic-qa\`）：
  - `perf1000\`（1000 个测试 MP3）、`perf1000.zip`（2,404,822 bytes）、`__pycache__\`、`player_live.png`（0 字节空截图）
  - 无验收价值的失败/超时调试日志：`playback_final.log`（236,860 B）、`disconnect_itest.log`、`disconnect2.log`、`disconnect3.log`、`disc_full.log`
  - 回退限制：日志删除后不可逐字恢复，但对应失败现象与原因已在第 5 节如实说明，正式结论由通过测试与保留的报告支撑；`perf1000` 可由 `gen_perf1000.py` 再生成。
- 已移出仓库（未删除，归档到 `.tools/minusic-qa\_superseded_evidence\`）：`matrix_360_2x_backup.png`、`matrix_480_1x_backup.png`、`settings_base.png`（均被终审后新构建截图取代）。
- 仓库 `docs/qa/evidence/task7/` 只保留 13 张与验收断言直接关联的截图，并已在 `docs/qa/evidence/MANIFEST.md` 逐一登记；中间机器可读 JSON 结果保留在 `.tools/minusic-qa/*.json` 备查。

## 7. 未覆盖项与残余风险（诚实清单）

1. **API 26–34 实体机未测**：仅 Android 15（API 35）真机；`minSdk=26` 的 `versionCode` 分支已做版本判断并通过 `:app:lintDebug` / `:app:lintRelease`（`NewApi` 检查通过）和 JVM 编译，但未在 Android 8.0 真机运行。
2. **TalkBack 仅冒烟非全程听读**：验证了服务绑定、语义标签与基础焦点移动，未做 30 分钟以上人工听读导航验收。
3. **断连硬件复测**：最终 RC 包未重插蓝牙耳机实测（shell 无法发 `AUDIO_BECOMING_NOISY`）；依赖 Task 3 同设备真实 A2DP 断连通过记录与未改动的播放断连代码。
4. **性能统计口径**：`uiautomator` 单次快照开销约 2.2s，无法测量严格 P95 搜索/滚动帧耗时（需 Systrace/`gfxinfo`/Flutter Timeline）；冷启动为首帧时间，全量 1042 首哈希+标签扫描约 42s（大文件哈希在扫描线程执行、不阻塞首帧）；24 小时长稳浸泡（`soak_hours: 24`）与万首曲库未测。
5. **非阻断 Minor（经独立复核确认不影响 RC）**：
   - 读取原 `addedAt` 再取消收藏的两步操作非单事务（有 `_busy`/`_favoritePending` 防重入及恢复时 `insertOrIgnore` 保护，极低概率并发下回退 `now()`）。
   - `playlists` 名称查重位于应用层事务内而非 DB 唯一索引（单 isolate Drift 串行事务有效；为保持 `schemaVersion=7` 不变更表结构，作为后续 schema 演进项记录）。
   - `sort_sheet.dart` 标准单选语义下再次点击当前已选项不会自动关闭面板；`playlist_picker_sheet.dart` 重复提示在 TalkBack 整行合并播报的具体听感未人工耳测。
   - `addToPlaylist` 未纳入 `_favoritePending` 互斥（极端并发下与在途收藏撤销的提示文案可能互相覆盖，不影响收藏数据本身）。
6. **既有编译提示未改**：`compileSdk = 35` 而插件 `integration_test` / `sqflite_android` 提示建议 SDK 36（仅警告，所有构建/测试/Lint 通过；不在 RC 阶段贸然升 `compileSdk` 引发新工具链变动）；测试日志仍有 Drift 测试装置多实例警告（测试隔离装置已知提示，非线上逻辑）。

## 8. GitHub Actions 远端 CI

| Run ID | 提交 | 结果 | 说明 |
|---|---|---|---|
| `51705596229` | `d224c0d` | success | https://github.com/lemonsleet/minusic/actions/runs/51705596229 （发布前小修与初版签名门禁 CI 全绿） |
| `51747470659` | `d0a76bf` | **success（首次即全绿）** | https://github.com/lemonsleet/minusic/actions/runs/51747470659 ；`gh run watch 51747470659 --exit-status` 实测退出码 0，`status=completed, conclusion=success`；`build_runner`、`format`、`analyze`、`flutter test`、`./gradlew testDebugUnitTest`、`flutter build apk --debug` 全部 ✓（证明无 release keystore 的 CI 环境 debug 构建完全不受签名门禁影响）。 |

> 紧随 `d0a76bf` 的文档与证据收口提交为纯 Markdown/PNG 变更（不改任何代码或构建配置），按仓库既有惯例（如 `04e073a`、`4af1e93`）在提交说明中使用 `[skip ci]`，代码门禁以 `d0a76bf` 的 `51747470659` 为最新验证基线。

## 9. 下一步（交维护者决策）

1. 维护者审阅本报告、`RUNBOOK.md`、`PRIVACY.md`、`LICENSES.md` 与版本说明 `0.2.0.md`。
2. 如需人工补充验收： TalkBack 全程听读（可选蓝牙耳机断连在 RC 包复测一次）。
3. 经维护者批准后，才可执行合并到 `main`、打 tag（如 `v0.2.0`）与正式发布分发。