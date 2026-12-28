---
id: DOC-DESIGN-IMPLEMENTATION
title: Android P0 设计到 Flutter 开发交接
status: approved
owner: 项目维护者
version: 1.12.0
updated: 2026-12-27
supersedes: null
tags: [design, flutter, handoff, acceptance]
---

# Android P0 设计到 Flutter 开发交接

> 状态：设计包已补齐，**视觉定稿仍待维护者审批**。审批前不开始 Flutter 产品编码。本文件是唯一设计开发交接入口。

## 1. 阅读顺序与权威边界

1. [approved.md](approved.md)：哪些方向已获批准，哪些仍待审批。
2. [DESIGN.md](DESIGN.md)：Tokens、组件、适配与 Flutter 映射。
3. [PAGES.md](PAGES.md)：页面 ID、路由、操作、状态与返回行为。
4. [FLOWS.md](FLOWS.md)：五条主流程及异常分支。
5. [MOTION.md](MOTION.md) 与 [A11Y.md](A11Y.md)：专项行为和验收。
6. [UX.md](UX.md)：跨页状态和产品交互原则。
7. [prototype.html](prototype.html)：页面、状态与流程演示。

Tokens 以 [tokens.json](tokens.json) 为准，[tokens.css](tokens.css) 为原型镜像。旧 `exploration/`、`UX-desktop-baseline.md` 和旧歌词预览只作历史参考。

## 2. 不可自行改变的决定

