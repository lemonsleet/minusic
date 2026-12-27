---
id: QA-PROTOTYPE-ALIGN-NON-TABBAR-20261227
title: 非 Tab 栏原型样式对齐与 v1.12 弹窗 Flutter 落地验证报告
status: completed
owner: 项目维护者
version: 1.0.0
updated: 2026-12-27
supersedes: null
tags: [qa, flutter, prototype, overlay, non-tabbar]
---

# 非 Tab 栏原型样式对齐与 v1.12 弹窗 Flutter 落地验证报告

## 1. 关联与边界

- 功能/问题：维护者指令「音乐播放器项目，从主分支新建一个设计修改分支按照原型设计图样式修改代码，务必保证代码按照原型图样式实现，tabbar模块的先不要做」。
- 分支：`design/prototype-align-v112`（从 `main` `f3e965a` 切出）；实施计划：`docs/superpowers/plans/2026-12-27-prototype-align-non-tabbar.md`。
- 设计依据：`docs/design/prototype.html` v1.12.0、`DESIGN.md`、`PAGES.md`、`IMPLEMENTATION-HANDOFF.md`、已批准弹窗规格 `docs/superpowers/specs/2026-12-27-toast-dialog-system-design.md`。
- **明确未做（按要求保留）**：Tab 栏模块与底部壳层——`app/lib/shared/widgets/floating_nav_bar.dart` 与 `app/lib/core/router/app_shell.dart` 相对 `main` 为 **0 字节 diff**（`git diff main -- ...` 输出为空）。R34 贝塞尔底座、纯图标胶囊 Tab、`mode-tabbar/mode-fab/mode-off` 全局收敛及 `/player` 底栏显隐均未改。

## 2. 测试环境

- 操作系统：Windows（win32），本地会话工作区 `E:/deepseek-harness/work-workspace/local-music-player`。
- Flutter 3.50.4 / Dart 3.14.4：`E:/deepseek-harness/work-workspace/.tools/flutter-3.50.4`。
- 浏览器原型侧验证：无头 Chrome（CDP `1.3`，`--headless=new`），Node v22.19.0 内置 `fetch` / `WebSocket`。
- 生成时间：2026-12-27（本地 Asia/Shanghai）。

## 3. 自动门禁实跑证据（本轮真实命令与退出码）

| 门禁命令（在 `app/` 执行，特别注明除外） | 结果 | 退出码 |
|---|---|---|
| `dart format --output=none --set-exit-if-changed lib test` | `Formatted 166 files (0 changed)` | 0 |
| `flutter analyze --no-pub` | `No issues found!` | 0 |
| `flutter test --no-pub` | `All tests passed!`（**343/343** 通过（含实机后新增的键盘视口不漂移与删除完成 Toast 回归测试），包含既有用例与新增弹窗/黑胶/对照测试；不沿用历史 314 数字） | 0 |
| 仓库根 `python scripts/validate_design.py` | `DESIGN VALIDATION PASSED` | 0 |
| 仓库根 `node scripts/overlay_behavior_check.mjs` | JSON `passed: 8, failed: 0`（顶部/底部双槽独立共存不重叠、底距 124px/设置 32px、列表位移 `deltaY=0`、关顶部不影响底部、Dialog 宽 320 圆角 24 双按钮高 48 等宽） | 0 |
| `git diff --check` | 无空白错误（提交前复核） | 0 |

