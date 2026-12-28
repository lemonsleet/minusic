# 项目跨会话交接

> 更新时间：2026-12-28。任何 Agent 接续前先读本文件、`docs/STATUS.md`、`docs/INDEX.md` 与 `AGENTS.md`，再按任务读对应权威文档。

## 1. 当前唯一工作状态
- **main 健康修复批次 C（本地分支 `batch-c-library`，自 `main` `d2f580d` 切出，未推送/未合并）**：① 来源状态值域拆分——授权状态 revoked/removed 只能由重新授权/重新添加/成功整源对账清除，单文件重扫与 retryFailures 不洗整源状态；对账结果 online/partial/offline 由文件 availability 推导，1 个文件离线只使整源 partial 且其余文件仍可播/可作 primary；removeSource 文件标 `removed`（不再混标 revoked），播放门禁同步认 removed；备份恢复预览待授权来源含 revoked+removed。② 手动分类——确认保存自动分类结果落库固化为 genre_overrides（批量确认不再跳过），unclassified 与预置流派互斥（保存归一 + effective CTE/查询/计数三处防御 legacy 混存），未分类不混入已明确分类。③ 原生 LibraryBridge——requestId==null 报错后立即 return 只回复一次，cancelled 在任务结束清理且不记录非活跃请求，scanMediaStore 投影 RELATIVE_PATH 仅 SDK>=29、API 26–28 回退 _data 路径解析（纯规则抽至 `LibraryBridgeRules.kt` 并新增原生单测）。权威口径已同步 `docs/arch/DATA.md` §3.6 与 §4 分类条。验证边界：本机 Flutter 3.50.4 工具链未就绪，format/analyze/flutter test/原生单测未实跑，仅静态自检（sqlite 验证未分类 SQL）；工具链就绪后须补跑并更新本条。
- **批次 B 播放 P0（2026-12-28，本地分支 `batch-b-playback`，自 `main` `d2f580d` 切出，未推送/未合并 main）**：① 底层 `JustAudioPlayer.play()` 不再 unawaited，等平台确认起播、失败显式抛错；gateway play 代次过期/无音源显式失败。② 控制器意图代次与已提交 `_activeRequestId` 分离，点歌来源/加载/起播失败不污染当前曲，旧曲 position/completed 继续送达；seek/setMode 不占用加载代次，loading 中 seek 在新曲起播前生效、切模式经 rebase 生效；discard 恢复被过期加载替换的旧源与位置。③ `_needsAudioLoad` 成功起播后才清除；`restore()` 预载音源写 MediaItem、片尾位置归零、预载失败保留待加载可重试。④ deviceLost/focus 事件不按曲目过滤，起播前复查，loading 中拔耳机只提交暂停态不外放；duck 只降音量（×0.2）不暂停。⑤ 队列：手动曲为当前时切回非随机模式游标按条目重映射；队列编辑串行执行保连点顺序；`undoQueueEdit` 只撤销最近一次编辑（`lastManualEditId` 随队列快照持久化，旧快照兼容）。本地实跑 format 0 changed、analyze No issues、全量 test 377/377（播放相关 63 项）；**真机未测**。与报告不符项：无（各项均在代码中证实存在后修复；`undoQueueEdit` 按要求保留）。
- **批次 D（本地未推送）**：`batch-d-ui` 自 `main d2f580d` 切出，修复 11/12/P2（搜索恢复、契约组件、转场/飞行/底栏、riverpod_lint、CI format 纯检查，版本 0.2.0+8）；698e21f 111 文件冻结清单、恢复/取代/残余与 P2-3 未修路径见 `docs/qa/reports/2026-12-28-main-health-batch-d.md`。真机未测，未合并 main、未删分支，待 Lily review 集成。
- **main 事实更正**：Tab 栏（5637654）、歌曲编辑/大黑胶（c8852a5）、v1.13 原型（a89e12c）均已合入 `d2f580d`；下文「未提交/未合并/待验收分支」为 2026-12-27 当时状态，已被此条取代。`698e21f` 被 `-s ours` 丢弃。
- **批次 A 数据层 P0（2026-12-28，本地分支 `batch-a-data`，基线 `d2f580d`，未推送）**：歌手 id 改规范化名聚合（不再拼单曲哈希）；track 独立稳定 ID，重扫经 `audio_files.id/track_id` 定位并更新 `identity_key`；Drift v9 新增 `audio_files.track_id` 与 `tracks.scanned_*`，迁移一次性合并拆分歌手/裂曲并迁移收藏/歌单/分类/历史/歌词/播放快照引用；清空歌手恢复标签原值（编辑页「恢复标签歌手」），歌词三态；备份新增 `trackMetadata` 段、`appSchemaVersion` 对齐 DB 9 并接受 7–9；DB 防降级守卫 + 启动提示页。验证：format 0 changed、analyze 0 issues、test **382/382**、validate_design 基线 6 项 prototype 失败；未真机。集成注意：与批次 C 同改 `library_dao.dart` 等文件，冲突由协调者处理；既有测试中以 identityKey 冒充 trackId 的引用已改为 `stableTrackIdForFile(...)`。
- **本轮修订（未提交，独立 worktree）**：`feat/tabbar-prototype-parity`（worktree `E:\deepseek-harness\work-workspace\local-music-player-tabbar`，自 `main` `673e675` 切出）只做 Tab 栏/播放页底部控件与入场过渡。首版 versionCode 5 已于 20:06 实机安装并获维护者反馈，20:19 修订：① 非播放页点小唱片——正在播放只打开播放页不暂停；暂停/错误/设备断开且已有当前歌曲时先恢复播放该曲再打开；无当前歌曲时按当前模式从全部音乐起播再打开；加载/定位中不重复触发；曲库为空只打开空播放页；② 播放页不再显示小唱片/封面/进度环，改为 56dp 纯色 accent 播放/暂停按钮（白色图标）；③ 新增 420ms 小唱片移动放大成为播放页大唱片的飞入变形（原锚点同时变为纯色按钮，飞行期间真实大唱片隐藏且不进入读屏，减少动态跳过飞行；返回暂不反向飞回）。本地 `flutter analyze` 0 issues、`flutter test` **359/359**、`validate_design.py` exit 0；另修复小唱片上半圆超出 62dp 父容器导致点按不命中（外层命中区扩为 90dp + 回归测试）。最终 `0.2.0+7`（versionCode 7）已于 20:48 覆盖安装到 Xiaomi 2201122C，真机验证暂停态点小唱片后 `AudioTrack state:started`、进入播放页且底部为纯色 accent 按钮（证据 `docs/qa/evidence/2026-12-27-tabbar/02_v7_paused_tap_enters_player_solid_button.png`）；飞入动画中间帧/减少动态/TalkBack 未逐项真机验证。详见 `docs/superpowers/plans/2026-12-27-tabbar-prototype-parity.md` 与 `docs/qa/reports/2026-12-27-tabbar-prototype-parity.md`。待维护者决定不可播曲目入队口径、是否需要返回反向飞回，以及与 `design/prototype-align-v112` / `design/prototype-sheet-edit-vinyl` 的集成顺序。
- **新增已推送待验收分支**：`design/sheet-song-edit-player`（自 `main` 切出，歌曲编辑/歌词导入、BottomSheet 面板内下拉、歌曲详情与黑胶播放页重做），代码与证据已推送并通过 CI（run 52089362265）和 Android 15 真机实测；自包含交接见 `docs/qa/reports/2026-12-27-sheet-song-edit-player.md` 与方案 `docs/superpowers/plans/2026-12-27-sheet-song-edit-player-redesign.md`。`main` 合并与 tag 仍需维护者当次批准。

