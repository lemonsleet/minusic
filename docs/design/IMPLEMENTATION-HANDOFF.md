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

> **2026-12-31 · 视觉稿已确认**　先读 [V5 设计基线](v5/README.md)，再对照 [图册](v5/index.html) 和 [交互原型](v5/Minusic.html)。V5 涉及的页面和动效以该稿为准。应用实现与验收另行跟进。

## 1. 阅读顺序与权威边界

1. [approved.md](approved.md)：哪些方向已获批准，哪些仍待审批。
2. [DESIGN.md](DESIGN.md)：Tokens、组件、适配与 Flutter 映射。
3. [PAGES.md](PAGES.md)：页面 ID、路由、操作、状态与返回行为。
4. [FLOWS.md](FLOWS.md)：五条主流程及异常分支。
5. [MOTION.md](MOTION.md) 与 [A11Y.md](A11Y.md)：专项行为和验收。
6. [UX.md](UX.md)：跨页状态和产品交互原则。
7. [V5 交互原型](v5/Minusic.html) 用于页面与动效评审。[v1.14 原型](prototype.html) 保留用于历史流程回归。

Tokens 以 [tokens.json](tokens.json) 为准，[tokens.css](tokens.css) 为原型镜像。旧 `exploration/`、`UX-desktop-baseline.md` 和旧歌词预览只作历史参考。

## 2. 不可自行改变的决定