- 本版确认范围（v1.11.0，2026-12-26）：首次扫描、歌曲/歌手/分类/流派/专辑浏览、基础播放、收藏、最近播放、歌单、本地备份恢复，以及外观主题（明暗/跟随系统、默认/拟态/玻璃、5 预置配色与跟随壁纸）、歌曲淡入淡出、多语言设置。仍后置：文件夹浏览、歌词、完整队列管理页、M3U、交叉淡化与高级音频输出。
- 底部控制三态（替代旧三槽常驻契约）：① 首页 `/library` 与我的 `/mine` 显示完整 Tab 栏：208dp × 62dp 白胶囊底座（外轮廓 R31、R34 凹槽与唱片 6dp 间隙、两侧三次贝塞尔肩弧 `M 42 0 C 66 0 72.10 12.43 73.98 15.96 A 34 34 0 0 0 134.02 15.96 C 135.90 12.43 142 0 166 0 L 177 0 A 31 31 0 0 1 208 31 A 31 31 0 0 1 177 62 L 31 62 A 31 31 0 0 1 0 31 A 31 31 0 0 1 31 0 Z`），左「音乐」右「我的」纯图标 Tab（选中 accent 胶囊 + 白图标 + `aria-current`）；② 其他非设置页面不显示 Tab 栏（底座与侧槽全隐藏、退出焦点与读屏），仅在原锚点显示 56dp 小唱片（`top:-28dp` 半圆外露基准）与进度环（半径 30.5dp 线宽 2.6dp）；③ 设置页 `/settings` 两者都不显示（底部留白 32dp，其余显示小唱片的页面留白 122dp）。播放页不显示小唱片，原锚点改为 56dp 纯色 accent 播放/暂停按钮（白色图标，无封面、无进度环）；设置页不显示任何底栏控件。唱片仅播放时 24s 旋转、暂停冻结；非播放页点按小唱片：正在播放时只进入 `/player` 不暂停；未播放且已有当前歌曲时先恢复播放该曲再进入；尚无当前歌曲时先从全部音乐按当前播放模式起播（顺序/列表循环/单曲循环取曲库首曲，随机播放取随机首曲），曲库为空时打开空播放页；进入时小唱片移动放大成为播放页大唱片（420ms），原锚点同时变为纯色按钮；仅播放页内点按纯色按钮切换播放/暂停。
- 启动即请求权限，同意立即扫描全部音频，拒绝才显示首次使用页；设置采用分组卡片（个性化与语言含外观+多语言 → 播放体验含歌曲淡入淡出 → 数据与备份 → 关于原地展开），核心相对顺序保持外观 → 本地备份与恢复 → 关于与第三方许可。无 30 秒过滤、后台播放和减少动态开关，来源异常从失败摘要或歌曲信息进入。
- 360–480dp 手机竖屏，覆盖系统大字体与 2.0× 压力测试。
- 多值流派允许多类归属；手动分类支持多选；分类计数按每类去重歌曲数。
- 保留下一首播放/添加到队列，在歌曲菜单内原地勾选反馈、再次点按取消（不弹 Toast、无撤销横幅）；非阻断结果用底部消息 Toast、需处理错误用顶部悬浮重要提示卡（全部 Overlay 浮层、不占文档流，取消旧文档流内嵌错误槽），不使用系统 Snackbar；不提供队列页面。
- 曲库只保留吸顶全宽搜索框（内容宽，18dp 页边距、<375dp 为 16dp，sticky 不透明底，列表在下方滚动不被遮挡）与默认顺序歌曲列表；原曲库筛选/排序 Chips 移出首屏，排序功能整体移除（所有列表仅固定默认顺序，移除排序面板）。
- 搜索页与曲库共用同一搜索框几何（进入时位置尺寸不变，吸顶状态进入也保持视口纵坐标），左侧放大镜原位变为返回图标；输入框下方为可左右滑动的范围筛选条（全部/歌曲/歌手/分类/歌单/多选，随头部一起吸顶）。
- 当前播放行不再显示“当前播放”文字徽标，改为封面 50% vinyl 遮罩 + 4 根律动波纹（暂停与减少动态静止），曲名保留 accent 色并附读屏状态。
- 同步与未同步边界（2026-12-26，v1.11.0 合入 `main`）：本轮已同步 `docs/design` 设计文档与原型、产品范围文档（`docs/product/PRD.md`、`REQUIREMENTS.yaml`、`ROADMAP.md`）、索引/状态/交接文档（`docs/INDEX.md`、`STATUS.md`、`HANDOFF.md`）以及设计门禁脚本 `scripts/validate_design.py`（官方直接运行退出 0）。**尚未同步**：Flutter 产品代码 `app/lib`（仍是旧 UI 与旧底部三槽实现）、根 `AGENTS.md`、旧手动脚本 `scripts/prototype_behavior_check.js`（仍含旧详情首页槽位与播放页切歌键断言，未接入 CI）。后续按模块出 Flutter 实施计划并单独编码、跑测试与真机验收；`validate_design.py` 的其余检查（tokens 色板值与对比度、页面与流程 ID、FLOWS 步骤数一致、原型其他字面与禁用结构、链接存在性）原样保留未放宽。
- 本地备份包含收藏、歌单、手动分类、最近播放和设置；恢复为整包替换，先差异预览并成功安全备份，失败回滚。

### v1.12.0 弹窗系统实现提示（新增，Flutter 未编码）

- 自包含契约与 token 映射见 [Toast 与 Dialog 弹窗系统规格](../superpowers/specs/2026-12-27-toast-dialog-system-design.md)。实现时在 root `MaterialApp.router` 的 `builder` 里挂全局 `AppOverlayHost`（自绘 `Overlay` 或使用 root `OverlayState` 插入 `OverlayEntry`，不依赖 `ScaffoldMessenger`），管理 `importantAlertProvider`（顶部重要）与 `messageToastProvider`（底部消息）两个独立 `Notifier`；Timer 在 notifier dispose 时必须 `cancel`，跨 `await` 后先检查 `ref.mounted` / `context.mounted`。
- 旧 `shared/widgets/inline_feedback.dart` 中错误横幅与撤销入口不再进入文档流；`shared/widgets/confirm_dialog.dart` 与页面内原生 `AlertDialog` 统一收敛到 `AppDialog` 组件族（三按钮尺寸与主题 token 见规格）。根 `AGENTS.md`、`docs/arch/ARCHITECTURE.md` 与 `app/lib` 的旧零 Toast 说明留待 Flutter 模块实施授权时同步。

## 3. 页面与原型完成矩阵

