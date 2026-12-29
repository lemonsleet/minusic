# Tab 栏原型还原与「小唱片」点击逻辑实施契约

> 日期：2026-12-27（20:19 按实机反馈修订）
> 分支：`feat/tabbar-prototype-parity`（独立 worktree `local-music-player-tabbar`，自 `main` `673e675` 切出）
> 状态：首版已覆盖安装并由维护者实机测试；按反馈修订续播逻辑、播放页纯色按钮与小唱片飞入变形，最终 `0.2.0+7` 已覆盖安装到 Xiaomi 2201122C 并真机验证暂停态续播与纯色按钮，已提交 `5637654` 并随 `a89e12c`/`d2f580d` 合入 main（2026-12-28 核对）；真机体验验收仍待维护者
> 范围：只做底栏与播放页底部控件/入场过渡（FloatingNavBar 三态、小唱片、进度环、图标、Shell 点击/起播、小唱片→大唱片飞行）；不包含并行分支的其它原型改造

## 1. 依据与边界

- 视觉依据：`main` 提交 `673e675` 中 `docs/design/prototype.html` 的 `.nav` / `.disc` / `.disc-progress` 样式与 `buildNav` / `updateNav` 结构，以及已确认的 `docs/design/DESIGN.md`、`IMPLEMENTATION-HANDOFF.md`、`MOTION.md`、`A11Y.md`。
- 2026-12-27 20:19 维护者实机反馈修订（优先级高于原型旧 `mode-player` 样式）：① 音乐未播放且不在播放页时点小唱片必须同时播放音乐并进入播放页；② 进入播放页后不再显示小唱片，原锚点只保留纯色播放/暂停按钮；③ 从非播放页点小唱片时，小唱片移动并放大成为播放页大唱片，同时原小唱片位置变成播放/暂停按钮。
- 主工作区并行会话在编辑原型（v1.13 面板/歌曲编辑/播放页）；本分支只读 `main` 提交版原型，不修改 `prototype.html`。
- 起点 `main` `673e675`；起点不包含 `design/prototype-align-v112` 与 `design/prototype-sheet-edit-vinyl` 改动（后者原型已随 a89e12c 合入，前者 698e21f 被 d2f580d `-s ours` 丢弃，见批次 D 报告）。
- 不修改播放引擎、曲库扫描、数据库、播放页主体视觉；播放页底部留白 122dp 以避让底部控件；大唱片在飞入期间隐藏、落地后显形。

## 2. 视觉契约（按原型数值 1:1 + 实机反馈修订）

