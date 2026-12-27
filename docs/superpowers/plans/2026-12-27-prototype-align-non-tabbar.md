---
id: PLAN-PROTOTYPE-ALIGN-NON-TABBAR-20261227
title: 非 Tab 栏模块原型样式对齐与 v1.12 弹窗落地实施计划
status: completed
owner: 项目维护者
version: 1.0.0
updated: 2026-12-27
supersedes: null
tags: [plan, flutter, design, prototype, overlay]
---

# 非 Tab 栏模块原型样式对齐与 v1.12 弹窗落地实施计划

## 1. 授权与基线

- 维护者当次指令（2026-12-27）：「音乐播放器项目，从主分支新建一个设计修改分支按照原型设计图样式修改代码，务必保证代码按照原型图样式实现，tabbar模块的先不要做」。
- 实现分支：`design/prototype-align-v112`，从本地/远端一致的 `main`（`f3e965a`）直接切出；不使用额外 worktree，不合并 `main`、不打 tag、不建 Release。
- 视觉与交互权威：`docs/design/prototype.html`（v1.12.0）、`DESIGN.md`、`PAGES.md`、`IMPLEMENTATION-HANDOFF.md`、`tokens.json`，以及已批准规格 `docs/superpowers/specs/2026-12-27-toast-dialog-system-design.md`。
- 弹窗实施方法来源：`docs/superpowers/plans/2026-12-27-toast-dialog-overlay-implementation.md` Task 1–7（接口、token、尺寸、寿命与抑制规则按其执行）。

## 2. 范围与边界

### 2.1 本轮实现（非 Tab 栏）

