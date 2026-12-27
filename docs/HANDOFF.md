# 项目跨会话交接

> 更新时间：2026-12-27。任何 Agent 接续前先读本文件、`docs/STATUS.md`、`docs/INDEX.md` 与 `AGENTS.md`，再按任务读对应权威文档。

> **最新分支交接（2026-12-27，`design/prototype-align-v112`）**：已按维护者「按照原型设计图样式修改代码…tabbar模块的先不要做」从 `main` `f3e965a` 切出并完成非 Tab 栏原型视觉与 v1.12 Toast/Dialog 落地：曲库/搜索原位几何与吸顶搜索/范围条/去排序、歌曲行封面律动与暂停静态波形、分类四宫格与歌手圆图、歌手/专辑共用沉浸详情、240dp `VinylTurntable` 播放页（非底栏）、歌曲菜单原地开关、双通道 Overlay Toast 与 `AppDialogShell` 全应用迁移（移除旧撤销/内嵌横幅，废弃 4 文件先归档 `E:/deepseek-harness/_archive/2026-12-27-lmp-non-tabbar-cleanup/` 再 `git rm`）。**Tab 栏未碰**：`floating_nav_bar.dart`、`app_shell.dart` 对 `main` 0 diff。本地 Flutter 3.50.4 实测 `format` 0 changed、`analyze` 0 issues、`flutter test` **341/341**、`python scripts/validate_design.py` exit 0、`node scripts/overlay_behavior_check.mjs` 8/8 通过。完整证据与未测边界见 `docs/qa/reports/2026-12-27-prototype-align-non-tabbar.md`。后续更新（同日实机测试完成）：已在小米 2201122C（Android 15）用 `adb install -r`（官方 release 签名 `8b819e…`）完成实机测试，53/53 有效断言通过，并修复实机发现的 3 个缺陷（搜索键盘收起导致搜索框漂移→`OverflowBox` 固定滚动视口；删除歌单完成 Toast 被 `context.go` 路由切换清掉→跳转后 postFrame 发 Toast 并加 TDD 测试 `playlist_delete_toast_test.dart`；播放页图标按钮重复语义节点→合并为单个 Semantics）和菜单「手动分类/选择歌曲」字面。全量本地测试 **343/343**、analyze 0 issues。证据在 `docs/qa/evidence/2026-12-27-non-tabbar/`（`device_results.json` + 24 张 PNG），报告 `docs/qa/reports/2026-12-27-device-test-non-tabbar.md`。设备已恢复原浅色主题、临时歌单已清零、播放已暂停；临时脚本已归档到 `E:/deepseek-harness/_archive/2026-12-27-lmp-device-test-scratch`。下一步：维护者评审分支并决定合 `main` 时机；Tab 栏三态留导航模块；TalkBack 真机读屏与壁纸取色仍待测。

## 1. 当前唯一工作状态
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
- **文档已同步范围**：根 `AGENTS.md`（消除 §1.2 禁止暗色/多语言/专辑页提前实现等过时禁令）、`REQUIREMENTS.yaml`（修复 REQ-005/007/016 重复键并用纯 stdlib 脚本 + PyYAML 双验）、`CHANGES.md`、`FUTURE-PAGES.md`、`ARCHITECTURE.md`、`INDEX.md`、`approved.md`、`IMPLEMENTATION-HANDOFF.md`、`STATUS.md`、本文件、`CHANGELOG.md` 与 `scripts/validate_design.py`（新增 YAML 重复键与关键 P0 项校验）。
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