| 页面 ID | 路由 | 文档 | 原型 |
| --- | --- | --- | --- |
| PAGE-ONBOARDING | `/onboarding` | 已定义 | 可演示 |
| PAGE-LIBRARY | `/library` | 已定义 | 可演示 |
| PAGE-ARTISTS | `/artists` | 已定义 | 可演示 |
| PAGE-ARTIST-DETAIL | `/artists/:artistId` | 已定义 | 可演示 |
| PAGE-GENRES | `/genres` | 已定义 | 可演示 |
| PAGE-GENRE-DETAIL | `/genres/:genreId` | 已定义 | 可演示 |
| PAGE-TAG-GENRES | `/tag-genres` | 已定义 | 可演示 |
| PAGE-TAG-GENRE-DETAIL | `/tag-genres/:tag` | 已定义 | 可演示 |
| PAGE-ALBUMS | `/albums` | 已定义 | 可演示 |
| PAGE-ALBUM-DETAIL | `/albums/:albumId` | 已定义 | 可演示 |
| PAGE-SEARCH | `/search` | 已定义 | 可演示 |
| PAGE-MINE | `/mine` | 已定义 | 可演示 |
| PAGE-FAVORITES | `/favorites` | 已定义 | 可演示 |
| PAGE-RECENT | `/recent` | 已定义 | 可演示 |
| PAGE-PLAYLISTS | `/playlists` | 已定义 | 可演示 |
| PAGE-PLAYLIST-DETAIL | `/playlists/:playlistId` | 已定义 | 可演示 |
| PAGE-PLAYER | `/player` | 已定义 | 可演示 |
| PAGE-TRACK-INFO | `/tracks/:trackId` | 已定义 | 可演示 |
| PAGE-SETTINGS | `/settings` | 已定义 | 可演示 |
| PAGE-APPEARANCE | `/settings/appearance` | 已定义 | 可演示 |
| PAGE-SOURCES | `/sources` | 已定义 | 可演示 |
| PAGE-BACKUP | `/settings/backup` | 已定义 | 可演示 |
| PAGE-RESTORE | `/settings/restore` | 已定义 | 可演示 |

## 4. 原型使用

- 直接用支持 JavaScript 的现代浏览器打开 `prototype.html`，或在项目根目录运行 `python -m http.server 8765 --bind 127.0.0.1` 后访问 `http://127.0.0.1:8765/docs/design/prototype.html`。
- 左侧选择 18 个页面；顶部选择五条流程；状态下拉切换空/加载/错误/离线；另有 360dp、2.0× 字体和减少动态开关。
- 歌曲更多、多选、分类、加入歌单、确认对话框和恢复步骤均可点击。
- 原型是视觉交互演示，**不执行真实音频、文件或备份操作**，不能作为 Android 真机证据。

## 5. 设计资产与 Flutter 映射