1. **曲库 `PAGE-LIBRARY`**：标题「所有音乐」24/800；吸顶全宽搜索框入口（高 52dp、R16、左右 18dp（<375dp 为 16dp）、不透明 `background` 底、吸顶后 1dp `line` 分隔线）；移除筛选/排序 Chips、排序按钮与 `showSortSheet` 入口，固定 `TrackSort.title`；列表保留多选（长按或歌曲菜单「选择」进入）与轻量扫描进度、失败摘要入口；空/加载/错误态保留吸顶搜索框。
2. **搜索 `PAGE-SEARCH`**：与曲库共享 `SearchBarShell` 几何（52dp、R16、左侧 48dp 槽位搜索/返回图标、清除按钮 48dp）；标题「搜索」与搜索框吸顶结构使曲库点击原位进入时搜索框视口坐标不变；下方横滑范围条 `全部 / 歌曲 / 歌手 / 分类 / 歌单 / 多选`（40dp 视觉胶囊 + 上下各 4dp 扩展至 48dp 热区、8dp 间距、右缘 32dp 渐隐仅在可继续滚动时显示、非歌曲范围禁用多选）；空词按原型显示分组内容；`全部` 分组展示歌曲/歌手/分类/歌单；无排序；进详情/播放页再返回保留搜索词、范围与滚动（Riverpod 状态保留 + 曲库 `push` 保栈）；左返回与系统返回回曲库并恢复滚动。无结果显示 `没有找到「关键词」`、提示文案与清除按钮。
3. **歌曲行 `TrackTile`**：对齐 `.song`（左右内边距 6dp、垂直 9dp、行圆角 12dp、行最小高 62dp、封面 44×44 R9、间距 11dp、曲名 15/600 最多两行、副行 `歌手 · 流派1 / 流派2` 12sp 单行省略、右侧时长 11sp 等宽数字与 48×48dp 更多按钮）；当前播放行封面叠 50% vinyl 遮罩 + 4 根 3dp 宽律动条（间距 2dp、最大高 16dp；播放且非减少动态时动画，暂停/减少动态固定 `scaleY = 0.3/0.8/0.55/1.0`）、曲名 `accent` 色、读屏「正在播放 / 当前曲目已暂停」，去掉旧 `ListTile` 卡片感与当前文字徽标。
4. **分类页 `/genres`**：复用 `CategoryCoverCard` 四宫格横卡（卡高 88dp、R16、内边距 12dp、卡间距 12dp、左 60×60 R12 2×2 拼贴格间 2dp 底 `accentSoft`、缺格音符兜底 14dp 图标、名称 15/700、计数 `N 首去重歌曲` 12/600 accentFg、代表曲 ` · ` 连接、未分类副行「保留文件原始空标签」、右侧 18dp 箭头）；骨架与真卡同尺寸零 CLS。数据层 `GenreSummary` 增补 `artworkRefs`、`representativeTitles`，在 DAO 层一次查询派生。
5. **歌手页 `/artists`**：复用 `CircleBrowseItem`（去卡片透明底、120×120dp 正圆代表封面、下方 12dp 居中歌手名 14/600 单行省略、外框高 156dp、列距 12dp 行距 20dp、2 列网格、未知歌手置后）；去掉页内搜索框（原型无）；副说明 12sp muted；`CircleBrowseSkeleton` 同尺寸骨架。`ArtistSummary` 增补代表封面 `artworkRef`（代表曲按标题默认顺序首个非空封面）。**与专辑页共用完全一致的布局模板**（统一两页标题/说明字号与内边距）。
6. **歌手/专辑沉浸详情共用模板**：抽出共享 `ImmersiveTrackDetailView`，`ArtistDetailPage` 与 `AlbumDetailPage` 共同使用，严格对齐原型：44% 屏高头图顶到 `y=0` 与状态栏重叠（`AnnotatedRegion` 浅色状态栏图标）；左上吸顶返回圆钮、右上吸顶搜索圆钮（48×48dp、白 94% 底深图标，偏移 `viewPadding.top + 8`）；头图底部居中名称 26/800 白字（去掉原型没有的副行）；全屏背景固定渐变 `cTop→cHero(头图底)→cMid(64%屏高)→cBtm(屏底)` 从头图底 `cHero` 起笔延伸到屏幕最底，头图 scrim 末端与背景层在头图底严格同色无缝；下半部左「播放全部」accent 胶囊（高 52dp，按当前模式起播不改模式）+ 右 52×52dp 批量圆钮（`aria-pressed`/`selected` 语义，进入批量变关闭图标）；模式说明 `按当前播放模式开始：… · 共 N 首`；批量面板**内联在操作条下方**（原型 `.detail-batch-panel`：暗色半透 `rgba(14,22,28,.7)` R14 白字，顶行 `已选 N 首` + `全选本页/清空选择` + `退出`，下方两个等宽按钮「加入歌单」「加入播放列表」高 48dp R12、0 选禁用），去掉旧的底部悬浮白色面板与页内 `detail-msg` 横幅，提交结果走 v1.12 底部消息 Toast / 顶部重要提示卡；普通行与选择行样式按原型（选择行左 24dp 圆勾 + 44 封面 + 标题 14/600 + `歌手 · 时长`，选中行浅白底，不再用深色卡片块）；页内搜索栏吸顶（白圆钮返回 + 高 48dp R999 白胶囊输入框 placeholder「搜索本歌手的歌曲/本专辑的歌曲」 + 「取消」48dp），空词时下方结果容器为 `SizedBox.shrink()` 高度 0（只有渐变背景），输入局部过滤不重建输入框，系统返回先收起搜索并归还焦点给搜索按钮。保留 `albumHeroKey/albumPlayAllKey/albumBatchButtonKey` 兼容键并新增歌手对应键。
7. **播放页 `/player` 非底栏部分**：页内**不新增**播放/暂停或切歌按钮（播放/暂停由底部小唱片承担）；顺序为：顶部返回 + 居中「正在播放」24/800 → 居中曲名 22/700 与 `歌手 · 流派` 12sp 副行 → 240×240dp `VinylTurntable`（见 §2.2）→ 模式/收藏/更多按钮行（左单模式按钮 48dp 四态切换图标区分 `format_list_bulleted/shuffle/repeat/repeat_one` 或原型 `list` 图标 + 非顺序模式 selected accent 与底部 4dp 小圆点；右收藏 accent 心形与更多 48dp）→ 进度 `Slider`（轨道 5dp、触控 48dp）+ 时间行紧贴按钮行下方（间距 0）；按钮行与唱盘区间距按原型塌陷后 112dp；底部留白 `122 + viewPadding.bottom`（页面可滚动防小屏 2.0× 溢出）。收藏/切模式原地反馈不弹横幅；播放错误/断连/通知权限拒绝改走 v1.12 顶部重要提示卡（按 Task 6 监听规则，不重写 `player_providers.dart` 状态机）。

### 2.2 黑胶唱机 `VinylTurntable` 精确结构（240dp 正圆，无方形机箱背景）