- **主干 `main` 已合入最新两组工作**：① v1.11.0「我的 + 设置」组 Flutter 实现（原 `design/mine-settings-v111` 分支，含外观/明暗/材质/配色、流派/专辑页、多语言、淡入淡出）；② v1.12.0 弹窗系统设计定稿与 Flutter 实施计划（原 `design/toast-dialog-system` 分支）。本地与远端目前仅保留 `main` 分支，其余分支均已按维护者 2026-12-27 指令清理。
- **v1.11.0 Flutter 落地范围与未闭合边界**：「我的」2-2-2-1 卡、流派原始标签聚合与详情、专辑沉浸详情（44% 头图/封面取色/批量/页内搜索）、设置 4 组卡片与多语言/淡入淡出/外观材质壁纸色已写入 `app/lib`（详见 `docs/STATUS.md`）。未闭合：根 `/library`、`/mine` 的 Tab 栏纯图标胶囊/R34 底座与 `/player` 底栏小唱片化三态仍沿用旧 `FloatingNavBar` 分支；`/genres`、`/artists` 列表与歌手沉浸详情未改。
- **弹窗系统 v1.12.0（设计已批准合入 `main`，Flutter `app/lib` 尚未落地）**：重要 Toast 顶部悬浮（状态栏下 8dp、左红条卡、亮白暗 `#24323B`、不自动消失、×/横滑/恢复收起、不拦截系统返回）+ 消息 Toast 底部悬浮（小唱片上方 124dp、设置页 32dp、键盘上 8dp，24dp 胶囊、3s/带查看 4.5s 自动消失、默认无撤销），全部走 Overlay 浮层不占文档流，废止文档流内嵌错误横幅；Dialog 明暗四套模板（≤320dp、R24、48dp 双按钮、默认焦点取消、busy 锁关闭、框内报错不外溢）。规格：`docs/superpowers/specs/2026-12-27-toast-dialog-system-design.md`；实施计划（`review`，开工前先确认 §2 D1–D4）：`docs/superpowers/plans/2026-12-27-toast-dialog-overlay-implementation.md`。注意实施前先把计划基线从「切新分支」微调为基于当前 `main`，并把新设置/外观页反馈一并纳入迁移。
- **tag、GitHub Release、正式分发仍冻结**，需维护者当次批准。