- 色彩、字体、间距、圆角和阴影：`tokens.json` → `ThemeExtension`，页面禁止散落色值。
- 图标：原型内为 SVG 语义示意；实现时按 DESIGN 的名称清单整理到 `assets/icons/`，不锁定具体图标包。
- 封面：原型为匿名 SVG 演示；实现时读取真实封面，44dp 列表尺寸和播放页圆形裁切，缺失保持占位。
- 导航三态：单一常驻 `FloatingNavBar` 组件按路由分三态（`library`/`mine` → `mode-tabbar`；`settings` → `mode-off`；其余非播放页 → `mode-fab`；`/player` → `mode-player`）。`mode-tabbar` 用 `CustomPaint` 绘制上述 208×62 路径（填充 surface、细描边、沿路径 `drop-shadow`），网格 `72/64/72`；`mode-fab` 隐藏底座与侧槽但保持小唱片锚点不变，侧槽 `IgnorePointer` + `ExcludeSemantics` + 移出焦点；`mode-player` 隐藏底座、侧槽与小唱片，在原锚点渲染 56dp 纯色 accent 播放/暂停按钮（白色图标，无封面、无进度环）；`mode-off` 整个组件隐藏且底部内容 paddingBottom 改为 `32dp + viewPadding.bottom`（其余页面为 `122dp + viewPadding.bottom`）。点按语义：播放页内纯色按钮切换 play/pause；非播放页小唱片正在播放时只打开 `/player` 不暂停，未播放且已有当前歌曲时先恢复播放该曲再打开，无当前歌曲时先按当前播放模式从全部音乐起播（曲库为空则仅打开空播放页）。点击小唱片进入播放页时由 `AppShell` 驱动 420ms 唱片飞行过渡（`cubic(0.23,1,0.32,1)`）：小唱片从原锚点移动并放大为 `PlayerPage` 大唱片，`PlayerPage` 通过 `playerDiscFlightProvider` 上报大唱片全局矩形并在飞行期间隐藏真实大唱片，飞行结束后显形；原锚点按钮立即可用；减少动态下跳过飞行。播放快照变化只更新控件、进度环和 `Semantics` 标签，不重建整个路由。
- 小唱片进度环：在小唱片 `Stack` 外层放 `CustomPainter` 圆环（中心半径 30.5dp、进度线宽 2.6dp、圆头，背景轨道色按背景自适应，前景用 `accent`），数据绑定播放器 `positionStream`/`duration`（播放走时、暂停冻结、切歌归零，播放页 `Slider` 拖动时同步更新同一状态源，避免两套进度不同步）。在 `mode-tabbar` 中圆环位于 R34 凹槽与 r28 唱片之间的 6dp 缝隙内，需保证底座 `CustomPaint` 不覆盖圆环（圆环置于底座图层之上、`pointer-events` 穿透给唱片按钮）。圆环仅在非播放页小唱片上绘制；播放页纯色播放/暂停按钮不显示小唱片与进度环。
- 分类/流派与歌手/专辑列表：分类与流派共用一个 `CategoryCoverCard` widget（88dp 高、60dp 2×2 封面拼贴、间距 12dp，计数按分类/流派各自口径）；歌手与专辑共用一个 `CircleBrowseItem` widget（`Container` 背景透明、无边框无阴影，`AspectRatio` 或固定 120dp 圆形 `ClipOval` 图 + `Text(textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis)`，外框高 156dp），加载用同尺寸骨架组件保证零布局跳动。
- 歌手/专辑沉浸详情：`Scaffold` 背景叠一层铺满全屏的 `DecoratedBox` 线性渐变（放在 `CustomScrollView` 背后而非 sliver 内，保证滚动时始终延伸到屏幕最底）。头图 `Sliver` 高 `0.44 * MediaQuery.sizeOf(context).height` 并用 `extendBodyBehindAppBar`/负偏移顶到 `y=0`；返回与搜索按钮置顶吸顶且偏移使用 `MediaQuery.viewPadding.top + 8dp`（适配刘海/灵动岛），触控 ≥48dp，`AnnotatedRegion<SystemUiOverlayStyle>` 设置浅色状态栏图标。封面取色：解码缩略图至约 32×32 后做饱和度加权色相直方图，按封面 ID 缓存结果（异步未完成先用兜底色平滑过渡，防进出闪色），归一明度生成 `cHero/cMid/cBottom`；头图底部叠层末端颜色与全屏渐变在头图底位置的色值严格相同。下半部文字全部使用白色/高透明白色（≥4.5:1），不要直接用浅色主题的 `onSurface`。
- 详情页内搜索与批量：用独立 `TextEditingController` 常驻在搜索态，过滤时只 `setState` 更新下方结果列表节点、不重建输入框；`query.trim().isEmpty` 时结果区渲染 `SizedBox.shrink()`（不渲染头图/按钮/列表/推荐任何子项）。「取消」、搜索态返回与 `PopScope` 系统返回先退出搜索态并恢复焦点。批量选择用页面局部状态（不进全局多选 Provider），未选时两个提交按钮 `onPressed: null`；「加入歌单」弹 `showModalBottomSheet` 选歌单（重复条目按契约保留，关面板保留已选），「加入播放列表」追加当前播放队列（Queue），提交后用底部消息 Toast（root Overlay 浮层胶囊，不用 `ScaffoldMessenger` 默认 `SnackBar`、不插页面内嵌反馈条）。
- 外观主题与跟随壁纸：`ThemeData`/`ThemeExtension` 语义 token 驱动，分 `accent`（实色填充，白图标 ≥4.5）、`accentFg`（文字强调色，暗色下提亮）、`accentSoft`（徽章浅底）三套；跟随系统用 `MediaQuery.platformBrightnessOf(context)` 并监听变化。跟随壁纸用 Android `WallpaperColors`（API 27+，不可用时回退默认青瓷），取候选色后强制明度归一到对比度 ≥4.5 再使用。玻璃材质 `BackdropFilter` 只用于非长列表或局部卡片，滚动玻璃列表必须过 60fps 帧时（P95 ≤16.7ms）测试；拟态阴影用 `ThemeExtension` 明暗双套参数。
- 歌曲淡入淡出：按已确认的「起播淡入、暂停淡出的单路音量包络（ramp）」实现（不做双路解码交叉混音），时长 0.5–5.0s、步进 0.5s，与开关一起持久化到设置表并纳入备份导出/恢复差异计数。
- 多语言与本地化：基于 `flutter gen-l10n`（项目 CI 已执行该步）建 ARB 文案目录；选项为 `system / zh-Hans / en / zh-Hant`，`system` 解析 `PlatformDispatcher.locale` 后匹配不到支持语言时回退 `zh-Hans`，缺译词条回退 `zh-Hans`；语言偏好持久化并纳入备份设置项。
- 路由：使用 PAGES 稳定路径；路由参数由实际稳定 ID 提供，不使用数组下标作身份。
- 列表：虚拟化、按尺寸缓存、离屏取消；状态规则由领域层提供，UI 不自行推断。
- 搜索吸顶：用 `CustomScrollView` + `SliverPersistentHeader(pinned: true)`（或等效吸顶委托），delegate 背景使用不透明 `background`、底部含 1dp `line` 分隔线（仅在滚动偏移 >0 时显示）。不要用 `Stack` 浮层把搜索框压在 `ListView` 上方，否则首行会被盖或顶部留缝透出列表。
- 搜索框几何共享：曲库入口（只读按钮态）与搜索页真实 `TextField` 复用同一外壳组件（同宽、同高 52dp、同 `radius.search` 16dp、同内边距），左侧 48dp 槽位内 `search` 与 `chevron-left` 图标交叉淡入；进入搜索页时不要先清掉搜索上下文，返回时恢复曲库 `ScrollController` 偏移。
- 列表默认顺序：删除曲库 `_sortRow`、`showSortSheet` 入口与歌手/详情/搜索排序按钮；浏览查询固定默认 `TrackSort.title`（收藏、歌单、最近用各自固定默认顺序），不再提供 `setSort` 入口。
- 黑胶唱机 `VinylTurntable`（`/player` 圆形主视觉，非交互控件，**无方形机箱背景**）：240dp 正圆 `Stack` 依次绘制 `CustomPainter` 圆形拉丝金属唱盘与频闪刻度（圆周上含状态 LED 与 33⅓ RPM 刻字）、黑胶唱片（同心纹路用 `repeating` 径向渐变或 `CustomPainter` 绘制；固定高光用独立 `IgnorePointer` 层，不随唱片旋转）、中心标签（有歌手与封面时圆形裁切封面，无封面时绘制默认 `MINUSIC / 33⅓ RPM · SIDE A` 陶土色标签）、金属主轴、以及真实形态可动唱臂（`CustomPainter` 绘制同心转轴、尾端配重、直管 + 唱头前轻微弯曲 + 倾斜唱头与唱针；`Transform.rotate` 320ms，播放 +10° 落针纹路区、暂停 -12° 停靠外缘）。旋转用 `RotationTransition` + 单一 `AnimationController`（24s repeat），暂停调用 `stop()` 而非 `reset()`，重建时以当前角度续接；`Semantics(image: true, label: "黑胶唱机，正在播放/已暂停")` 标注唱机，装饰层 `excludeSemantics: true`；播放/暂停仍由底部小唱片按钮承担并附“暂停/播放 + 曲名”标签。上一首/下一首 48dp 纯图标无底色与小唱片居中同排（圆心对齐），距小唱片左右各 32dp；播放页模式/收藏/更多按钮行下移至靠下区域，进度条紧贴按钮行下方形成连续控制区，底部留白 120dp。
- 封面律动：44dp 封面 `Stack` 上叠 `IgnorePointer` 的 `Container(color: vinyl.withValues(alpha: 0.5))` 与居中 4 根律动柱（3dp 宽、间距 2dp、最大高 16dp）；`AnimationController` 仅在 `playing && !reducedMotion && 行可见` 时 repeat，暂停/离屏/减少动态时 `stop()` 并保持静态 `scaleY`（0.3 / 0.8 / 0.55 / 1.0）；行 `Semantics` 标注“正在播放 / 当前曲目已暂停”，遮罩设 `excludeSemantics: true`。
- 原地反馈替代撤销横幅：歌曲菜单中“下一首播放 / 添加到队列 / 收藏”用带 `aria-pressed`（Flutter `Semantics(toggled: ...)` 或 `button: true, checked: ...`）的开关行，点击只 `setState`/更新 Provider 不 `pop` 菜单；多选面板提交完成后批量成功走底部消息 Toast、部分失败聚合为 1 张顶部重要提示卡，不推挤页面布局。
- 动效与无障碍：共享同一状态机的正常/reduced-motion 分支，TalkBack 与字体测试进入验收。