- 圆形拉丝金属唱盘 `platter`：`SweepGradient` 模拟 CSS `conic-gradient(from 210deg, #BFC9CE, #EFF3F5 42deg, #BAC5CB 96deg, #E9EEF0 160deg, #B6C2C8 220deg, #EDF1F3 285deg, #BFC9CE)`，外圈柔和投影 + 内描边；圆周频闪刻度点 `CustomPainter` 画在内径 91%–96% 环带（每 6° 一短刻线，色 `rgba(71,85,92,.55)`、透明度 0.55）。
- 黑胶旋转层 `vinyl-rotor`：位于 inset 7%（直径 206.4dp），`CustomPainter` 画 1px/2.1px/3.2px/4.3px 交替深浅同心纹路与外缘槽线，仅 `playing` 且非 reduced-motion 时 24s 线性旋转，暂停 `stop()` 原地冻结角度（恢复从当前角度续转，切歌不重置旋转控制器，仅随状态变）；中心标签随唱片旋转，直径为唱片 36%（约 74.3dp），2dp 米白描边：`hasCover && artist非空` 时圆形封面（`File` 裁切圆，加载失败回退默认标签），否则默认暖陶土色径向渐变（`#D98C68→#B45E3E→#9B4E32`）标签写 `MINUSIC`（8sp 加宽字距）/ `33⅓ RPM · SIDE A`。
- 非旋转固定层：黑胶高光（`SweepGradient` 18°–52° 与 176°–232° 白色透明扇形，透明度 ≤0.16，置于旋转层之上不随转）+ 中心 7×7dp 金属主轴（径向白→银渐变 + 深色细边）。
- 唱臂 `CustomPainter`（按原型 SVG 1:1 坐标）：转轴位于唱盘坐标 `(212, 37)`（即原型 `.tonearm` `left:188,top:19` 加 `viewBox` 原点偏移 `(24,18)`）；`Transform` 画布绕轴心旋转 `-12°`（暂停停靠外缘）或 `+10°`（播放落针纹路区），动画 320ms `Cubic(0.23,1,0.32,1)`（减少动态直接跳变）；画尾端 9×15 R3 配重、金属渐变直管 `M 0 0 L 0 54 Q -1 62 -8 70`（宽 3 圆头）、倾斜唱头 `M -8 70 L -14 79`（宽 8 深灰 `#3B444A`）与唱针圆点 `(-15,81) r2`（金 `#C9A462`）；轴心不旋转的外 r13 金属圆与内 r5.5 圆最后绘制压在直管根部。
- 状态 LED（`left:30% bottom:4%` 6×6 圆点，播放时 accent 带微光否则 `#C2CCD1`）与右下 `33⅓ RPM` 刻字（6sp `#7E8C93`）。整唱机 `Semantics(image: true, label: l10n.turntablePlaying/turntablePaused)`，装饰子层 `excludeSemantics: true`；Widget 键 `vinylTurntableKey` 供尺寸/角度测试。

8. **歌曲菜单原地开关**：底部面板标题为歌曲名（18/700）+ 关闭钮；顺序按原型：收藏 → 下一首播放 → 添加到队列 → 加入歌单 → 手动分类 → 选择歌曲（有回调时）→ 歌曲信息；行最小高 50dp、底部分隔线。前三项为原地开关（`Semantics(button: true, checked: ...)`）：点「收藏」直接切换收藏状态不关闭菜单、无撤销横幅/无 Toast；点「下一首播放」调 `engine.queueNext` 并记 `entryId`，再次点同一项调 `engine.undoQueueEdit(entryId)` 取消（撤销失败在行内显示原因文案，不弹横幅）；「添加到队列」同理用 `appendQueue` / `undoQueueEdit` 切换本面板内该曲的已加入状态；切换其它曲目标记 `queueNext` 前先清理旧的未消费 `entryId` 避免重复堆积；跨页再打开菜单通过读取当前播放队列 `manual` 队列条目恢复该曲是否已在队列中的选中态（若引擎暴露快照队列查询，否则保持面板会话内状态并标注边界）。

### 2.3 v1.12 Toast 与 Dialog 弹窗系统