## 2. 工具链与本地环境事实（避免踩坑）
- SDK：Flutter 3.50.4 / Dart 3.14.4，位于工作区 `.tools/flutter-3.50.4`（默认 `pwsh` PATH 里没有 `flutter`/`dart` 命令，需用绝对路径 `E:\deepseek-harness\work-workspace\.tools\flutter-3.50.4\bin\flutter.bat` 与 `dart.bat`；旧 3.35.7 保留在 `.tools/flutter`）。
- **多会话/后台测试踩坑（2026-12-26 实测）**：PowerShell 后台任务被 `job_kill` 或包装进程被杀时，子进程 `flutter_tester.exe`、`dartvm.exe`（`flutter_tools.snapshot test`）、`dartaotruntime.exe`（`frontend_server`）可能继续存活并**锁住 `app/build/native_assets/windows/sqlite3.dll`** 或占用测试端口，导致后续测试假死、10 分钟超时或 DLL 删除失败。重跑测试前先清理残留 `flutter_tester` 及测试 `dartvm` 进程并用独占打开 DLL 验证无锁。
- **测试 teardown 顺序（2026-12-26 实测）**：`testWidgets` 的 `postTest` 不变量检查先于 `addTearDown` 运行；带 Drift `.watch()` 的页面测试若只 `addTearDown(db.close)` 而先 `container.dispose()` 或不卸载 widget 树，会卡死或报 pending timer。所有相关测试 harness（`settings_page_test`、`app_shell_test`、`backup_app_router_test`、`backup_pages_test`、`widget_test`、新增专辑/外观测试）已统一为 LIFO 顺序：**先 `pumpWidget(SizedBox.shrink())` 卸载 + `pump(100ms)`，再 `container.dispose()` / `router.dispose()`，最后 `db.close()`**。测试 `MaterialApp`/`MinusicApp` 已显式指定 `locale: Locale('zh')` 或 `localeOverride`（因测试平台默认 `en_US` 会命中官方生成的 `en` locale）。
- Android：Gradle 9.5.0 + AGP 9.3.1 + KGP 2.4.20 + `compileSdk 37`。**原生 Gradle 构建必须设 `JAVA_HOME=E:\deepseek-harness\work-workspace\.tools\jdk-21`**；建议 `GRADLE_USER_HOME=E:\deepseek-harness\work-workspace\.tools\gradle-upgrade-home` 避免守护进程争用（详见 `docs/eng/SDK-UPGRADE-3.50.md`）。
- `GeneratedPluginRegistrant.java` 为 gitignored 生成文件：release 构建前须跑带 pub 的 `flutter build apk --release` 重写，避免 dev 依赖 `integration_test` 混入 release 编译失败。
- 项目代码保留 `package:flutter/material.dart` 并加行级 `// ignore: deprecated_member_use`（Flutter 3.50 库级弃用指向 `material_ui`，未立项迁移）。