| 项 | 实现值 |
|---|---|
| 底栏容器 | 208×62dp，水平居中，底边距 12dp + 系统底部安全区；三态共用同一容器，底部控件锚点不跳动 |
| 底座轮廓 | `buildNavShellPath()` 精确复刻 `NAV_SHELL_D`：外轮廓 R31、顶边 R34 凹槽、三次贝塞尔肩弧 `C 66 0 72.10 12.43 73.98 15.96` 与镜像 `C 135.90 12.43 142 0 166 0`，槽底 y=34 |
| 底座填充/描边 | 默认亮 `rgba(255,255,255,.98)` / `rgba(190,202,207,.85)`；默认暗 `rgba(28,37,43,.98)` / `rgba(70,88,99,.85)`；拟态亮 `#F2F7F9`、暗 `#202B33`；玻璃亮 `rgba(255,255,255,.82)` / `rgba(255,255,255,.9)`，暗 `rgba(28,37,43,.84)` / `rgba(255,255,255,.16)`；描边 1dp |
| 底座阴影 | 路径 drop-shadow 偏移 (0,10dp)、模糊 18dp、`rgba(25,43,51,.18)`（Flutter 以 MaskFilter sigma=9 近似） |
| 槽位网格 | 72 / 64 / 72dp；左右 Tab 热区 56×48dp，距底座左/右 8dp、顶 7dp（≥48dp） |
| Tab 图标 | 24dp 线稿，viewBox 24、线宽 1.5dp、圆头圆角；音乐/我的均按原型路径绘制，无文字、无激活小圆点 |
| Tab 选中态 | 44×34dp 全圆角胶囊：选中 accent 实色 + 白色图标；未选中透明 + muted 图标；Semantics `selected` 与按钮动作同时提供 |
| 非播放页小唱片 | 56×56dp，left 76dp、top -28dp（圆心锚在底座顶边，半圆外露 28dp）；vinyl 底、封面 inset 4dp 圆形裁切；无封面用 vinyl 纯色；仅播放时 24s/圈旋转，暂停冻结当前角度、恢复从当前角度继续 |
| 小唱片阴影 | tabbar 态 `0 3 10 rgba(16,20,24,.20)`；fab 态 `0 6 22 rgba(16,20,24,.28)` |
| 播放页底部按钮 | **不显示小唱片、封面、进度环**；原锚点（56×56dp，left 76 / top -28）改为纯色 accent 圆形按钮 + 白色 24dp 播放/暂停线稿图标；阴影 `0 6 22 rgba(16,20,24,.28)`；入场时 180ms 从 0.84 缩放/淡入；加载中/不可播/无歌曲禁用并整体透明度 0.65 |
| 进度环 | 仅非播放页小唱片：直径 76dp 居中、半径 30.5dp；轨道线宽 3.6dp（亮 `rgba(255,255,255,.88)`、暗 `rgba(28,37,43,.92)`）；进度线宽 2.6dp、圆头、accent、从 12 点方向顺时针；fab 态带 `drop-shadow(0 1px 4px rgba(16,20,24,.18))` |
| 三态 | `NavMode.tabbar`：底座 + 两侧 Tab + 小唱片；`NavMode.fab`：仅小唱片 + 进度环；`NavMode.player`：仅纯色播放/暂停按钮（无小唱片/封面/进度环/底座/侧槽）；精确 `/settings` 不渲染整个底栏 |
| 飞入变形 | 非播放页点小唱片进入播放页：420ms `cubic(0.23,1,0.32,1)`；小唱片视觉从原锚点 56×56dp 移动到播放页大唱片全局矩形并放大（目标 324dp 或按屏宽/高度的布局值）；前 55% 行程由小唱片外观渐变为 `VinylDisc` 大唱片（底层大唱片保持不透明避免中途发灰），落地后真实大唱片显形；同时原锚点按钮立即显示/缩放淡入；飞行期间真实大唱片 `Opacity(0)` + `IgnorePointer` + `ExcludeSemantics`；减少动态下跳过飞行直接显示 |
| 其它动效 | 底座/侧槽显隐 160ms ease-out；槽位胶囊底色 140ms ease-out；小唱片底色 160ms ease-out；隐藏态同步 `IgnorePointer` + `ExcludeSemantics` + `ExcludeFocus`；减少动态过渡 0ms |

## 3. 小唱片点击与起播契约（维护者 20:19 修订）

| 场景 | 行为 |
|---|---|
| 非播放页点小唱片，当前状态 = 播放中 | 只进入当前分支的 `/player` 页，不调用 `togglePlayPause`、不暂停、不重播；保持播放状态与进度；触发飞入变形 |
| 非播放页点小唱片，当前状态 = 暂停 / 错误 / 设备断开，且已有当前歌曲 | 调用一次 `togglePlayPause` 恢复播放当前曲，同时进入 `/player` 并触发飞入变形 |
| 非播放页点小唱片，无当前歌曲（`currentTrackId == null`） | 读取全部音乐（`TrackQuery(limit: 100000)`），按当前播放模式生成队列并起播，同时进入 `/player` 并触发飞入变形 |
| 当前播放模式 = 顺序播放 / 列表循环 / 单曲循环 | 队列保持曲库稳定顺序（按标题），从首曲开始；模式本身不被修改 |
| 当前播放模式 = 随机播放 | 随机选一首作为队首，其余曲目仍全部进入队列并交由队列引擎随机排列；不改变随机模式 |
| 当前状态 = 加载中 / 定位中 | 不重复起播/切换；只进入 `/player`（若从非播放页点小唱片） |
| 在 `/player` 页点底部纯色按钮 | 切换播放/暂停（加载中、不可播、无歌曲时禁用） |
| 曲库为空 | 不调用起播；仍打开播放页显示既有空态（有飞入过渡时飞入的是空封面大唱片） |
| 快速连点/双击 | `_openingPlayer` 防重复路由；`_startingAllMusic` 防并发起播；播放页内连点按既有语义产生唯一递增 requestId |
| 飞行中返回或路由失败 | 立即停止动画、隐藏飞行层、`PlayerPage` 恢复显示大唱片；导航守卫复位 |
| 播放失败 | 交给既有 PlaybackController 快照错误与播放页恢复 UI；不因异常卡死导航守卫 |