- 按计划 Task 1–6 全量落地：`AppOverlayColors`（明暗两套，`AppTheme.build` 同时注册 `light` 或 `dark` 到对应亮暗主题）、双槽位 Notifier（3s/4.5s、暂停/生命周期/抑制/不补发/去重 32 key）、`MessageToastCard`/`ImportantAlertCard`（横滑关、48dp 触控、亮白暗 `#24323B`）、`AppDialogShell`/`AppDialogSummaryBox`/`AppDialogErrorBox`/`showAppDialog`/`showAppErrorDialog`（宽 ≤320、R24、48dp 等宽双按钮、默认聚焦取消、busy 锁返回与按钮、键盘上方 16dp、框内报错）、`AppOverlayHost` 挂在 `MaterialApp.router.builder`（监听 `router.routerDelegate` 获取当前路径用于设置页 32dp 判断，位于 root Navigator 之上）。
- 迁移 `queue_launcher`、备份 providers、共享底部面板（歌单选择、手动分类、批量分类、歌曲菜单）、收藏/最近/歌单/歌单详情、来源、曲库/搜索/筛选列表、设置（保留一次性恢复消费防重弹）/外观（补入，原计划漏列）/备份/恢复、播放页；`showPlaylistNameDialog` 改 `AppDialogShell`（保留签名与 `CollectionsFailure` 框内报错）；曲库 `_showFailures` 长列表从 `AlertDialog` 改为底部面板。

### 2.4 明确不做（Tab 栏模块与后置项）

- 不改 `app/lib/shared/widgets/floating_nav_bar.dart` 与 `app/lib/core/router/app_shell.dart` 的底部 Tab 栏/底座/小唱片显隐三态与 `/player` 底栏切歌键；Tab 栏 R34 贝塞尔底座、纯图标胶囊、`mode-tabbar/mode-fab/mode-off` 全局收敛留给导航模块。
- 不做歌词、完整队列管理页、M3U、EQ、双路交叉淡化；不合并任何历史探索分支。

## 3. 对 v1.12 弹窗计划 D1–D4 的裁决记录

- **Ruling D1（分支与 worktree）**：按维护者本次指令直接在本仓库 `main` 切 `design/prototype-align-v112`（而非另建 `lmp-overlay-impl` worktree 与 `feat/toast-dialog-overlay`）。原因：维护者明确指定「一个设计修改分支」承载非 Tab 栏原型落地。代价：弹窗与非 Tab 栏页面同处一个分支，审阅面较大，但同属已批准视觉基线。
- **Ruling D2（circular-home-v2）**：`main` 历史记录显示设计探索分支已清理，仅 `main` 存在；不合并任何圆形首页探索分支。
- **Ruling D3（废弃文件删除）**：删除前先用 `git grep` 确认全库 0 引用，打印 3 个绝对路径，先备份至 `E:/deepseek-harness/_archive/2026-12-27-lmp-non-tabbar-cleanup/`（保留相对目录结构），再 `git rm`；回退命令 `git checkout f3e965a -- <相对路径>`。同理处理已无入口的 `sort_sheet.dart` 及其专属测试（排序功能已被设计正式移除，测试改为断言无排序入口）。
- **Ruling D4（暗色弹窗生效）**：当前 `main` 的 `app.dart` 已实现 `darkTheme` 与 `themeMode`（计划 §1.1 的现场描述早于 v1.11 合入已过时）。因此 `AppTheme.build` 在 `brightness == dark` 时注册 `AppOverlayColors.dark`、浅色注册 `AppOverlayColors.light`，使外观页深色模式立即呈现深色 Toast（这正是维护者「暗色主题 toast 用暗色」的确认要求），不修改外观页设置逻辑。

## 4. 验证与交付门禁

- TDD：先写/改组件与页面测试并确认失败，再实现跑绿；重点覆盖 360/390/480dp、2.0× 字体无 Overflow、48dp 热区、reduced-motion 静止、暂停冻结角度、Tab 栏既有测试不回归（仅更新与「去撤销/去内嵌反馈/去排序/播放页新布局」直接相关的断言）。
- 工具链：Flutter 3.50.4 绝对路径 `E:/deepseek-harness/work-workspace/.tools/flutter-3.50.4/bin/flutter.bat` / `dart.bat`；跑测试前清理残留 `flutter_tester` 防 DLL 锁。
- 门禁：`dart format --set-exit-if-changed`、`flutter analyze --no-pub` 0 issue、`flutter test --no-pub` 全绿、Python `scripts/validate_design.py` exit 0、`git diff --check` exit 0。
- 证据报告：`docs/qa/reports/2026-12-27-prototype-align-non-tabbar.md`（记录命令退出码、测试数、未测边界如 Android 真机/TalkBack/壁纸 API 26 回退）。文档同步 `docs/INDEX.md`、`STATUS.md`、`HANDOFF.md`、`CHANGELOG.md`。
- Git：完成验证后提交并 push `origin/design/prototype-align-v112`（遵守全局「提交即 push」授权；不合并 main）。