## 6. 当前预览

- [底部导航三态特写（首页 Tab 栏 / 我的 Tab 栏 / 仅小唱片 / 设置无小唱片）](previews/bottom-nav.jpg)
- [Tab 栏与小唱片显隐规则六种代表页面](previews/nav-visibility-rule.jpg)
- [小唱片播放进度环特写](previews/disc-progress.jpg)
- [「我的」2221 布局](previews/mine.jpg)
- [分类页四宫格横卡](previews/genres.jpg) / [流派页同款](previews/tag-genres.jpg)
- [歌手去卡片圆图页](previews/artists.jpg) / [专辑同款](previews/albums.jpg)
- [歌手沉浸详情（封面取色渐变到底）](previews/artist-detail.jpg) / [专辑沉浸详情](previews/album-detail.jpg)
- [设置页新布局（无小唱片）](previews/settings.jpg) / [外观设置页（无预览块）](previews/appearance.jpg)
- [外观主题 × 配色 × 深浅色组合预览](previews/appearance-themes.jpg)
- [黑胶唱机特写（有封面播放 / 无封面默认唱片暂停）](previews/player-turntable.jpg)
- 其他基础页：[音乐库](previews/library.jpg)、[搜索页（仅悬浮小唱片）](previews/search.jpg)、[歌曲菜单](previews/song-menu.jpg)、[播放页](previews/player.jpg)、[空库态](previews/empty.jpg)
## 7. 验证与开工门禁