### 仍需确认的边界

1. **不可播曲目入队口径**：空曲库打开空播放页；冷启动「全部音乐」仍把曲库查询结果全部入队（与既有播放全部一致，由引擎报错/恢复）。若只允许 `availability == 'available'` 入队需另定。
2. **返回动画**：本轮按要求实现「进入播放页」的小唱片→大唱片飞入；从播放页返回非播放页暂未做反向飞回，小唱片重新出现在原锚点并从静止角度开始。
3. **播放页主体视觉**：当前分支沿用 `main` 的 `VinylDisc` 大唱片；v1.13 新黑胶播放页属于并行分支，不在本轮范围。

## 4. 实现文件

- `app/lib/shared/widgets/floating_nav_bar.dart`：三态共用 208×62 容器；`buildNavShellPath`、`NavShellPainter`、`NavProgressRingPainter`、`_NavTabButton`、`_NavDiscButton`、`_VinylButton`、`_PlayerPlayPauseButton`、`_NavGlyph`；播放页仅纯色按钮。
- `app/lib/core/router/app_shell.dart`：路由→三态映射；`_ensurePlaybackStarted`（播放中返回、暂停/错误恢复当前曲、无当前歌曲按模式起播全部音乐）、`_openPlayerFromNav`、`_beginDiscFlight` / `_finishDiscFlight` 与飞行覆盖层。
- `app/lib/features/player/ui/player_disc_flight.dart`：`playerDiscFlightProvider`（Riverpod Notifier 状态：active/destinationRect/epoch）、`PlayerDiscFlightVisual`（小唱片外观与 `VinylDisc` 不透明叠化变形）。
- `app/lib/features/player/ui/player_page.dart`：飞行期间隐藏真实大唱片（Opacity 0 + IgnorePointer + ExcludeSemantics），post-frame 上报大唱片全局矩形；底部留白 122dp。
- `app/lib/core/router/app_router.dart`：飞行入场时取消播放页额外 16dp 上移，避免落点跳动；非飞行入口保持既有淡入+上移。
- `app/lib/features/player/domain/playback_start_order.dart`：`orderAllMusicForMode` 纯函数。
- `app/lib/l10n/app_{zh,en,zh_Hant}.arb` 与生成文件：新增 `playAllMusic`。
- 测试：`app/test/features/shell/app_shell_test.dart`、`app/test/shared/widgets/floating_nav_bar_test.dart`、`app/test/features/player/domain/playback_start_order_test.dart`、`app/test/features/backup/ui/backup_app_router_test.dart`。
- 文档：`docs/design/{DESIGN,PAGES,UX,A11Y,MOTION,IMPLEMENTATION-HANDOFF,approved}.md`、`docs/product/CHANGES.md`、`docs/INDEX.md`、`docs/STATUS.md`、`docs/HANDOFF.md`、`CHANGELOG.md` 与本计划/验收报告。

## 5. 验证与证据

见 `docs/qa/reports/2026-12-27-tabbar-prototype-parity.md`。首版（versionCode 5）已于 2026-12-27 20:06 在 Xiaomi 2201122C（Android 15）覆盖安装并启动截图确认底栏渲染。最终修订版 `0.2.0+7`（versionCode 7，含小唱片上半圆命中区 90dp 修复）已于 20:48 覆盖安装；真机暂停态在「我的」页点小唱片后 `AudioTrack state:started`、进入播放页且底部原锚点为纯色 accent 按钮（截图 02，像素统计 accent 16,388/21,756、白色图标 236）；飞入动画中间帧观感/减少动态/TalkBack 未逐项真机验证。详见验收报告 §6.1。