## 3. 已合入主干与历史证据（仅作历史追溯）
- `main` 已含 M1 Task 1–7、M1.1、Flutter 3.50.4 升级（Gradle 9.5.0 / AGP 9.3.1 / JDK 21 构建门禁）与 22 个项目级 skills。
- `f2d3b8d` 历史结果：287/287 Flutter 测试、原生 `testDebugUnitTest lintDebug lintRelease`、release APK 构建与证书校验、CI `51890863121` success。**这些数字属于 `f2d3b8d`，不代表当前分支**。完整命令与退出码见 `docs/eng/SDK-UPGRADE-3.50.md` 与 `docs/qa/reports/2026-12-25-m11-ux-firefighting.md`。

## 4. v1.11.0 当前实现进度与同步状态
- 本分支已完成：我的页 2-2-2-1（7 卡骨架/叠放封面/规格字级）、原始标签流派页与详情（`raw_tag_value` 原文聚合）、专辑列表与 REQ-014 沉浸详情、设置 4 组卡片与关于原地展开、282 条三语文案（官方 `gen-l10n` 生成、孤儿 `app_localizations_zh_Hant.dart` 已删）、淡入淡出包络（起播/暂停/防外放/并发序号保护）、外观页材质与壁纸（Repository 取色 + 对比度归一 + 青瓷回退）。
- 底栏三态进度：精确 `/settings` 无底栏（留白 32dp）；除根 `/library`、`/mine` 与 `/player` 外的非设置页均已切换为 `mode-fab`（仅 56dp 小唱片 + 进度环、仅播放旋转、无底槽与侧槽）；根 Tab 栏样式与 `/player` 底栏暂留共享旧壳（与首页/播放页模块协调）。
- **文档已同步范围**：根 `AGENTS.md`（已收敛为常驻指挥规则、授权红线与文档指针，原 §1.2 禁止暗色/多语言/专辑页提前实现等过时禁令随旧范围缓存一并移除，P0 范围以 `PRD.md` 为准）、`REQUIREMENTS.yaml`（修复 REQ-005/007/016 重复键并用纯 stdlib 脚本 + PyYAML 双验）、`CHANGES.md`、`FUTURE-PAGES.md`、`ARCHITECTURE.md`、`INDEX.md`、`approved.md`、`IMPLEMENTATION-HANDOFF.md`、`STATUS.md`、本文件、`CHANGELOG.md` 与 `scripts/validate_design.py`（新增 YAML 重复键与关键 P0 项校验）。
- **仍未同步/未实现**：首页圆形改版、播放页新版视觉、`/genres` 与 `/artists` 列表样式与歌手沉浸详情、根 Tab 栏 R34 底座纯图标化与 `/player` 底栏；旧手动脚本 `scripts/prototype_behavior_check.js` 未改（含旧断言、未接 CI）。

## 5. 真机与发布边界
- Flutter 3.50.4 升级与 v1.11.0 新实现均**未做 Android 15 真机安装与听感/壁纸/多语言实测**；旧 `0.2.0+4` 真机结论不能替代。千级曲库、SAF 全链路、TalkBack、实体耳机断连未重测。
- 装机受小米系统限制：先尝试自己点击同意，做不到就停下告知维护者，等回复后再装。
- tag、GitHub Release、正式分发继续冻结，等维护者当次批准。

## 6. 下一步
1. 本分支修复提交 `8e89aae` 的 GitHub Actions [CI 51945796505](https://github.com/lemonsleet/minusic/actions/runs/51945796505) 已实跑 **success**（后续纯文档同步提交用 `[skip ci]` 不触发新 run）。后续若有代码改动推送，继续用 `gh run list --branch design/mine-settings-v111 --limit 3` 核对其 CI 结果。
2. 维护者决定是否合入 `main`（需当次批准）与是否安排 Android 15 真机 dogfood（壁纸色/深浅切换/毛玻璃与拟态/繁体跟随系统/暂停淡出与断连听感）。
3. 后续模块按各自已批准方案推进：首页圆形与根 Tab 栏（含 R34 底座、纯图标胶囊、进度环与小唱片仅播放旋转全局收敛）、`/player` 播放页新视觉与三态底栏、歌手详情/歌手列表公共模板（复用已抽出的 `CategoryCoverCard`、`CircleBrowseItem`）、分类页四宫格卡片复用。
4. 多 Agent 并行规范 `docs/eng/MULTI-AGENT-WORKFLOW.md` 与波次计划仍 `review` 待批准；批准前不按该规范派发实现任务。