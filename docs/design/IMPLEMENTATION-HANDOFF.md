---
id: DOC-DESIGN-IMPLEMENTATION
title: Android P0 设计到 Flutter 开发交接
status: review
owner: 项目维护者
version: 1.4.0
updated: 2026-12-25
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

- 精简 P0；专辑、文件夹、歌词、完整队列管理、M3U、深色模式后置且不留空入口。
- 208dp 固定三槽底座，无迷你栏；56dp 中央按钮上凸 8dp、唱片 24 秒一圈持续旋转。详情页为首页/播放暂停，播放页为 48dp 纯图标上一首/56dp 播放暂停/48dp 纯图标下一首，三键水平排列、垂直中心对齐。
- 启动即请求权限，同意立即扫描全部音频，拒绝才显示首次使用页；设置仅外观→本地备份与恢复→关于。无 30 秒过滤、后台播放和减少动态开关，来源异常从失败摘要或歌曲信息进入。
- 360–480dp 手机竖屏，覆盖系统大字体与 2.0× 压力测试。
- 多值流派允许多类归属；手动分类支持多选；分类计数按每类去重歌曲数。
- 保留下一首播放/添加到队列，在歌曲菜单内原地勾选反馈、再次点按取消；全应用不使用 Toast/Snackbar，也不使用“成功 + 撤销”提示横幅，仅保留需处理的持久内嵌错误槽；不提供队列页面。
- 曲库只保留吸顶全宽搜索框（内容宽，18dp 页边距、<375dp 为 16dp，sticky 不透明底，列表在下方滚动不被遮挡）与默认顺序歌曲列表；原曲库筛选/排序 Chips 移出首屏，排序功能整体移除（所有列表仅固定默认顺序，移除排序面板）。
- 搜索页与曲库共用同一搜索框几何（进入时位置尺寸不变，吸顶状态进入也保持视口纵坐标），左侧放大镜原位变为返回图标；输入框下方为可左右滑动的范围筛选条（全部/歌曲/歌手/分类/歌单/多选，随头部一起吸顶）。
- 当前播放行不再显示“当前播放”文字徽标，改为封面 50% vinyl 遮罩 + 4 根律动波纹（暂停与减少动态静止），曲名保留 accent 色并附读屏状态。
- 边界说明（2026-12-25）：本轮仅修改 `docs/design` 设计稿与原型，**Flutter 代码（`app/lib`）、`docs/product`、`AGENTS.md` 与 `scripts/` 尚未按 v1.4.0 同步**，需维护者另行明确授权后再实施。
- 本地备份包含收藏、歌单、手动分类、最近播放和设置；恢复为整包替换，先差异预览并成功安全备份，失败回滚。

## 3. 页面与原型完成矩阵

| 页面 ID | 路由 | 文档 | 原型 |
| --- | --- | --- | --- |
| PAGE-ONBOARDING | `/onboarding` | 已定义 | 可演示 |
| PAGE-LIBRARY | `/library` | 已定义 | 可演示 |
| PAGE-ARTISTS | `/artists` | 已定义 | 可演示 |
| PAGE-ARTIST-DETAIL | `/artists/:artistId` | 已定义 | 可演示 |
| PAGE-GENRES | `/genres` | 已定义 | 可演示 |
| PAGE-GENRE-DETAIL | `/genres/:genreId` | 已定义 | 可演示 |
| PAGE-SEARCH | `/search` | 已定义 | 可演示 |
| PAGE-MINE | `/mine` | 已定义 | 可演示 |
| PAGE-FAVORITES | `/favorites` | 已定义 | 可演示 |
| PAGE-RECENT | `/recent` | 已定义 | 可演示 |
| PAGE-PLAYLISTS | `/playlists` | 已定义 | 可演示 |
| PAGE-PLAYLIST-DETAIL | `/playlists/:playlistId` | 已定义 | 可演示 |
| PAGE-PLAYER | `/player` | 已定义 | 可演示 |
| PAGE-TRACK-INFO | `/tracks/:trackId` | 已定义 | 可演示 |
| PAGE-SETTINGS | `/settings` | 已定义 | 可演示 |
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
- 导航：自定义 `FloatingNavBar`，处理系统 `viewPadding`、内容底部留白与播放快照；固定三槽跨路由保持同一 widget/布局锚点，详情页中央播放暂停，播放页不重复创建切歌或主播放按钮。
- 路由：使用 PAGES 稳定路径；路由参数由实际稳定 ID 提供，不使用数组下标作身份。
- 列表：虚拟化、按尺寸缓存、离屏取消；状态规则由领域层提供，UI 不自行推断。
- 搜索吸顶：用 `CustomScrollView` + `SliverPersistentHeader(pinned: true)`（或等效吸顶委托），delegate 背景使用不透明 `background`、底部含 1dp `line` 分隔线（仅在滚动偏移 >0 时显示）。不要用 `Stack` 浮层把搜索框压在 `ListView` 上方，否则首行会被盖或顶部留缝透出列表。
- 搜索框几何共享：曲库入口（只读按钮态）与搜索页真实 `TextField` 复用同一外壳组件（同宽、同高 52dp、同 `radius.search` 16dp、同内边距），左侧 48dp 槽位内 `search` 与 `chevron-left` 图标交叉淡入；进入搜索页时不要先清掉搜索上下文，返回时恢复曲库 `ScrollController` 偏移。
- 列表默认顺序：删除曲库 `_sortRow`、`showSortSheet` 入口与歌手/详情/搜索排序按钮；浏览查询固定默认 `TrackSort.title`（收藏、歌单、最近用各自固定默认顺序），不再提供 `setSort` 入口。
- 封面律动：44dp 封面 `Stack` 上叠 `IgnorePointer` 的 `Container(color: vinyl.withValues(alpha: 0.5))` 与居中 4 根律动柱（3dp 宽、间距 2dp、最大高 16dp）；`AnimationController` 仅在 `playing && !reducedMotion && 行可见` 时 repeat，暂停/离屏/减少动态时 `stop()` 并保持静态 `scaleY`（0.3 / 0.8 / 0.55 / 1.0）；行 `Semantics` 标注“正在播放 / 当前曲目已暂停”，遮罩设 `excludeSemantics: true`。
- 原地反馈替代撤销横幅：歌曲菜单中“下一首播放 / 添加到队列 / 收藏”用带 `aria-pressed`（Flutter `Semantics(toggled: ...)` 或 `button: true, checked: ...`）的开关行，点击只 `setState`/更新 Provider 不 `pop` 菜单；批量操作摘要在多选面板内展示，不弹全局横幅。
- 动效与无障碍：共享同一状态机的正常/reduced-motion 分支，TalkBack 与字体测试进入验收。