- 本版确认范围（v1.13，2026-12-28；2026-12-30 口径更新）：首次扫描、歌曲/歌手/专辑浏览、基础播放、收藏、最近播放、歌单（内嵌于我的页）、本地备份恢复，以及外观主题（跟随系统/明暗、默认/拟态/玻璃、七套中国色+自定义色段与跟随壁纸）、播放体验子页（自动播放/跳过错误/自动歌词、五项过渡、播放淡入淡出、唱片底噪）、语言三选。2026-12-29 定版已同步原型与文档；我的页+设置页（含外观/播放体验子页）已实现并合并 main（tabbar/唱臂不在该批，Flutter 待实施）。2026-12-30 更新：自动歌词/五项过渡/唱片底噪撤回灰显禁用，按设计图做成完整可操作可持久化 UI（底层引擎/服务可延后接入）；系统媒体控制（耳机/通知栏/锁屏）切歌走当前队列与播放模式；项目内自建 UI 库。仍后置：文件夹浏览、完整队列管理页、M3U 与高级音频输出。
- 底部控制三态（替代旧三槽常驻契约；2026-12-30 更新）：① 首页 `/library` 与我的 `/mine` 显示完整 Tab 栏：204dp × 58dp plain 白胶囊（圆角 29dp、无凹槽外壳，槽位网格 72/60/72dp），左「音乐」右「我的」纯图标 Tab（选中浅色激活背景 66×52dp 距边 3dp、accent 以 color-mix 13% 派生浅底 + accent 色图标 scale 1.05 + `aria-current`；切 tab 620ms 轻挤压、唱片不动，关键帧见 DESIGN/MOTION；点小唱片纯进入播放页、不改变播放状态，见下 B 拍板）；② 其他非设置、非播放页面不显示 Tab 栏（胶囊与侧槽全隐藏、退出焦点与读屏），仅在原锚点显示 56dp 小唱片（`top:-17dp` 凸起基准，三态同一锚点）与外圈内进度环（半径 26.5dp 线宽 2.6dp）；③ 所有设置页（`/settings/*`，含子页）两者都不显示且底部留白统一 32dp。播放页不显示小唱片，原锚点改为 56dp 纯色 accent 播放/暂停按钮（白色图标，无封面、无进度环）；所有设置页不显示任何底栏控件。唱片仅播放时 24s 旋转、暂停冻结；非播放页点按小唱片纯进入 `/player`，不暂停、不续播、不起播、不改变播放状态（2026-12-29 lemon 拍板 B）；进入时播放页内容淡入 260ms + 液态玻璃水波纹圆环淡入缩放 220ms（2026-12-31 起，取代小唱片飞行放大成大唱片），原锚点同时变为纯色按钮；仅播放页内点按纯色按钮或玻璃环舞台切换播放/暂停。
- 启动即请求权限，同意立即扫描全部音频，拒绝才显示首次使用页；设置采用分组卡片（个性化与语言含外观+语言三选 → 播放含播放体验子页入口 → 数据与备份 → 关于原地展开），核心相对顺序保持外观 → 本地备份与恢复 → 关于与第三方许可。无 30 秒过滤、后台播放和减少动态开关，来源异常从失败摘要或歌曲信息进入。
- 360–480dp 手机竖屏，覆盖系统大字体与 2.0× 压力测试。
- 分类/流派已整体移除（页面/路由/搜索范围/入口/菜单/批量/备份/数据模型），不留死入口。
- 保留下一首播放/添加到队列，在歌曲菜单内原地勾选反馈、再次点按取消（不弹 Toast、无撤销横幅）；非阻断结果用底部消息 Toast、需处理错误用顶部悬浮重要提示卡（全部 Overlay 浮层、不占文档流，取消旧文档流内嵌错误槽），不使用系统 Snackbar；不提供队列页面。
- 曲库只保留吸顶全宽搜索框（内容宽，18dp 页边距、<375dp 为 16dp，sticky 不透明底，列表在下方滚动不被遮挡）与默认顺序歌曲列表；原曲库筛选/排序 Chips 移出首屏，排序功能整体移除（所有列表仅固定默认顺序，移除排序面板）。
- 搜索页与曲库共用同一搜索框几何（进入时位置尺寸不变，吸顶状态进入也保持视口纵坐标），左侧放大镜原位变为返回图标；输入框下方为可左右滑动的范围筛选条（歌曲/歌手/歌单/专辑，随头部一起吸顶。歌曲右侧为「选择」，进入后隐藏标签，左侧显示与歌曲选择框对齐的「全选」）。
- 当前播放行不再显示“当前播放”文字徽标，改为封面 50% vinyl 遮罩 + 4 根律动波纹（暂停与减少动态静止），曲名保留 accent 色并附读屏状态。
- 同步与未同步边界（2026-12-26，v1.11.0 合入 `main`）：本轮已同步 `docs/design` 设计文档与原型、产品范围文档（`docs/product/PRD.md`、`REQUIREMENTS.yaml`、`ROADMAP.md`）、索引/状态/交接文档（`docs/INDEX.md`、`STATUS.md`、`HANDOFF.md`）以及设计门禁脚本 `scripts/validate_design.py`（官方直接运行退出 0）。**尚未同步**：Flutter 产品代码 `app/lib`（仍是旧 UI 与旧底部三槽实现）、根 `AGENTS.md`、旧手动脚本 `scripts/prototype_behavior_check.js`（仍含旧详情首页槽位与播放页切歌键断言，未接入 CI）。后续按模块出 Flutter 实施计划并单独编码、跑测试与真机验收；`validate_design.py` 的其余检查（tokens 色板值与对比度、页面与流程 ID、FLOWS 步骤数一致、原型其他字面与禁用结构、链接存在性）原样保留未放宽。
- 本地备份包含收藏、歌单、手动元数据与歌词、最近播放和设置（旧备份 genreOverrides 段导入忽略）；恢复为整包替换，先差异预览并成功安全备份，失败回滚。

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
| PAGE-ALBUMS | `/albums` | 已定义 | 可演示 |
| PAGE-ALBUM-DETAIL | `/albums/:albumId` | 已定义 | 可演示 |
| PAGE-SEARCH | `/search` | 已定义 | 可演示 |
| PAGE-MINE | `/mine` | 已定义 | 可演示 |
| PAGE-FAVORITES | `/favorites` | 已定义 | 可演示 |
| PAGE-RECENT | `/recent` | 已定义 | 可演示 |
| PAGE-PLAYLIST-DETAIL | `/mine/playlists/:playlistId` | 已定义 | 可演示 |
| PAGE-PLAYER | `/player` | 已定义 | 可演示 |
| PAGE-TRACK-INFO | `/tracks/:trackId` | 已定义 | 可演示 |
| PAGE-SETTINGS | `/settings` | 已定义 | 可演示 |
| PAGE-APPEARANCE | `/settings/appearance` | 已定义 | 可演示 |
| PAGE-SOURCES | `/sources` | 已定义 | 可演示 |
| PAGE-BACKUP | `/settings/backup` | 已定义 | 可演示 |
| PAGE-RESTORE | `/settings/restore` | 已定义 | 可演示 |

## 4. 原型使用