远端 CI：代码提交 `2a17acd` 推送后触发的 GitHub Actions [flutter-ci run 52065335259](https://github.com/lemonsleet/minusic/actions/runs/52065335259) 实跑 **success**（6m23s，全部步骤 ✓：官方 `gen-l10n`、`build_runner`、format `--set-exit-if-changed`、`flutter analyze`、`flutter test`、原生 `gradlew testDebugUnitTest`、`flutter build apk --debug`）。

## 4. 原型样式落地对照清单

| 模块 | 落地实现 | 验证锚点 |
|---|---|---|
| 曲库 `/library` | 「所有音乐」24/800 标题；吸顶全宽搜索框入口（52dp 高、R16、354dp@390dp 宽、不透明底、吸顶后 1dp 分隔线）；移除筛选/排序 Chips 与排序面板；固定标题序；歌曲行新样式与当前曲封面律动；底部留白 122+安全区 | `prototype_parity_test.dart`（354dp 宽、52dp 高）与 `browse_pages_test` |
| 曲库→搜索原位几何 | 曲库与搜索共用 `SearchBarShell` 与 `SearchWrapHeaderDelegate`（extent 74dp 精确对应原型 52+10+12）；点击曲库搜索框传入受限滚动偏移（`clamp(0, titleBlockHeight)`） | 自动化测试实测未滚动与吸顶两种状态下搜索框 `left/top/width/height` 偏差 ≤1dp；左图标变返回，返回曲库恢复滚动 |
| 搜索 `/search` | 左侧返回、清除按钮 48dp；下方横滑范围条 `全部/歌曲/歌手/分类/歌单/多选`（40dp 视觉胶囊、48dp 热区、8dp 间距、右缘 32dp 渐隐且滚到底消失）；空词按原型分组展示；无结果 `没有找到「…」` + 提示 + 清除；非歌曲范围禁用多选；返回保留查询/范围/滚动 | `prototype_parity_test.dart` 与 `browse_pages_test` |
| 歌曲行 `TrackTile` | 左右 6dp/上下 9dp 内边距、最小高 62dp、44×44 R9 封面、11dp 间距、曲名 15/600 两行、副行 `歌手 · 流派1 / 流派2` 12sp、时长 11sp 等宽数字；当前曲封面 50% vinyl 遮罩 + 4 根 3dp 律动条（1s 周期错相位；暂停/减少动态静态 `0.3/0.8/0.55/1`）、accent 曲名、读屏状态，无「当前播放」文字徽标 | `track_tile_test.dart`（律动帧间变化、暂停静态、减少动态静止、48dp 菜单热区、360dp 2× 不溢出） |
| 分类页 `/genres` 与流派页 `/tag-genres` | 复用 `CategoryCoverCard`：88dp 高、12dp 内边距与卡距、60×60 2×2 拼贴（2dp 格缝、`accentSoft` 底、缺格 14dp 音符兜底）、名称 15/700、`N 首去重歌曲` 12/600 accentFg、代表曲名（未分类「保留文件原始空标签」/未标注「原始流派标签为空」）、18dp 箭头；同尺寸骨架；DAO 新增 `artworkRefs`/`representativeTitles` 派生且保留全部 9 预置分类+未分类（不删已确认分类，0 计数分类仍返回） | DAO 数据测试 41/41 通过；`prototype_parity_test` 实测卡高 88dp、拼贴 60dp |
| 歌手 `/artists` 与专辑 `/albums` | 共用 `CircleBrowseItem` 去卡片圆图网格：120×120dp 正圆代表封面、下方居中 14/600 名称、外框 156dp、列距 12 行距 20、未知置后、无曲数副行、2.0× 单列与同尺寸圆图骨架；去掉歌手页内旧搜索框，补 12sp 说明文案 | `browse_pages_test` 与 `prototype_parity_test` 2.0× 无异常 |
| 歌手/专辑沉浸详情 | 共用 `ImmersiveTrackDetailView`：44% 屏高头图从 `y=0` 起与状态栏重叠（`AnnotatedRegion` 浅色状态栏图标）、左上/右上 48dp 白圆吸顶按钮（`viewPadding.top + 8`）、封面色相直方图加权取色 `cTop/cHero/cMid/cBtm` 固定全屏渐变到屏幕最底且与头图底 scrim 的 `cHero` 接缝连续、居中 26/800 名称、按当前模式「播放全部」+ 52dp 批量圆钮、内联暗半透批量面板（0 选禁用两提交、全选/清空/退出、加入歌单/加入当前队列结果走 Overlay Toast）、页内独立搜索（48dp R999 白胶囊 + 取消，空词下方零内容、系统返回先收搜索并归还焦点）；移除旧底部悬浮白批量卡、深色行卡片与页内反馈横幅 | `album_detail_page_test` 与 `prototype_parity_test`（头图 top=0、高=44% 屏高、0 选禁用、空词搜索零内容） |
| 播放页 `/player`（非底栏） | 顶部返回+「正在播放」→ 居中曲名 22/700 与歌手副行 → 240×240 拟物 `VinylTurntable`（金属拉丝 SweepGradient 唱盘、91%–96% 频闪刻度、4.3px 周期同心纹黑胶仅播放 24s 旋转且暂停冻结角度续转、不旋转高光与主轴、36% 封面标签或默认陶土 `MINUSIC / 33⅓ RPM · SIDE A` 标签、SVG 精确坐标 `(212,37)` 轴心与弯曲唱臂管 `-12°/+10°` 320ms、状态 LED、`33⅓ RPM` 字、无方形机箱、装饰读屏排除与「黑胶唱机，正在播放/已暂停」语义）→ 间距 112dp 单模式/收藏/更多行（四态不同图标、模式选中 accent 小点、轻操作原地反馈无横幅）→ 0 间距紧贴进度滑杆与时间行；播放错误/断连/通知拒绝走顶部重要提示卡（不随进度 tick 重弹手动关闭项） | `vinyl_turntable_test`（24s 旋转、暂停冻结、恢复续转、减少动态不转、唱臂 ± 角）、`app_shell_test`（转盘 240、滑杆顶=控制行底、时间行顶=滑杆底、错误/断连顶部卡重试/继续不位移列表） |
| 歌曲菜单 | 标题为歌曲名+关闭；顺序对齐原型：收藏/下一首播放/添加到队列（前三项 `checked` 语义原地开关、勾选图标与状态文案切换、不自动关菜单、无撤销横幅无 Toast、可再点取消经 `undoQueueEdit`）→ 加入歌单/手动分类/选择歌曲/歌曲信息 | `prototype_parity_test` 验证菜单不关、无撤销/Toast、队列添加与取消命令计数 |
| v1.12 Toast & Dialog 系统 | `AppOverlayColors` 明暗两套 token 注册进亮/暗主题（深色 Toast `#24323B`）；双槽位 Notifier（3s/4.5s、50ms tick 保证假时钟精确、暂停/生命周期/模态抑制不补发、去重集合上限 32）；Overlay 根宿主 `AppOverlayHost`（位于 root Navigator 之上，路径变化清旧底部消息 Toast，设置路径 32dp 其余 124dp 叠安全区与键盘）；`AppDialogShell`（≤320dp、R24、48dp 等宽双按钮、默认聚焦取消、busy 禁返回/遮罩与菊花、键盘上 16dp、框内错误不外溢）；`showPlaylistNameDialog`/`showConfirmDialog` 升级，全 `app/lib` 业务文件 **0** `UndoFeedback`/`InlineFeedbackBanner`/`undoControllerProvider` 引用 | `test/core/theme/app_overlay_colors_test.dart`（对比度 ≥4.5 校验）与 `test/shared/overlay/` 共 22 项测试通过 |

## 5. 实施过程中的关键修复记录（已写入自动测试防回归）

- 移除在 `MaterialApp.router.builder` 内直接挂 `ListenableBuilder(listenable: router.routerDelegate)` 的做法（会在 Router 构建期收到同步通知触发 `setState during build`），改为 `AppOverlayHost` 内 `Listenable` 监听 + `SchedulerPhase.persistentCallbacks` 判断（构建期延迟 postFrame setState）配合纯 getter `locationReader`。
- 根 Overlay 位于 Navigator 之上时子树无 `Overlay` 祖先，Toast 卡内关闭按钮去掉 `Tooltip` 改显式 `Semantics(label, button)`，避免 `No Overlay widget found`。
- 可暂停消息计时器改用 `Timer.periodic` 扣减剩余毫秒（`DateTime.now()` 不随测试假时钟推进），Notifier dispose 时取消计时器。
- 顶部/底部重要提示与设置页生命周期处理改用 `WidgetsBindingObserver` 替代 `AppLifecycleListener`（避免测试注入非标准生命周期跃迁断言）。
- 测试清洁与进程回收教训（供后续会话注意）：Drift `.watch()` 页面/面板未先 `pumpWidget(SizedBox.shrink())` 卸载就调用 `db.close()` 会无限挂起；Windows 下 `spawnSync` 超时只杀 `cmd.exe` 会遗留 `flutter_tester.exe`/`dartaotruntime.exe` 锁定 `app/build/native_assets/windows/sqlite3.dll`，重跑前需按进程名清理并用独占打开 DLL 验证解锁。

## 6. 废弃文件与回退

- 已在 `git grep` 确认 0 引用后 `git rm` 4 个文件：`undo_controller.dart`、`inline_feedback.dart`、`undo_controller_test.dart`、`sort_sheet.dart`（排序功能已被设计正式移除）。
- 删除前已完整复制归档至 `E:/deepseek-harness/_archive/2026-12-27-lmp-non-tabbar-cleanup/`（保留相对目录结构）。
- 回退命令：`git checkout f3e965a -- app/lib/shared/feedback/undo_controller.dart app/lib/shared/widgets/inline_feedback.dart app/test/shared/feedback/undo_controller_test.dart app/lib/shared/widgets/sort_sheet.dart`。

## 7. 未测与已知边界（不虚报）

- **Android 实机已补测**：已在小米 2201122C（Android 15）覆盖安装 release 包完成 53 项实机断言并修复 3 个实机缺陷，详见 `docs/qa/reports/2026-12-27-device-test-non-tabbar.md`（证据 `docs/qa/evidence/2026-12-27-non-tabbar/`）。**仍未测**：TalkBack 开启后的真机读屏手势播报、`WallpaperColors` 真壁纸取色与淡入淡出主观听感、长时间连续播放压力测试。
- **Tab 栏模块仍为旧壳**：首页/我的仍是旧 `FloatingNavBar` 三槽外观，`/player` 底部仍带旧壳切歌键（切歌/底栏替换属本轮明确排除的 Tab 栏模块）；非设置详情页底部小唱片三态 `mode-fab` 已由既有壳处理（精确样式留导航模块）。
- **分类数量差异**：原型演示为 6 张分类卡，正式产品已批准预置分类为 9 类+未分类（10 张卡），故 390×820 下分类页为可滚动列表而非硬凑 6 卡（样式与单卡几何严格一致）。
- **队列取消语义**：引擎契约 `undoQueueEdit` 仅撤销最近一笔未消费的队列编辑；若同一菜单会话内先后添加「下一首播放」与「添加到队列」再回头取消较早一笔，引擎会返回 `null`，菜单按契约在行内显示「队列已变化，无法撤销这一步」而非静默失败。
- **旧手动脚本**：`scripts/prototype_behavior_check.js` 仍含旧导航/撤销断言且依赖外部 `agent-browser`，未接入 CI，本轮未改其内容；原型弹窗侧改由零依赖 `scripts/overlay_behavior_check.mjs` 覆盖。