## 6. 当前预览

- [音乐库（吸顶搜索框 + 封面律动遮罩）](previews/library.jpg)
- [音乐库（滚动吸顶态）](previews/library-scrolled.jpg)
- [搜索页（返回图标 + 可横滑范围筛选条）](previews/search.jpg)
- [歌曲菜单（原地勾选反馈，无提示横幅）](previews/song-menu.jpg)
- [正在播放](previews/player.jpg)
- [设置](previews/settings.jpg)
- [空状态](previews/empty.jpg)

## 7. 验证与开工门禁

- 文档一致性：项目根目录运行 `python scripts/validate_design.py`，须退出 0。
- 已有验证记录：[2026-12-23 设计原型验证](../qa/reports/2026-12-23-design-prototype.md)；[2026-12-23 紧凑导航与原位播放控制验证](../qa/reports/2026-12-23-compact-persistent-player-nav.md)；[2026-12-23 上下文底部控制与无 Toast 播放页验证](../qa/reports/2026-12-23-contextual-player-controls.md)；[2026-12-23 播放区、启动与设置精简验证](../qa/reports/2026-12-23-player-density-startup-settings.md)。
- 开工前：维护者明确批准本设计包；随后按 `docs/eng/PLAN.md` 和测试策略实施。
- 实现验收：页面矩阵逐项对照，五条流程、异常分支、360/390/480dp、系统大字体、2.0×、TalkBack、reduced-motion 均有证据。
- 仍需真机验证：扫描、权限、格式、播放、后台、设备断连、覆盖更新和备份恢复。未完成前不得标为已支持。
- 2026-12-25 v1.4.0 原型验证记录（环境：Windows 10/11，无头 Chrome 通过 CDP 直连，`file://` 打开 `prototype.html`，视口 1264×1200，非 Flutter 真机证据）：搜索框内容宽（354dp，360dp 窄屏页边距 16dp 且无横向页面滚动）、高 52dp、圆角 16dp；吸顶后顶边与滚动口顶边差值 0px、底色不透明、列表行命中测试均被头部遮住且头部下方 `elementFromPoint` 均命中头部；点击吸顶态搜索框进入搜索页搜索框视口纵坐标保持不变；搜索页自动聚焦、输入时不丢焦点、清除按钮随输入显隐、范围条 `scrollWidth > clientWidth` 可横滑且右缘渐隐在滑到底时消失；返回栈恢复搜索词/范围，左侧返回恢复曲库滚动偏移；18 个页面逐一检查无“排序”入口、无“撤销”文案、无横幅/Snackbar；封面律动像素差分播放态两帧间有变化像素、暂停与减少动态下变化像素为 0。`python scripts/validate_design.py` 退出 0。TalkBack、真机字体缩放与 Flutter Widget 测试：**未测**（本轮不改代码）。