- 直接用支持 JavaScript 的现代浏览器打开 `v5/index.html`，或在项目根目录运行 `python -m http.server 8765 --bind 127.0.0.1` 后访问 `http://127.0.0.1:8765/docs/design/v5/index.html`。
- 左侧选择 18 个页面；顶部选择五条流程；状态下拉切换空/加载/错误/离线；另有 360dp、2.0× 字体和减少动态开关。
- 歌曲更多、多选、加入歌单、确认对话框和恢复步骤均可点击。
- 原型是视觉交互演示，**不执行真实音频、文件或备份操作**，不能作为 Android 真机证据。

## 5. 设计资产与 Flutter 映射

- 色彩、字体、间距、圆角和阴影：`tokens.json` → `ThemeExtension`，页面禁止散落色值。
- 按钮：统一遵循 [按钮系统](button-system.md)（标准 42dp / 紧凑 38dp / 文字与图标视觉 40dp，胶囊轮廓，次按钮浅底无描边，最小热区 48×48dp），优先使用 `UiButton` / `UiIconButton`。
- 图标：原型内为 SVG 语义示意；实现时按 DESIGN 的名称清单整理到 `assets/icons/`，不锁定具体图标包。
- 封面：原型为匿名 SVG 演示；实现时读取真实封面，44dp 列表尺寸和播放页圆形裁切，缺失保持占位。
- 导航三态：单一常驻 `FloatingNavBar` 组件按路由分三态（`library`/`mine` → `mode-tabbar`；所有 `/settings/*` 页面含子页 → `mode-off`；其余非播放页 → `mode-fab`；`/player` → `mode-player`）。`mode-tabbar` 为 204×58 plain 胶囊（圆角 29dp、填充 surface、胶囊阴影，无凹槽路径），网格 `72/60/72`，激活背景 66×52dp 浅色块以 620ms 轻挤压关键帧切换（transform-origin 底部、连续切换取消旧动画）；`mode-fab` 隐藏胶囊与侧槽但保持小唱片锚点不变，侧槽 `IgnorePointer` + `ExcludeSemantics` + 移出焦点；`mode-player` 隐藏胶囊、侧槽与小唱片，在原锚点渲染 56dp 纯色 accent 播放/暂停按钮（白色图标，无封面、无进度环）；`mode-off`（所有设置页含子页，2026-12-30 更新）整个组件隐藏且底部内容 paddingBottom 改为 `32dp + viewPadding.bottom`（其余页面 `mode-fab` 为 `122dp + viewPadding.bottom`）。点按语义：播放页内纯色按钮切换 play/pause；非播放页小唱片纯打开 `/player`，不暂停、不续播、不起播、不改变播放状态（2026-12-29 lemon 拍板 B）。点击小唱片进入播放页时（2026-12-31 路线 B 起，取代 420ms 唱片飞行过渡）：播放页内容淡入 260ms + 液态玻璃水波纹圆环淡入缩放 220ms（`PlayerPage` 全屏壁纸 + `LiquidGlassRing`，不再有小唱片飞入放大成大唱片）；原锚点按钮立即可用；减少动态下直接显示。播放快照变化只更新控件、进度环和 `Semantics` 标签，不重建整个路由。
- 小唱片进度环：在 56dp 小唱片外圈内放 `CustomPainter` 圆环（中心半径 26.5dp、进度线宽 2.6dp、轨道线宽 3.6dp、圆头，封面约 50dp，前景用 `accent`），数据绑定播放器 `positionStream`/`duration`（播放走时、暂停冻结、切歌归零，播放页 `Slider` 拖动时同步更新同一状态源，避免两套进度不同步）。圆环位于唱片图层之上、胶囊图层之上，`pointer-events` 穿透给唱片按钮；唱片带浅色描边圈（5dp，主题背景派生）与阴影。圆环仅在非播放页小唱片上绘制；播放页纯色播放/暂停按钮不显示小唱片与进度环。
- 歌手/专辑列表（B 画廊网格，2026-12-29 定版）：页头大标题左对齐 + 总数副标题 + 右上搜索（无路由标记）。歌手三列 84dp 圆形封面 + 居中名 + 歌曲数；专辑两列方形封面（圆角 18dp）+ 左对齐名 +「歌手 · X 首」。项背景透明、无边框无阴影，加载骨架同列数同尺寸保证零布局跳动；2.0× 字体歌手降两列、专辑单列。
- 歌手/专辑详情（Spotify 式，2026-12-29 定版）：`Scaffold` 背景叠一层铺满全屏的取色渐变（滚动层背后，顶部取色向下加深、底部收于近黑 `#121212`）。返回/搜索纯图标吸顶（热区 ≥48dp，偏移 `MediaQuery.viewPadding.top + 8dp`，浅色状态栏图标）。歌手 124dp 圆头像居中 + 名 +「X 首 · Y 张专辑」；专辑 160dp 方封面圆角 8 居中 + 名 + 歌手行 +「专辑 · X 首」。操作行 38dp 播放全部胶囊占满剩余宽度 + 右侧无边框多选图标；歌曲行无时长（歌手封面缩略图、专辑曲序编号）。封面取色：解码缩略图约 32×32 做饱和度加权色相直方图、按封面 ID 缓存（异步未完成先兜底色平滑过渡），归一明度生成渐变停靠色。下半部文字白色/高透明白（≥4.5:1），不要直接用浅色主题 `onSurface`。
- 详情页内搜索与多选：独立 `TextEditingController` 常驻搜索态，过滤只更新结果列表、不重建输入框；`query.trim().isEmpty` 时结果区 `SizedBox.shrink()`；取消/返回/`PopScope` 先退出搜索并恢复焦点，结果行无时长。编辑歌曲页复用详情渐变背景（按草稿封面取色）：160dp 封面点按打开文件选择（20dp 相机角标（右下内侧 4dp），无更换按钮/预设行）、深色输入框、歌词入口行升起底部 sheet（文本框+选择文件/清空/行数字数，完成/下滑收起，草稿随保存落）、底部标准 42dp 视觉胶囊「保存」主按钮（48dp 触控热区、铺满宽度）吸底、编辑时隐藏 tabbar 与小唱片。收藏页复用同一详情模板组件（固定梅子渐变背景、160dp 爱心方砖、「歌单 · X 首」、固定默认顺序、多选第三钮取消收藏）。多选为页面局部状态：全选选择圈与歌曲选择圈同列对齐 + 全选/取消全选文字，已选计数小字仅 >0 显示，右侧确认小勾退出；歌曲选择圈在行首、选中行无背景、··· 消失；底部悬浮胶囊四按钮平分（加入播放列表/加入歌单/收藏/删除，删除淡红，0 选 `onPressed: null`），多选时隐藏 tabbar 与小唱片，列表不插入内容。加入歌单弹底部面板选歌单（关面板保留已选），删除先确认 Dialog，提交后退出多选走底部消息 Toast（root Overlay 胶囊，不用默认 `SnackBar`）。
- 外观主题与跟随壁纸：`ThemeData`/`ThemeExtension` 语义 token 驱动，分 `accent`（实色填充，白图标 ≥4.5）、`accentFg`（文字强调色，暗色下提亮）、`accentSoft`（徽章浅底）三套；跟随系统用 `MediaQuery.platformBrightnessOf(context)` 并监听变化。跟随壁纸用 Android `WallpaperColors`（API 27+，不可用时回退默认青玉案），取候选色后强制明度归一到对比度 ≥4.5 再使用。玻璃材质 `BackdropFilter` 只用于非长列表或局部卡片，滚动玻璃列表必须过 60fps 帧时（P95 ≤16.7ms）测试；拟态阴影用 `ThemeExtension` 明暗双套参数。
- 播放体验子页 `/settings/playback`（2026-12-30 撤回灰显禁用）：通用三开关（自动播放默认关、跳过错误默认开含连续失败上限、自动歌词默认关+可切换并填写服务地址/令牌，令牌本地存储不进仓库也不随备份导出）；过渡五项全部可选中并持久化（默认自然衔接，非「关闭」时滑杆 0.5–10s 默认 3s；节奏融合需原生 DSP，底层可延后接入）；播放淡入淡出为单路音量包络（默认关，0.5–5s 默认 2s，与过渡交叠独立）；唱片底噪默认关、开关可切换并展示强度滑杆 0–100% 默认 30%（底层噪声源可延后接入）。
- 语言与本地化：选项 `system / zh / en`（无繁体，旧繁体偏好迁移为中文）；`system` 解析不到回退中文，缺译回退中文；偏好持久化并纳入备份。
- 路由：使用 PAGES 稳定路径；路由参数由实际稳定 ID 提供，不使用数组下标作身份。
- 列表：虚拟化、按尺寸缓存、离屏取消；状态规则由领域层提供，UI 不自行推断。
- 搜索吸顶：用 `CustomScrollView` + `SliverPersistentHeader(pinned: true)`（或等效吸顶委托），delegate 背景使用不透明 `background`、底部含 1dp `line` 分隔线（仅在滚动偏移 >0 时显示）。不要用 `Stack` 浮层把搜索框压在 `ListView` 上方，否则首行会被盖或顶部留缝透出列表。
- 搜索框几何共享：曲库入口（只读按钮态）与搜索页真实 `TextField` 复用同一外壳组件（同宽、同高 52dp、同 `radius.search` 24dp、同内边距），左侧 48dp 槽位内 `search` 与 `chevron-left` 图标交叉淡入；进入搜索页时不要先清掉搜索上下文，返回时恢复曲库 `ScrollController` 偏移。
- 列表默认顺序：删除曲库 `_sortRow`、`showSortSheet` 入口与歌手/详情/搜索排序按钮；浏览查询固定默认 `TrackSort.title`（收藏、歌单、最近用各自固定默认顺序），不再提供 `setSort` 入口。
- **液态玻璃水波纹圆环 `LiquidGlassRing`（`/player` 主视觉，2026-12-31 定版，取代黑胶唱机 `VinylTurntable` 与唱臂，详见 [v1.14 规格](v1.14-player-liquid-glass-ring-spec.md)）**：全屏层由 Flutter 内置 `FragmentShader`（GLSL，Impeller）绘制「当前封面壁纸（aspect-fill 铺满整屏）+ 居中厚壁液态玻璃环 + 6 圈持续扩散/汇聚的水波纹玻璃环」——环带径向折射重采样壁纸、R/G/B 分通道色散、冰蓝高光弧、内外亮边、同心内反射亮弧、游走彩虹棱镜条纹、密集星尘；环心 100% 清晰不扭曲，三选：完全留空（默认，透出壁纸）/ 圆形封面（216dp@390dp）/ 圆角方形封面（178dp 圆角 20dp），封面正立不旋转。壁纸默认开启（锁屏感），可切纯色深底/浅底（浅底玻璃体压暗冷蓝灰）。环舞台可点按切换播放/暂停（`role="button"`、`aria-label="播放或暂停"`；主视觉 `Semantics` 标签「液态玻璃水波纹圆环，正在播放 / 已暂停」）。**仅播放页可见且前台时运行**（后台/锁屏/离页/减少动态停止）；减少动态时冻结为静态玻璃环；Shader 编译/链接失败降级为 `CustomPainter` 静态玻璃环 + 呼吸光晕，不黑屏。原黑胶唱盘/黑胶纹路/固定高光/中心主轴/默认唱片标签/唱臂（含拖拽落盘切歌、拖出暂停）全部移除。底部留白沿用 120dp/122dp 现状。
- **节奏自适应音频分析（Flutter 实施，2026-12-31 新增）**：`just_audio ^0.10.6`（ExoPlayer）挂 `TeeAudioProcessor` 截 PCM，原生 Kotlin 计算 FFT 低/中/高频能量（0..1 平滑）与鼓点 onset / BPM 估计，经 `MethodChannel` 发 Dart；**不新增 `RECORD_AUDIO` 权限、不弹麦克风权限窗**，不使用系统 `Visualizer` API。映射：`bass/mid/high` → 高光/色散/棱镜强度；onset/beat → 12 槽 `waveTimes/waveAmps` 环形缓冲 → 水波纹发射与主环呼吸；`ripSpeed = 0.22 + 0.10·bass·intensity + 0.08·beat`；暂停/待机时 `bass=beat=0`，水波纹仍以基础速度持续波动。性能预算：仅播放页每帧一次全屏 shader pass（DPR 上限 2，必要时降采样 1.5×）；连续播放 30 分钟发热/耗电需在小米 12 Pro（`2201122C` / Android 15）实测并记录。
- 封面律动：44dp 封面 `Stack` 上叠 `IgnorePointer` 的 `Container(color: vinyl.withValues(alpha: 0.5))` 与居中 4 根律动柱（3dp 宽、间距 2dp、最大高 16dp）；`AnimationController` 仅在 `playing && !reducedMotion && 行可见` 时 repeat，暂停/离屏/减少动态时 `stop()` 并保持静态 `scaleY`（0.3 / 0.8 / 0.55 / 1.0）；行 `Semantics` 标注“正在播放 / 当前曲目已暂停”，遮罩设 `excludeSemantics: true`。
- 原地反馈替代撤销横幅：歌曲菜单中“下一首播放 / 添加到队列 / 收藏”用带 `aria-pressed`（Flutter `Semantics(toggled: ...)` 或 `button: true, checked: ...`）的开关行，点击只 `setState`/更新 Provider 不 `pop` 菜单；多选面板提交完成后批量成功走底部消息 Toast、部分失败聚合为 1 张顶部重要提示卡，不推挤页面布局。
- 动效与无障碍：共享同一状态机的正常/reduced-motion 分支，TalkBack 与字体测试进入验收。