- 文档一致性：项目根目录运行 `python scripts/validate_design.py` 须退出 0（v1.11.0 已同步脚本中冲突的旧断言，官方脚本直接运行通过）；提交前运行 `git diff --check` 并检查无项目外临时文件。
- 已有验证记录：[2026-12-23 设计原型验证](../qa/reports/2026-12-23-design-prototype.md)；[2026-12-23 紧凑导航与原位播放控制验证](../qa/reports/2026-12-23-compact-persistent-player-nav.md)；[2026-12-23 上下文底部控制与无 Toast 播放页验证](../qa/reports/2026-12-23-contextual-player-controls.md)；[2026-12-23 播放区、启动与设置精简验证](../qa/reports/2026-12-23-player-density-startup-settings.md)。
- 开工前：维护者明确批准本设计包；随后按 `docs/eng/PLAN.md` 和测试策略实施。
- 实现验收：页面矩阵逐项对照，五条流程、异常分支、360/390/480dp、系统大字体、2.0×、TalkBack、reduced-motion 均有证据。
- 仍需真机验证：扫描、权限、格式、播放、后台、设备断连、覆盖更新和备份恢复。未完成前不得标为已支持。
- 2026-12-25 v1.4.0 原型验证记录（环境：Windows 10/11，无头 Chrome 通过 CDP 直连，`file://` 打开 `prototype.html`，视口 1264×1200，非 Flutter 真机证据）：搜索框内容宽（354dp，360dp 窄屏页边距 16dp 且无横向页面滚动）、高 52dp、圆角 16dp；吸顶后顶边与滚动口顶边差值 0px、底色不透明、列表行命中测试均被头部遮住且头部下方 `elementFromPoint` 均命中头部；点击吸顶态搜索框进入搜索页搜索框视口纵坐标保持不变；搜索页自动聚焦、输入时不丢焦点、清除按钮随输入显隐、范围条 `scrollWidth > clientWidth` 可横滑且右缘渐隐在滑到底时消失；返回栈恢复搜索词/范围，左侧返回恢复曲库滚动偏移；18 个页面逐一检查无“排序”入口、无“撤销”文案、无横幅/Snackbar；封面律动像素差分播放态两帧间有变化像素、暂停与减少动态下变化像素为 0。`python scripts/validate_design.py` 退出 0。TalkBack、真机字体缩放与 Flutter Widget 测试：**未测**（本轮不改代码）。
- 2026-12-26 v1.11.0 原型最终验证记录（证据关联：`docs/design` v1.11.0、`approved.md` 确认记录、`design/mine-2221` 合入 `main`；非 Flutter 真机证据）：
  - 生成时间与环境：2026-12-26T14:57:58+08:00；无头 Chrome `Chrome/159.0.8154.113`（CDP 协议 `1.3`，`--headless=new --disable-gpu`，Windows），宿主视口 1600×1200，`file://` 打开原型；phone 基准 390×820，模块测试另在解除工作台列宽上限后的真 360dp、真 480dp 与 `phone.large` 2.0× 下验证。
  - 最终合并验收套件：**19/19 断言通过，运行期异常 0**（覆盖首页/我的完整 Tab 栏与顺序、设置页无 Tab 无小唱片且留白 32px、淡入淡出开关禁用与多语言切换、外观页无预览块且有仅小唱片、歌手/专辑去卡片正圆图、分类/流派一屏四宫格、详情 44% 头图与背景层、详情内搜索空词零内容与关键词命中、取消恢复、随机模式播放全部保持模式、批量加队列反馈、播放页仅小唱片与唱盘、无 snackbar）。
  - 各模块专项回归（同一 Chrome 环境，2026-12-26 当日运行）：底栏新显隐矩阵 **10/10**（含 19 个其他页面逐一验证无 Tab 栏/小唱片显示/位置不跳动/底部不遮挡、首页 Tab 切换）；四页配对一致性 **26/26**；设置淡入淡出/多语言/外观精简 **29/29**；沉浸详情初版验收 **19/19**（后补的页内搜索与封面提色模块专项全部通过，渐变接缝色差 1.4–1.7、手机底部像素色相随封面差 174°）。
  - 对比度证据（截图真实像素采样）：详情白标题在取色渐变底上 7.49–9.07:1（另固定深端 17.3:1），曲目辅助信息 8.29–8.95:1，详情搜索「取消」白字 15.24:1；5 预设色 × 明暗文字/图标 ≥4.5；玻璃浅色在 3 张壁纸下真实像素对比最低 5.33:1。
  - 静态门禁：`node --check` 退出 0；官方 `python scripts/validate_design.py` 退出 0（输出 `DESIGN VALIDATION PASSED`）；`git diff --check` 退出 0。
  - 局限与未测项：模型无图像直读能力（预览均经 JPEG 解码/尺寸校验与像素采样，视觉由维护者确认）；未在 Flutter 真机、Android 15、TalkBack、真实 `WallpaperColors`、真实音频淡入淡出或多语言 ARB 下实测；`scripts/prototype_behavior_check.js` 未同步旧断言，实施 Flutter 时需重写。已知产品权衡：播放页无界面切歌键（走系统媒体控制），小唱片点按行为在首页/我的与其他页不同，设置子页与首次引导页仍显示小唱片（均按维护者「可以了」确认的现状记录）。TalkBack 与真机：**未测**。