## 6. 当前预览

- [底部导航三态特写（首页 Tab 栏 / 我的 Tab 栏 / 仅小唱片 / 所有设置页含子页无小唱片）](previews/bottom-nav.jpg)
- [Tab 栏与小唱片显隐规则六种代表页面](previews/nav-visibility-rule.jpg)
- [小唱片播放进度环特写](previews/disc-progress.jpg)
- [「我的」2221 布局](previews/mine.jpg)
- [歌手 B 网格页](previews/artists.jpg) / [专辑 B 网格页](previews/albums.jpg)
- [歌手 Spotify 式详情（取色渐变融进近黑）](previews/artist-detail.jpg) / [专辑 Spotify 式详情](previews/album-detail.jpg)
- [设置主页新布局（所有设置页含子页均无小唱片）](previews/settings.jpg) / [外观设置页（无预览块）](previews/appearance.jpg)
- [外观主题 × 配色 × 深浅色组合预览](previews/appearance-themes.jpg)
- [液态玻璃水波纹圆环（播放页主界面，2026-12-31 路线 B）](previews/player-liquid-glass.png)（历史：[黑胶唱机特写](previews/player-turntable.jpg)）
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
  - 最终合并验收套件：**19/19 断言通过，运行期异常 0**（覆盖首页/我的完整 Tab 栏与顺序、设置主页无 Tab 无小唱片且留白 32px（设置子页有仅小唱片，见同条外观页）、淡入淡出开关禁用与多语言切换、外观页无预览块且有仅小唱片、歌手/专辑去卡片正圆图、我的页四卡加歌单内嵌、详情 44% 头图与背景层、详情内搜索空词零内容与关键词命中、取消恢复、随机模式播放全部保持模式、批量加队列反馈、播放页仅小唱片与唱盘、无 snackbar）。
  - 各模块专项回归（同一 Chrome 环境，2026-12-26 当日运行）：底栏新显隐矩阵 **10/10**（含 19 个其他页面逐一验证无 Tab 栏/小唱片显示/位置不跳动/底部不遮挡、首页 Tab 切换）；四页配对一致性 **26/26**；设置淡入淡出/多语言/外观精简 **29/29**；沉浸详情初版验收 **19/19**（后补的页内搜索与封面提色模块专项全部通过，渐变接缝色差 1.4–1.7、手机底部像素色相随封面差 174°）。
  - 对比度证据（截图真实像素采样）：详情白标题在取色渐变底上 7.49–9.07:1（另固定深端 17.3:1），曲目辅助信息 8.29–8.95:1，详情搜索「取消」白字 15.24:1；（2026-12-26 历史记录：当时 5 预设色；现行七套中国色+自定义 24 色段见 DESIGN）；玻璃浅色在 3 张壁纸下真实像素对比最低 5.33:1。
  - 静态门禁：`node --check` 退出 0；官方 `python scripts/validate_design.py` 退出 0（输出 `DESIGN VALIDATION PASSED`）；`git diff --check` 退出 0。
  - 局限与未测项：模型无图像直读能力（预览均经 JPEG 解码/尺寸校验与像素采样，视觉由维护者确认）；未在 Flutter 真机、Android 15、TalkBack、真实 `WallpaperColors`、真实音频淡入淡出或多语言 ARB 下实测；`scripts/prototype_behavior_check.js` 已同步（44/44 通过），仍未接入 CI。播放页按钮按当前设计图：控制行五键含播放暂停大圆钮 + 底部纯色播放按钮；小唱片非播放页纯进入播放页（2026-12-29 lemon 拍板 B）。设置子页与首次引导页仍显示小唱片。TalkBack 与真机：**未测**。
