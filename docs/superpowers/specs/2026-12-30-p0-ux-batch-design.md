---
id: SPEC-2026-12-30-P0-UX-BATCH
title: P0 UX 批次修复与视觉统一（Tabbar/小唱片/首页/播放页/通知条/Sheet/主题/多语言/图标）设计与技术方案
status: approved
owner: 项目维护者
updated: 2026-12-30
tags: [p0, ux, tabbar, mini-disc, player, toast, bottom-sheet, theme, i18n, lucide]
---

# P0 UX 批次修复与视觉统一：自包含设计与技术方案（待确认）

> **当前状态：`approved`（维护者已确认并要求优先处理 P0 实施编码；下列「维护者最终补充口径」优先于前文候选默认值）。**
>
> 本方案自包含：另一会话仅凭本文与所列仓库文件即可接续实施。
> 关联候选交互草稿：`design/p0-ux-candidates/index.html`（可直接用 Chrome/Edge 打开）及预览图 `preview-board-zh.png` / `preview-board-en.png`、自动审计 `audit-result.json`。
> 本轮方案阶段使用的 skills：`systematic-debugging`（逐项先查根因再提方案）、`impeccable`（界面几何/尺寸与视觉一致性规范，仅读取 context，未执行 Web hook 改码）。

## 0. 结论先行与边界

- 本批共归并为 **16 个工作流（W1–W16）**，覆盖主人消息里全部非空条目；主人编号中的 **4、9 为空行**，不虚构需求（如主人后续补写再并入）。
- 已用真机 `adb` 核对现场：设备 **Xiaomi 2201122C（小米 12 Pro）**，序列号 `ae7b51b1`，覆盖分辨率 1080×2400、覆盖密度 420dpi（逻辑宽约 **411dp**），已装包 `com.lemonsleet.minusic` `0.2.0+8`。真机当时停在播放页，UI 树证实：同屏同时存在两个播放/暂停按钮（页内 64dp 圆钮 bounds `[456,1870][624,2038]` 与底部 56dp 圆钮 `[466,2130][614,2277]`），歌名/歌手底缘（y=1341）与进度条（y=1662）之间留有约 **320px（≈122dp）** 的空白断层，模式键/侧键带 `surface` 或 `accentSoft` 圆底。
- 本批有若干条目**推翻现有 approved 契约**，因此必须先确认本方案与候选稿，再一次性同步 `DESIGN/PAGES/MOTION/prototype.html/validate_design.py/prototype_behavior_check.js` 和 Flutter 代码。被推翻的旧口径包括：
  1. 2026-12-29 “非播放页点中央小唱片纯进入 PLAYER、不续播、不起播”（`PAGES.md` §1/§2、`DESIGN.md` 77/110 行、`app_shell.dart:96-99` 注释，`scripts/validate_design.py:80` 硬编码断言）。
  2. 2026-12-29 “播放页控制行五键含独立大圆播放钮 + 底部 56dp 纯色按钮双播放键”（`PAGES.md` §2、`validate_design.py:78`）。
  3. v1.12.0 “顶部重要 Toast 不自动消失、只手动/横滑/恢复关闭，位置状态栏下 8dp”（`DESIGN.md` 171 行、`PAGES.md` §3、`validate_design.py:134` 硬编码断言 `"不自动消失"`）。
  4. 2026-12-29 “直臂拖拽落针 = 按位置 seek 并播放、拖出暂停”（`DESIGN.md` 102 行、唱臂几何断言脚本）。
  5. 来源页 `/sources` 保留 `NavMode.fab` 小唱片（`app_shell.dart:142`、`PAGES.md` §1 非设置页均留小唱片）。
  6. 存量页面允许 `Icons.*` 增量迁移（`AGENTS.md` 与 `UI-LIBRARY.md` 原写“存量增量替换”，主人本轮明确要求**所有图标不再用 Material 图标**，范围升级为全量替换 `Icons.*` 的 203 处代码引用（另有 `ui.dart` 注释提及 1 处））。

## 1. 根因与方案总表（逐条对照主人原话）

| 编号 | 主人原话（压缩） | 代码级根因（已核实） | 方案工作流 | 关键改动 |
|---|---|---|---|---|
| P0-1 | tabbar不能随键盘一同弹起 | `app_shell.dart:166` `Scaffold(extendBody:true)` 默认 `resizeToAvoidBottomInset:true`；键盘弹起收缩 body，`Positioned(bottom:0)` 的 `FloatingNavBar` 被顶到键盘上方悬在半空 | W1 | `AppShell` Scaffold 设 `resizeToAvoidBottomInset:false`，Tabbar 与 fab 小唱片留在屏幕原底部（键盘自然盖住）；文本输入框靠 Flutter `EditableText` 自带 `viewInsets` 滚动与 Sheet `viewInsets.bottom` 留白保证输入可见。键盘态若主人更想隐藏 Tabbar，见 D1 备选 |
| P0-2 | 点击小唱片会出现没有任何反应的情况 | ① 非播放页 `AppShell._openPlayerFromNav`（`app_shell.dart:96-120`）被写死为“纯进页不改变播放状态”，暂停态点了只翻页不出声，感受像没反应；② 播放页底钮 `app_shell.dart:206` 在 `isUnavailable`（`error`/`deviceLost`）或 `isLoading` 时直接 `return`，且 `FloatingNavBar` 把 `onCenter` 设为 `null`（`canTapCenter` 170–173 行），表现与“死按钮”无异；③ `open()` 里 `catch (_) {}` 静默吞掉路由失败，无任何反馈 | W2 | 新小唱片四态行为表（见 §3.2），撤销“纯进页”；播放页底部 56dp 播放键在错误/断连态改走 `retry()`、加载态显示 20dp 小进度圈而非灰掉死按；路由异常 catch 后复位状态并发 Overlay 错误提示，不静默吞 |
| P0-3 | 带关闭的通知条自动关闭、左右滑动关闭、太高再往下移一个通知条高度 | 实际挂载在 `app.dart:101` 的是 `AppMessageOverlay`：`app_message_overlay.dart:45` 对 `UndoTone.warning` 直接 `return` 不排定时器（永不自动关）、65–131 行无横滑手势、`top: media.padding.top + 8`（67 行）太高盖住标题；另有 10+ 页面用 `InlineFeedbackBanner` 内嵌横幅，带 × 但无定时器、无横滑、占文档流推挤列表。库组件 `UiToastHost`（`ui/feedback.dart`）的 `important` 同样是仅手动关闭 | W3 | 全部收口到 root Overlay；顶部通知条位置改为 `viewPadding.top + 64dp`（原 8dp + 下移一个通知条高度 56dp）；保留 ×（48dp 热区）但默认 **5s** 自动关闭（带动作 6s，按住/悬停暂停，底部 2–3dp 倒计时细线），支持左右横滑（位移 ≥64dp 或速度 ≥500px/s）滑出关闭；移动 `build()` 内的 `_schedule` 副作用到 `ref.listen`/状态监听，防 build 期改状态 |
| P0-4 | 首页没有按照设计图实现 | `library_page.dart` 当前为：`全部歌曲` + 右上搜索/歌手两个小图标（434–468 行）+ 无扫描时也占高的 `SizedBox(height:48)` 空块（290–321 行）+ `_sortRow` 排序行（470–483 行，`Icons.sort` 与“按标题”）+ 文档流内嵌 `InlineFeedbackBanner` + 平铺 `ListView.builder`（搜索框不吸顶）+ 旧多选卡 `FilledButton.tonal`。对照 `DESIGN.md:131-138`、`PAGES.md` `PAGE-LIBRARY` 与原型 `libraryShell`：应为可滚走的大标题 + 吸顶 52dp 全宽搜索框入口 + 固定默认顺序（无排序行）+ 歌曲行 + Overlay 通知不占位。另外原型 `sectionTop("所有音乐")` 和预览图 `library.jpg`（2026-12-26 旧图）还带 `/library` 路由字标与旧痕迹，与 DESIGN 冲突，需同步清理 | W4 | 改 `CustomScrollView` + `SliverPersistentHeader(pinned)` 复用 `SearchWrapHeaderDelegate`：标题「所有音乐」滚走，52dp 全宽圆角 16 搜索框（左 20dp search 图标 + 「搜索歌名、歌手、歌单」）吸顶且不透明度 1；删除排序行与排序 provider 使用（`sort` 固定 `TrackSort.title`，`libraryFilterProvider` 移除 sort 入口或收敛只读）；删右上多余小图标与 48dp 空块；标题文案统一为 `所有音乐`（`l10n.allMusic` 对齐原型 `labels.library`）；歌曲行时长 `trailingText` 补齐、标题单行省略、去行尾心形角标保留菜单内收藏态（对齐原型 `.song`）；多选改底部四等分深色悬浮胶囊并复用 `immersiveNavHiddenProvider` 隐藏 Tabbar 与小唱片 |
| P0-5 | tabbar不能挡住内容 | `artists_page.dart`、`albums_page.dart` 网格 padding 底部为 **`0`**（`EdgeInsets.fromLTRB(inset, 18, inset, 0)`），最后一行直接滚到屏幕底缘，被悬浮小唱片（距屏底 31–87dp 区间）压住；`immersive_detail_scaffold.dart` 列表底部固定 `110` 但多选浮囊隐藏底栏后留白偏大；`FloatingNavBar` 在 fab 态命中外层高 75dp 且 `Stack` 覆盖列表 | W5 | 统一壳层底部净空计算 `bottomContentInset(context)`：有 Tabbar（`/library`、`/mine`）与有悬浮小唱片（fab 页）列表底部内容留白统一 **≥ `112dp + viewPadding.bottom`**（覆盖小唱片顶缘 87dp + 25dp 净空）；无小唱片页（设置全系、来源页、隐藏底栏多选态）统一 **32dp + `viewPadding.bottom`**。`artists/albums/search/playlist/recent/filtered` 等全部按同一 helper 取值并补滚到底最后一项底缘不进入导航包围盒的 widget 测试 |
| P0-6 | 无播放列表（首次启动）小唱片不能显示黑色，点击直接播放所有音乐 | `floating_nav_bar.dart:825` 小唱片外圆底色写死 `colors.vinyl`（`#101418` 近黑），无封面时 `_DiscArtwork`（892、899 行）`fallbackColor: colors.vinyl` 也涂黑；`AppShell` 点击只 push 播放页 | W2 / W6 | 新增无当前曲/无封面待机态：外圆改 `colors.accentSoft`（主题淡色底）+ 同心唱纹圈 + 中央 `music` Lucide 图标（`accentFg` 色），进度环轨道用低对比中性色不画满；有点播/队列封面但无封面图时用暖陶土或主题渐变标签而非纯黑圆。无当前曲目或队列空时点击：**直接查询全部音乐（固定标题序）按当前播放模式起播并打开播放页**（复用 `engine.play(requestId, firstTrackId, const TrackListParams(sort: TrackSort.title).toQuery(limit: 100000))` 与 `playbackOriginProvider = library`）；曲库真为空 → 只打开播放页空态并弹底部消息提示「曲库还没有歌曲」（轻量提示） |
| 1 | 底部小唱片视觉上要叠在 tabbar 上 | 代码 Stack 顺序唱片已在胶囊后绘制（叠在上方），但 `_VinylButton` `tabbar` 态阴影数组第一项是 `BoxShadow(color: colors.background, spreadRadius: 5)`（784 行），在白色胶囊上挖出一圈 **5dp 页面底色灰环**；同时进度环 `trackColor` 是 88% 白圆环（779 行），盖在黑唱片外圈形成一圈割裂的白圈，视觉不像“压/叠”在胶囊上 | W6 | 保留几何 `204×58` 胶囊、`top:-17dp` 凸起、56dp 外圈（按现有契约不变），去掉页面底色 `spreadRadius:5` 挖槽环，改为 **2dp `surface` 细描边 + 直接落在白胶囊上的柔和投影**（`0 8px 20px rgba(16,24,24,.20)`）；进度环轨道在 tabbar 态改为胶囊内浅色细轨或与唱片描边融合，不再用突兀白圈切断轮廓；底稿已在候选板卡片 1 呈现 |
| 2 | 小米 12 Pro 切换配色后应用背景配色没变 | `AppTheme.build`（`app_theme.dart:262-303`）`standard` 材质 `background` 恒为 `base.background`（`#F4F6F7`/`#12181C`），`neumorphic` 恒为 `#EEF4F6`/`#161E24`，与配色无关；只有 `glass` 才混入 accent。配色只改了 `accent/accentFg/accentSoft`，故整页背景不变。`FloatingNavBar._shellColors`（333–349 行）又硬编码了一串固定 hex 底色 | W7 | 标准/拟态/玻璃统一根据 palette 派生页面底色：浅色 `background = Color.lerp(base.background, palette.soft, 0.52)`（自定义色/壁纸色先由 accent 生成高对比安全 soft 再 lerp），深色 `Color.lerp(base.background, palette.darkSoft, 0.50)`；拟态 `surface` 与 `background` 同步取该 tint 底以保留拟态立体光感；`surface` 在 standard 下仍保持 `#FFFFFF` 高对比卡片。`FloatingNavBar._shellColors` 改为从 `colors.surface`/`colors.background` 派生，去掉硬编码 hex。`text`/`muted` 与新底色对比度断言 ≥4.5（不达标自动微调 lightness）。切换配色与切换浅/深模式均即时生效，并用 widget 像素/`Theme` 断言覆盖 |
| 3 | 英文下歌曲过渡选项字数多布局变形；主题配色文本显示不完全 | 过渡五卡一行 5 等分（`playback_settings_page.dart:312-320`），390dp 屏卡宽 ≈ `(390-36-24-32)/5 ≈ 59.6dp`，扣左右 padding 后文字可用宽仅约 **55dp**；英文 `Crossfade` 在 12.5sp 约需 62dp，`Natural blend`/`Beat blend` 换行挤压。`transitionName` 英文值分别为 `Beat blend / Natural blend / Crossfade / Gapless / Off`（`app_en.arb`）。配色 `_AccentCard`（`appearance_page.dart:203-227`）一行塞 **8 个** `Expanded` 圆点，每格宽仅约 40–44dp，英文名 `Zhuxian`(≈45dp)、`Huangying`(≈62dp) 必被 `TextOverflow.ellipsis` 省略成 `Zhu.../Huang...`。材质卡 `Neumorphic` 在 16sp 加 18dp 勾选位也会挤压；主题模式 `languageSystem` 英文为 `Follow system`（13 字符）在 3 段胶囊里也偏长 | W8 | 见 §5 详细防溢出契约：过渡卡推荐等宽 96dp 横滑卡（方案甲），`>=1.3×` 字号自动切纵向列表行；配色推荐 4×2 网格全名显示（方案甲），`>=1.3×` 切「圆点左+名称右」两列行；主题模式/语言英文标签收紧为 `System / Light / Dark`、`System / 中文 / English`；材质名 14sp 单行自适应（窄屏最小 12.5sp）+ 勾选图标内联或下方，2.0× 纵向堆叠。所有备选文案同步走 ARB，不写死英文常量 |
| 5 | 音乐来源页面不显示小唱片 | 路由 `/library/sources`、`/mine/sources` 在 `AppShell`（142 行）不匹配 `inPlayer`/`root`/`inSettings`，落到 `NavMode.fab` 显示小唱片；`sources_page.dart:93` 还硬编码底部预留 `122 + viewPadding.bottom` | W9 | 在 `AppShell` 增加 `inSources = RegExp(r'^/(library\|mine)/sources$').hasMatch(location)`，与 `inSettings` 一样隐藏整个底栏组件（不可点、不可聚焦、排除语义），页面底部留白改为 `32dp + viewPadding.bottom`（或 `bottomContentInset` 无 disc 分支） |
| 10 + 所有图标条目 | 图标需统一、现在太大；全部替换为 Lucide 或自绘，不要再用 Material 图标 | 代码中 `Icons.*` 共 **204 处，分布在 34 个业务/共享 Dart 文件**（`ui.dart` 注释另有 1 处提及），`CupertinoIcons` 0 处；大量 `IconButton(Icon(Icons.*, size:23-24))` 用 Material 粗实填充字形，和自研 `MinusicIcons`（24 viewBox、1.5 stroke 线稿）混排，大小粗细不一 | W10 | 不引第三方字体图标包，直接把 **Lucide 官方矢量路径（ISC 许可）** 并入现有 `MinusicIconData`（本身就是 24×24 SVG `d` 字符串 + `CustomPainter`，`ui/icons.dart:8-44`）扩到约 90 个图标，替换全部 203 处 `Icons.*` 代码引用；统一尺寸 token（见 §8），粗粒度移除 Material 默认 `IconButton` 圆底视觉改 `UiIconButton`/透明热区按钮。入库 Lucide ISC 许可证声明到 `docs/release/LICENSES.md` |
| 11 | 在唱片上拖动唱臂直接切下一曲，而不是快进 | `player_page.dart:153-167` `onArmPreview` 把唱臂角度换算成 `_dragPosition` 预览进度；`_onArmRelease`（416–447 行）落盘时执行 `controller.seek(ratio * durationMs)` + `playExplicit()`（快进/定位），拖出盘面 `pauseExplicit()` | W11 | 唱臂不再驱动 seek 预览：`_dragPosition` 只归进度滑杆使用，拖动唱臂时进度条保持真实播放位置。有效唱臂拖拽（位移超过 touch slop 的 pan，非点按）结束且针位在盘面落针区（`angle <= tonearmDropThresholdDegrees`）→ 调用与底部「下一曲」完全一致的 `engine.next(requestId)`（手动切歌通道，继承队列游标、`skipErrors`、媒体会话同步）；随后唱臂视觉抬至外圈并阻尼落针新曲（0° 起随进度走），不保留旧 seek 位置。拖回外部停靠区释放的语义见 D7（推荐仍保留暂停，或统一仅切歌由 D7 定） |
| 12 | 调整多语言系统，以英文作为主要语言翻译中文（不是默认设置为英文） | `app/l10n.yaml` 写 `template-arb-file: app_zh.arb`（中文为主模板）；存在散落的硬编码中文：`library_page.dart:388`「正在加载曲库…」、`ui/controls.dart:453`「显示密码/隐藏密码」、`database_downgrade_app.dart:29-38` 整段降级提示、`playlist_widgets.dart:23-25` 与 `recent_page.dart:97` 手拼 `年/月/日` 日期、`app_settings_repository.dart` 24 个自定义色名只有中文 | W12 | `l10n.yaml` 改为 `template-arb-file: app_en.arb`（英文为源文案、英文 key 描述与占位符类型定义放 `@key`），`app_zh.arb` 为从英文翻译的中文语言包；**不改变 App 默认语言**：`LanguageChoice.system` 仍为默认（跟随系统），不支持的非中英系统 locale 回退仍维持简体中文 `zh`（若主人想把跟随系统解析默认也改为 en，可另勾 D12，默认不改）。补齐硬编码中文入 ARB（保持 key 集合 351+ 中英严格 1:1），日期改 `DateFormat` 本地化；24 个传统色名英文用简短英文/拼音色名映射，中文保留原名。注意 `library_dao.dart` 里 `'未知歌手'` 是数据库排序哨兵值，**不得当 UI 文案盲改 SQL 常量**，只把 UI 展示层统一走 `l10n.unknownArtist`（DAO 如需脱钩另写测试保护排序语义） |
| 13 | 播放页返回按钮改成往下的箭头，且能往下互动关闭播放页 | `player_page.dart:550` `_PlayerHeader` 返回键是 `Icons.chevron_left_rounded`（左箭头），仅 `Navigator.maybePop`；路由转场 `app_router.dart:49-74` 进出都是 fade+16px 上移，没有下拉手势 | W13 | 返回图标改 Lucide `chevron-down`（24dp，stroke 1.75）；新增播放页下拉关闭手势：竖直下拉跟手平移 `Transform.translate` + 轻微透明度衰减（1 → 最低 0.35），松手位移 `>110dp` 或下甩速度 `>800px/s` 时动画滑出并 `Navigator.maybePop`，否则 180ms `easeOut` 回弹；返回按钮点击也走向下收起动画后 pop；路由返回过渡同步改为向下滑出（`reverseTransitionDuration: 220ms`），与交互关闭一致 |
| 语言/主题切换组件 | 再矮一点，且需要有滑动动画的效果 | `SettingsSegmented`（`settings_widgets.dart:144-208`）内段 `minHeight:48` + 上下 10 padding + 外容器 4 padding → 实际总高约 **56dp**；选中态是每个按钮各自换 `Material` 底色，切换时没有滑块移动动画。库组件 `UiSegmentedCapsule`（`ui/controls.dart:269-355`）也是各段独立变色 | W14 | 统一重写为**一颗滑动选中胶囊**：常态总高 **40dp**（外 padding 3dp、内段高 34dp、圆角 10dp），滑动块用 `AnimatedAlign`/`AnimatedPositioned` 按 `selectedIndex` 平移，时长 **180ms**、`Cubic(0.2,0.8,0.2,1)`（落在 `MOTION.md` 140–180ms 契约窗口内，并在 MOTION.md 补分段滑动条目），文字颜色 140ms 过渡；`SettingsSegmented` 直接复用/委托该实现，设置主页语言、外观页主题模式同时生效；`>=1.45×` 或 2.0× 大字切纵向等宽行高亮防挤压；减少动态下时长 0 |
| 播放页按钮与布局 | 进入播放页原唱片变播放暂停按钮；切歌四个按钮与播放暂停平行且无背景；点赞不要背景，和歌手名歌曲名整体往下移挨着播放进度条 | 现状双播放键：页内 `_PlayerPlayButton` 64dp accent 大圆（带 elevation 6 阴影）在 5 键 Row 中央（344–390 行），`AppShell` 又在底部画 56dp `_PlayerPlayPauseButton`；`_PlayerIconButton`（631–713 行）统一给 `Material(color: selected ? accentSoft : surface.withValues(alpha:.86), shape: CircleBorder())` 加了圆底，点赞和模式键都有圆底；歌名行在唱片下 28dp，之后用 `Spacer()`（282 行）把歌名和进度条硬生生隔开约 122dp | W15 | 播放页改**单播放键 + 单行五键平行无背景**（推荐方案 A，见 §4 精确几何）：取消页内 64dp `_PlayerPlayButton`；`AppShell` 在 `NavMode.player` 不再叠画底部悬浮 `FloatingNavBar`（改由 `PlayerPage` 页内底部统一渲染该行，保证精确对齐）；行内从左到右 `[模式, 上一曲, 56dp 实色 accent 播放/暂停圆钮, 下一曲, 当前列表]`，五键**同一 Row 同一中心 Y**，播放/暂停钮中心 x 在屏幕中线（承接小唱片原水平锚点），四个切歌/模式键透明无背景、22dp Lucide 图标（选中态只改 `accentFg` 色，单曲循环直接用 Lucide `repeat-1` 不再叠小 badge）；点赞按钮透明无背景（Lucide `heart`/`heart` 实填），`歌名 + 歌手·专辑 + 点赞` 整组移到紧贴进度条上方（间距 14dp），与进度条组成无断层整体；删除把底部写死 `122dp` 的 padding，改 `viewPadding.bottom + 12dp`（方案 A）或 `+44dp`（方案 B） |
| BottomSheet | 去掉所有右上角叉号，且不要半透明 | 面板壳 `AppBottomSheet`（`app_bottom_sheet.dart:259`）与 `UiSheet`（`ui/surfaces.dart:235`）底色直接用 `colors.surface`，玻璃材质下 `surface` 是 **0.88 alpha**（`app_theme.dart:293`），导致透过面板能看到下层文字；`UiColors.elevatedSurface` 在暗色也只是 `Color.lerp(colors.surface, colors.text, 0.08)`（仍带 alpha）。右上角叉号共 **7 处面板标题栏叉号代码点**：`track_actions_sheet.dart:111-115`、`sort_sheet.dart:31-36`、`playlist_picker_sheet.dart:75-81`、`player_page.dart:611-616`（`_SheetTitleRow`）、`playlist_detail_page.dart:299、368、598`（598 已核实属于添加歌曲 BottomSheet `playlistAddSongs` 标题栏；其中 `player_page.dart` 的 `_SheetTitleRow` 被更多菜单与歌单选择 2 个面板复用，合计影响 8 个面板标题）；`playlist_detail_page.dart:404` 底部「关闭」操作行不是右上角叉号，默认保留（可 D10 一并关） | W16 | 新增语义 token `AppColors.opaqueSurface`（`Color.alphaBlend(colors.surface, baseOpaqueSurface)` 保证最终 alpha=1.0，亮色 `#FFFFFF`、暗色 `#1C252B`/`#24323B` 抬升面），`AppBottomSheet`、`UiSheet`、底部歌词抽屉及 Sheet 内嵌卡片底色统一强制不透明；`showAppBottomSheet`/`showUiSheet` 保留深色遮罩 `barrierColor`（透明遮罩不是面板半透明）。删除上述全部面板右上角 X 按钮并让标题占满或居中（按各面板原对齐风格），保留抓手（可点关闭）、下拉手势（含列表到顶接力）、点遮罩与系统返回关闭 |

## 2. 候选草稿与自动审计证据

已生成未改动正式原型的候选评审材料，位于 `design/p0-ux-candidates/`：

- `index.html`：交互板（顶部可切中英文、1.0/1.3/2.0× 字号、360/390/411/480dp 宽、玻璃材质与玻璃下 Sheet 不透验证、4 套配色联动页面底色；播放页 A/B 布局切换；真实可点分段滑块动画；可拖拽横滑与自动倒计时的顶部通知卡；可下拉互动的播放页演示）。
- `preview-board-zh.png` / `preview-board-en.png`：Chrome headless 渲染预览图（2180×1560）。
- `audit-result.json`：Chrome `--headless=new` 实跑 `index.html?audit=1` 的输出，**`allPass: true`**，覆盖 8 组矩阵且交替验证播放页 A/B 布局。记录元数据包含生成时间、浏览器版本方式、来源文件和任务编号。候选稿首轮审计曾发现并修复两处问题（审计把 6px 手机边框误计入偏移；`ts > 1.3` 阈值漏掉正好 `1.3` 的情况导致 `Natural blend` 缩字溢出），改为 `>=1.3` 后全绿——该教训同样写入 Flutter 实现的阈值断言（**触发字号回退的条件用 `>= 1.3` 而非 `> 1.3`**）。

## 3. 小唱片与播放页状态机（实现验收标准）

### 3.1 `AppShell` 底栏模式收敛

- 完整 Tabbar（`NavMode.tabbar`）：仅 `/library`、`/mine` 根页，且非多选（多选时沿用 `immersiveNavHiddenProvider` 隐藏）。
- 悬浮小唱片（`NavMode.fab`）：其余非设置、非来源、非播放页，且未被多选/编辑页隐藏时。
- 播放页：不再由 `AppShell` 叠画独立底部 `FloatingNavBar`，改为播放页 `PlayerPage` 自绘底部统一控制行（飞入动画起点锚点仍用原小唱片几何：屏幕水平中心、底边距 `navBottomGap + viewPadding.bottom + (75 - 17)` 同一公式，保证进入播放页时「原小唱片 → 播放页大唱片 / 播放暂停锚点」连续无跳变）。若保留壳层绘制播放键再让 4 键在页内对齐到壳层 Y，会增加跨层测量耦合；因此统一由 `PlayerPage` 一行绘制最简单、最不易错位（D2 拍板）。
- 隐藏（`mode-off`）：`/settings/*` 全部子页、`/sources` 与所有 `/library/sources`、`/mine/sources`、多选态、编辑页、track-edit 沉浸态。
- 键盘弹出：壳层 `resizeToAvoidBottomInset: false`，底栏锚点不随 `viewInsets.bottom` 移动；Toast 底部消息胶囊仍按契约在键盘上方 `viewInsets.bottom + 8` 显示（Toast 是临时提示，不是常驻底栏）。

### 3.2 小唱片与播放/暂停按钮点击行为表（替代旧纯进页 B）

| 场景 | 播放状态 `status` | 非播放页小唱片点击（替换旧行为） | 播放页 56dp 播放/暂停钮点击 |
|---|---|---|---|
| 无当前曲 / 队列空，曲库非空 | `idle` 或恢复无曲 | 1) 从全部音乐（默认标题序）按当前播放模式起播首曲（若模式为随机则随机一首，`playbackOrigin = library`）；2) 并行/随后触发小唱片飞入打开播放页；不阻塞 UI 线程 | 播放页内若无曲目则显示空态播放键，点击尝试从全部音乐起播（与上同） |
| 曲库为空 | 无曲 | 打开播放页空态 + 底部消息 Toast「曲库还没有歌曲，先扫描或导入」（文案入 ARB） | 显示空态播放键，点击同样提示曲库为空（或聚焦空态按钮，禁止静默无反应） |
| 有当前曲且暂停 | `paused` | 恢复播放当前曲并打开播放页（回到主人熟悉的小唱片行为，消除“点了没反应”） | 播放 |
| 有当前曲且正在播放 | `playing` | 只打开播放页，不暂停（防止用户想进播放页却误暂停） | 暂停 |
| 错误 / 解码失败 / 设备断开恢复 | `error` / `deviceLost` | 调用 `engine.retryCurrent()`（若源仍离线不可恢复则发 Overlay 提示并展示原因），随后打开播放页展示详情/重试入口 | 调用 `retry()`（走 `retryCurrent`），按钮不置灰为死键 |
| 加载 / 定位中 | `loading` / `seeking` | 不重复提交切歌，但仍可打开播放页（若主人希望连进页也锁，D4 备选）；按钮显示 20dp 进度指示 | 显示进度指示并禁止重复提交（符合 DESIGN.md:112“加载时主按钮显示进度并禁止重复提交”） |

路由 `context.push('$prefix/player')` 不再 `catch (_) {}` 吞掉异常后静默结束：catch 内 `_finishDiscFlight()`、`_openingPlayer = false` 并发 Overlay 错误反馈；同时防止 `_discFlying` 看门狗与 route future 在 pop 才完成的语义交叉。

## 4. 播放页精确几何与手势（W13 / W15 / W11）

### 4.1 布局几何（390dp 基准，兼容 360/411/480dp 与 2× 字体）

从上到下：

1. `SafeArea(top)` + 顶栏高 48dp：左 Lucide `chevron-down`（24dp、48×48 热区、透明背景）、中「播放自 / 来源名」（保留 `PlaybackOrigin` 映射）、右 `more`（Lucide `ellipsis` 20dp、48 热区）。
2. 唱机舞台 `Expanded`（`flex:1`）：大黑胶居中（直径 `min(屏宽×0.80, 324dp)`，矮屏/大字体按 `_discSize` 收敛，下限 168dp），唱臂几何顺手对齐 HANDOFF 遗留项：原型最新舞台坐标（390 宽舞台 viewBox `0 0 390 302`、盘心 `(195,156)`、外盘直径基准 312）下 `pivot=(352,214)`、唱针/唱头点 `(302,86)`、停靠角 `ARM_REST=24`（当前 `vinyl_disc.dart:15` 为 `36`、`_pivot` 为相对盘心 `(+219k, -96k)` 的旧参数）。**注意坐标系换算，不能把舞台坐标 `(352,214)` 直接当唱片盒内坐标**：换算到 Flutter 唱片盒（左上角原点、边长 `size`）后盘心为 `(size/2, size/2)`，令 `k = size/312`，则 `_pivot = Offset(size/2 + 157*k, size/2 + 58*k)`（相对盘心 `+157, +58`）、`_needleBase = Offset(size/2 + 107*k, size/2 - 70*k)`（相对盘心 `+107, -70`），`tonearmRestDegrees` 改 `24`，`tonearmDropThresholdDegrees` 与外圈起点角按新臂角重算。实现时先核对 `_TonearmPainter` 是否使用同一 `_pivot/_needleBase` 绘制管臂与唱头（若有硬编码坐标须一并改为引用同一 getter），保证画出来的臂、命中的臂与角度数学三者一致。
3. 底部紧凑信息/控制组（紧贴排布，不再用 `Spacer` 把歌名和进度条拆开）：
   - `meta 组`：左 48dp 占位平衡 + `Expanded(歌名 21–22sp w500/w600 单行省略；4dp；歌手·专辑 13–14sp 单行省略)` + 右 48dp 无背景点赞按钮（Lucide `heart`，选中实填 `#D95F4B` 或主题 accent，默认沿用现有收藏红 `#D95F4B` 保持一致），整组中线对齐。
   - 间距 **14dp** → 进度滑杆（轨道 4–5dp、触控高 48dp）→ 时间行（12sp tabularFigures）。
   - 间距 **14dp** → **单行控制行**（高 56–64dp）：`Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.center)`，五个子项依次 `模式键(48×48) / 上一曲(48×48) / 播放暂停钮(56×56 accent 实色圆，白色 Lucide play/pause 24dp) / 下一曲(48×48) / 当前列表(48×48)`。五者垂直中心严格相等；四个侧键背景透明，图标 22dp Lucide（顺序用 `list` 或专用顺序图标、随机 `shuffle`、列表循环 `repeat`、单曲循环 `repeat-1`；下一曲 `skip-forward`；上一曲 `skip-back`；列表 `list-music`）。
   - 组下边距：方案 A = `viewPadding.bottom + 12dp`（播放/暂停钮靠近原小唱片底部锚点，飞入后壳层锚点立即被页内 56dp 播放键接替，视觉连续）；方案 B = `viewPadding.bottom + 44dp`（整组上移 32dp，更远离小米全面屏底部手势条，单手点按更稳）。
4. 反馈信息：播放页内联收藏/撤销与错误反馈改为不推挤主布局的局部浮层或 Overlay Toast（当前内嵌 `_InlineFeedback` 插在歌名和 `Spacer` 之间会把进度条进一步推来推去；建议收藏反馈只改心形与轻提示，错误重试走顶部 Overlay 通知卡，符合 W3 统一通道）。

### 4.2 下拉互动关闭（与唱臂/滑杆手势仲裁）

- 手势识别：在播放页根容器挂自定义竖直下拉识别（`GestureRecognizer` 或 `Listener` + 方向分类），满足以下条件才进入拖拽：
  - 起点不在：进度滑杆 48dp 触控带内、底部控制行按钮内、顶部按钮内、唱臂拖拽识别器热区（`VinylDisc` 的 `_armHitPad` 区域）内；
  - 首段位移满足 `dy > 14dp` 且 `dy > 1.2 * |dx|`（明显竖直向下意图，横向甩臂不误触关闭）。
- 跟手期：页面整体 `translateY(dy)`（只允许向下，向上 drag 归零不回弹越界）+ `opacity = (1 - dy/(pageHeight*1.4)).clamp(0.35, 1.0)`；遮罩/底色保持不透明或轻微淡出（用 `Opacity` 而非改变底色 alpha 以免透出下层模糊字）。
- 结束：位移 `>110dp` 或向下速度 `>800px/s` → 用 `AnimationController` 180ms 加速滑到 `pageHeight` 并 `Navigator.maybePop`（期间路由 pop 反向过渡与页面位移衔接，不闪回）；否则 180ms `Cubic(0.2,0.8,0.2,1)` 弹簧感回弹到 0。
- 减少动态（`disableAnimations`）：不跟手动画，超过阈值或点击下箭头直接立即 pop。
- 系统返回键/手势：保持 `maybePop` 返回上一页并恢复原列表位置；下箭头按钮与下拉手势、系统返回走同一个 `_closePlayer()` 出口。

## 5. 英文防变形与主题/语言切换组件契约（W8 / W14）

### 5.1 分段控件 `UiSlidingSegmented<T>`（新组件，放 `app/lib/ui/controls.dart`）

- `SettingsSegmented` 与外观主题模式、设置语言三选统一替换为该组件（原 `UiSegmentedCapsule` 也委托它或保持 API 兼容壳，避免测试大面积改签名）。
- 常态参数：外容器高 `40dp`（`padding: EdgeInsets.all(3)`，圆角 13），每段 `height:34dp`、圆角 10，选中胶囊背景 `colors.accent`、文字 `onAccent`（白，需满足与 accent 对比 ≥4.5），未选文字 `colors.muted`（或 `colors.text` 对比更安全，候选板用 `muted`，验收文字与槽底对比 ≥4.5）。
- 滑动动画：外层 `LayoutBuilder` 算单段宽 `w`，滑块 `Positioned(left:3, top:3, width:w, height:34)` + `AnimatedContainer(transform: Matrix4.translationValues(index*w, 0, 0), duration: 180ms, curve: Cubic(0.2,0.8,0.2,1))`（或直接 `AnimatedPositioned`）；`didUpdateWidget` 选中 index 变化时从当前插值继续滑动（支持连续点击打断不跳帧）；`disableAnimations` 时 `Duration.zero`。
- 语义：每段 `Semantics(button: true, selected: ...)` 保留，键盘左右方向键可切换选中并移动焦点（补齐原控件键盘可达性）。
- 自适应：`MediaQuery.textScalerOf(context).scale(13) >= 19.5`（约 1.45× 起）或横向可用宽 `< 300dp` 时改纵向堆叠列表（每行高 36dp，圆角胶囊随选中行切换），不做横向省略。

### 5.2 主题模式与语言英文标签

- `themeModeName(system)` 不再复用 `languageSystem` 的长句 `Follow system`，新增/改用专用 ARB：`themeModeSystem = "System" / "跟随系统"`（语言分段里的 `languageSystem` 英文也收紧为 `"System"`，下方备注 `languageCurrentSystem` 仍保留完整 `System (currently English)` / `跟随系统（当前为 English）` 解释）。
- 主题模式英文：`System / Light / Dark`；中文：`跟随系统 / 浅色 / 深色`。
- 语言分段英文界面：`System / 中文 / English`；中文界面：`跟随系统 / 中文 / English`。

### 5.3 歌曲过渡五选项（W8-A）

- 方案甲（推荐，候选板默认）：外层 `Row`/`SingleChildScrollView` 横向等宽卡片，每张固定宽 **96dp**、间距 8dp、内边距 `horizontal:4, vertical:9`，图标 20dp Lucide + 名称 **12sp**（`w600`，`maxLines:1`，单行不省略，96dp 卡扣 8dp padding 后内容宽 88dp，最长 `Natural blend` 在 12sp 约 73–76dp 富余）；右缘 28dp 渐隐提示可滑；点选某张卡时若未完全可见自动 `Scrollable.ensureVisible` 平滑滚入；下方保留当前选项说明句与时长滑杆。
- 方案乙（备选）：3+2 两行网格（第一行 3 张等宽、第二行 2 张等宽左对齐或拉伸铺满），不横向滚动，但会多占约 68dp 高度。
- 大字体回退：`textScaler.scale(12) >= 15.5`（**`>=1.3×` 触发，含 1.3 本数**）切换为纵向列表行：每行高 ≥48dp，左 20dp 图标 + 间距 12dp + 名称 14sp 完整显示，右侧或选中底色高亮，保证 2.0× 字体也不省略。
- 图标同步换 Lucide：节奏融合 `audio-waveform`/`activity`、自然衔接 `waves`、淡入淡出 `sliders-horizontal` 或自绘双交叉波（沿用现有波形语义）、无缝播放 `link`/`infinity`、关闭 `power`。

### 5.4 配色圆点与材质卡（W8-B）

- 配色方案甲（推荐，候选板默认）：**4×2 两行网格**（每格等宽约 `(卡内宽-12)/4 ≈ 80dp`），圆点直径 **32dp**（符合 DESIGN.md “约 34dp” 规范，当前代码 40dp 偏大），下方名称 `12sp` 单行完整显示（80dp 内宽对 `Huangying` ≈56dp 有充足余量）；选中态双圈（`surface` 2dp 内隔离圈 + `accent` 外圈）+ 名称 `accentFg` 加粗。自定义展开 24 色段条不变，只把上方当前色名文本改用本地化色名并允许单行完整显示（居中或左对齐）。
- 配色方案乙（备选）：保留单行 8 圆点（圆点缩至 30–32dp）不显示文字，下方居中显示当前选中配色完整名称；优点是省一行高度，缺点是未选中颜色名称不能一眼看到。
- 大字体回退：`>=1.3×` 改为 2 列「左圆点 + 右名称」行式网格，每格宽 ~165dp，名称 13–15sp 完整显示。
- 材质三卡：名称字号 `14sp`（原 16sp），右侧勾选图标 16dp 且用 `Flexible`/固定预留 20dp 防挤压；副说明 `12sp` 英文精简为 `Flat & clean` / `Soft raised depth` / `Frosted translucent`（中文保持原义），`>=1.3×` 沿用现有纵向三行大卡布局不截断。

## 6. 主题背景配色联动与弹窗不透明 token（W7 / W16）

### 6.1 配色联动背景

- `AccentPalette` 增加或派生安全 `soft`（自定义 24 色与壁纸色通过 `normalizeAccentFill` 后 alphaBlend 到 `#F4F6F7` 生成浅色 soft、混入 `#12181C` 生成深色 soft，沿用现有 `palette == null` 分支的 alphaBlend 逻辑）。
- `AppTheme.build` 中：
  - `standard`：浅色 `background = Color.lerp(const Color(0xFFF4F6F7), softLight, 0.52)!`，深色 `Color.lerp(const Color(0xFF12181C), palette.darkSoft, 0.50)!`；`surface` 保持 `#FFFFFF`（浅）/ 在 `#1C252B` 上微调或与 `background` 做 `alphaBlend` 后的抬升色，保证卡片与背景有层次但文字对比不下降。
  - `neumorphic`：`background` 与 `surface` 同取 tint 底色（浅 blend 0.42、深 blend 0.45），保证拟态双阴影依然成立且换色立即可见。
  - `glass`：保留壁纸/玻璃渐变特性，同样混入 palette soft/darkSoft，保持三材质都能随配色变化。
- 新增主题断言：`text` 对 `background` 对比 ≥4.5，`muted` 对 `background` 对比 ≥4.5，`accentFg` 对 `background` 与 `surface` 对比 ≥4.5（若 tint 后不达 4.5，降低 tint ratio 至达标）。
- 新增 `AppColors.opaqueSurface`：实现上保证 `alpha == 1.0`（浅色取 `colors.surface` 与 `base` 底色 `alphaBlend` 后的实色，暗色固定取 `#24323B` 或 `#1C252B` 抬升实色，不受玻璃材质 `surface` 0.88 alpha 污染）；`AppBottomSheet`、`UiSheet`、`showAppBottomSheet` 内容 Material、`AppDialog`/`UiDialog` 框体（顺手一并保证不透明）统一使用 `opaqueSurface`。测试覆盖 `glass` + 暗色/浅色下 `Material` 最终渲染像素与背景完全不同（或 alpha 断言为 1）。

## 7. 通知条统一架构（W3）

1. 唯一事实源：`undoControllerProvider` / 统一 `AppFeedbackController` 承载顶部重要提示与底部消息胶囊，`AppMessageOverlay`（`app.dart` builder 内已挂在 Navigator 之上）负责渲染。注意当前 `AppMessageOverlay` 在 `MaterialApp.builder` 里与 `child`（Navigator）同层 `Stack`（未包 `Positioned` 时位置正确，代码里已用 `Positioned`），保留该挂载层级保证在 Dialog/BottomSheet 遮罩之上可见。
2. 顶部重要提示卡新契约：
   - 位置：`top: media.padding.top + 64`（即 `viewPadding.top + 64dp`；若 `viewPadding.top` 与 `padding.top` 在键盘下不同，固定用 `viewPaddingOf(context).top + 64` 避免键盘打开时顶部偏移抖动）。
   - 外观：20dp 圆角（库组件 `UiTokens.radiusAlert` 对齐）、左 4dp `danger` 竖条 + Lucide `circle-alert` 20dp 图标 + 标题/原因文本（最多 2 行，超出省略但读屏读全文）+ 可选动作按钮 + 右上角关闭 ×（Lucide `x` 20dp，48×48 热区，语义 `l10n.close`）；底部 2.5dp 倒计时进度线（宽度随剩余时间缩小）。
   - 自动关闭：默认 **5.0s**，带「查看/重试」动作 **6.0s**；指针悬停或手指按住时暂停倒计时（用剩余时长重算 timer，而不是松手重新计满），松手/离开继续；新提示替换旧提示并重置计时；对应错误消除或重试成功立即收起。
   - 关闭手势：横向拖拽 `onHorizontalDragUpdate` 跟手位移 + 透明度（`1 - |dx|/180`），松手满足 `|dx| >= 64dp` 或 `|velocityX| >= 500px/s` 即按方向滑出移除，否则 180ms 回弹。点 × 立即收起（或 120ms 淡出）。不吞系统返回键（Overlay 非路由，本就不吞返回）。
3. 迁移存量内嵌可关闭通知：
   - 将各页面用 `onDismiss` 做临时提示的 `InlineFeedbackBanner`（如 `library_page.dart:360/372`、`appearance_page.dart:115`、`playback_settings_page.dart:99`、`settings_page.dart:101`、`sources_page.dart:120`、`playlist_detail_page.dart:110`、`filtered_tracks_page.dart:108`、`restore_page.dart:165`、`backup_page.dart:77`）中属于一次性操作反馈的改推入 Overlay（底部消息或顶部重要通知）；真正属于「来源被撤权」这类持续状态的可保留内嵌状态行，但去掉易误导的 × 或支持横滑收起会话级忽略（列入测试清单逐项核对，不用一刀切删掉错误可见性）。
   - `InlineFeedbackBanner` 组件自身增加可选 `autoDismissAfter`（传非空时启用 5s 定时器与横滑手势）以防遗漏的带 `onDismiss` 调用点继续不满足规范。
   - 库组件 `UiToastHost`（`ui/feedback.dart`）同步为 `important` 也支持 5s 自动关 + 横滑，`UiTokens.importantToastTopOffset` 从 `8` 改为 `64`（并更新 `UI-LIBRARY.md` 与对应 widget 测试）。

## 8. 图标统一：Lucide 矢量并入 `MinusicIcons`（W10）

### 8.1 技术路线选择（推荐自研 `MinusicIcons` 吸收 Lucide 路径）

- 对比方案：
  - 方案甲（推荐）：把 Lucide 官方 SVG 中的 `<path>`/`<circle>`/`<rect>`/`<line>`/`<polyline>` 统一转换为一个 `d` 字符串，存入 `MinusicIconData`（`ui/icons.dart` 已支持 `strokeWidth`、round cap/join），扩充图标定义。零新增运行时依赖、零字体加载与 tree-shaking 风险、粗细与项目现有 49 个图标完全一致；写一次性脚本 `scripts/build_minusic_lucide_icons.py` 读取锁定的 Lucide 图标子集 JSON（`design/lucide/lucide-icons-24.json` 或脚本内置数据快照，注明 Lucide 版本号）生成/更新 `app/lib/ui/icons.dart` 中 Lucide 区块，附 ISC license 注释与 `docs/release/LICENSES.md` 条目。
  - 方案乙：引 `lucide_icons` 字体包。会引入第二套图标渲染体系（IconFont 与 `CustomPainter` 并存），不同字号下视觉字重仍有差异，且需重新验证 Flutter 3.50.4 字体 tree-shake 与 release 构建，不推荐。
- 渲染统一：`MinusicIcon` 统一使用 `strokeWidth = 1.5`（或统一 Lucide 标准 2.0？项目既定 token 是 `1.5`，DESIGN.md 为 1.5dp 线稿，**保持 1.5 不变**，太细问题不靠改全局 stroke 而靠收敛尺寸，避免改动面过大）。所有替换后的图标一律用 `MinusicIcon(MinusicIcons.xxx, size: ...)`，禁止再用 `Icon(Icons.*)`；`AppSheetActionRow`、`SettingsEntry`、`SettingsIcon`、`BrowseIconButton`、`BrowseMessage` 的 `IconData` 参数类型改为 `MinusicIconData`，一次性收掉调用侧类型惯性。

### 8.2 统一尺寸规范（写进 `UiTokens` 与 UI-LIBRARY）

| 用途 | 尺寸 token | 值 | 说明 |
|---|---|---|---|
| 微角标 / 相机角标 / 选择圈小勾 | `iconSizeXs` | 16dp | 替换现有 11–15dp 零碎硬编码（封面相机角标容器本身仍 20dp 视觉圆） |
| 列表尾随行内状态、行内小图标、队列移除、Chip 勾选 | `iconSizeSm` | 18dp | 替换 18/20 混用 |
| 默认操作图标：搜索、更多、菜单、Sheet 行图标、播放页更多、Toast 图标/关闭 X、设置行图标 | `iconSizeMd` | 20dp | 统一最大头：现在大量 22–24dp 图标降到 20dp，立刻“变小、变精致” |
| 播放页四个平行切歌/模式键、播放页内嵌收藏图标 | `iconSizeTransport`（或 `iconSizeLg`） | 22dp | 播放键内播放/暂停字形仍 24dp（白图标在 56dp 实色钮内需要视觉重量） |
| 底栏两侧 Tab 图标、播放页顶部向下返回箭头 | `iconSizeNav` | 24dp | 保持 DESIGN.md 既有底栏与返回主控尺寸 |

设置行 `SettingsIcon` 的淡色圆徽章保留 `36dp` 容器（符合 DESIGN 外观行徽章风格），但内部图标统一 **20dp** Lucide 细线（替换现有 `Icons.*` 20dp 粗体）。

### 8.3 替换范围与映射表（节选关键映射，其余按语义一对一映射）

| 现 Material 图标 | 替换 `MinusicIcons`（Lucide 原型） |
|---|---|
| `Icons.search` / `search_outlined` | `search`（Lucide `search`） |
| `Icons.chevron_left*` / `arrow_back*`（非播放页返回） | `back`（Lucide `chevron-left`） |
| 播放页返回 `chevron_left_rounded` | `chevronDown`（Lucide `chevron-down`） |
| `Icons.more_horiz*` | `more`（Lucide `ellipsis` / `more-horizontal`） |
| `Icons.close` / `close_rounded`（非右上角面板叉号处，如 Toast X、队列移除） | `close`（Lucide `x`） |
| `Icons.skip_previous_rounded` / `skip_next_rounded` | `skipBack` / `skipForward`（用标准 Lucide 几何替换自绘近似） |
| `Icons.play_arrow_rounded` / `pause_rounded` / `play_circle_outline` | `playFilled`/`play` / `pause` / `circlePlay`（Lucide `circle-play`） |
| `Icons.queue_music_rounded` / `playlist_add*` / `playlist_add_check` | `listMusic` / `listPlus` / `listCheck`（Lucide 对应路径） |
| `Icons.favorite` / `favorite_border` / `favorite_rounded` | `heartFilled` / `heart` |
| `Icons.sort`（首页删除排序后不出现）/ `check` / `add` | `check` / `plus` 等 |
| `Icons.info_outline*` / `error_outline` | `info` / `circleAlert`（Lucide `circle-alert`） |
| `Icons.folder*` / `album*` / `lyrics*` / `schedule*` | `folder` / `disc` / `lyrics` / `clock`（已在 `MinusicIcons` 或扩充） |
| `Icons.settings*` / `language*` / `tune*` / `graphic_eq*` | `settings` / `globe` / `sliders` / `audioLines` |
| `Icons.upload*` / `download*` / `edit*` / `delete*` / `refresh*` | `upload` / `download` / `edit` / `trash` / `refreshCw` |

完成后加 CI/本地静态门禁：`analysis_options.yaml` 自定义 lint 或 `scripts/` 简单扫描（写进 CI 一步或单测断言源码文本），确保 `app/lib` 非 `ui/icons.dart` 文件中 `Icons.` 出现数为 **0**，防止回潮；`pubspec.yaml` 未使用的 `cupertino_icons` 依赖可移除（移除前跑 `flutter pub get` + analyze/test）。

## 9. 多语言以英文为主模板（不默认英文）实施步骤（W12）

1. 备份对比当前 `app/lib/l10n/app_zh.arb`（351 keys）与 `app_en.arb`（351 keys，key 集合差为空，已脚本核实）。
2. 改造 `app/l10n.yaml`：
   ```yaml
   arb-dir: lib/l10n
   template-arb-file: app_en.arb
   output-localization-file: app_localizations.dart
   ```
   检查两文件首字段 `"@@locale": "en"` 与 `"@@locale": "zh"` 正确；把原 `app_zh.arb` 里所有 `@key` 元数据（placeholder `type` 等）迁移合并进 `app_en.arb`，`@key.description` 统一写英文说明；`app_zh.arb` 只保留 `@locale`（可选）与翻译值（gen-l10n 允许非模板文件不带 `@` 元数据）。
3. 新增/收紧文案（英文为主源写好英文原文，再给出准确中文译文）：
   - `allMusic` / 或复用并校准 `allSongs`：EN `All Music`，ZH `所有音乐`（首页标题改用此 key；若 `allSongs` 被其他位置引用需先 grep 使用点，单独新增 `allMusicTitle` 更稳）。
   - `loadingLibrary`：EN `Loading library…`，ZH `正在加载曲库…`（替换 `library_page.dart:388` 硬编码）。
   - `showPassword` / `hidePassword`：EN `Show password` / `Hide password`，ZH `显示密码` / `隐藏密码`（替换 `ui/controls.dart:453`）。
   - 数据库降级页整段文案（`database_downgrade_app.dart`）入 ARB，并在 `DatabaseDowngradeApp` 内正确提供 `localizationsDelegates`/`supportedLocales`（该 App 是独立降级提示 MaterialApp，若原树无 delegate 需补，否则 `AppLocalizations.of` 为 null）。
   - 日期分组标题：用 `intl` 的 `DateFormat.MMMEd(locale)` / `DateFormat.yMMMd(locale)` 或 ARB 参数化格式替换 `X月Y日`/`X年X月Y日` 字符串拼接。
   - 24 个自定义传统色英文名映射（如 `Carmine` 胭脂、`Coral` 妃色… 或为保文化感用拼音+英文注释，本方案推荐简短可辨识的英文传统色名并在 README 列出对照表；中文保留原名）。文案长度控制 ≤9 字母，保证选中色名单行显示。
4. **默认语言不变**：
   - `AppSettings.language` 默认仍为 `LanguageChoice.system`。
   - `resolveAppLocale` 保持 `zh` → `zh`、`en` → `en`、其他系统 locale 回退 `zh`（仅模板源改成英文，不改变 fallback 行为）。`resolveAppLocale` 注释中 “unsupported fallback to zh” 保留并写明是产品默认设置非英文。
5. 运行官方生成命令（使用项目固定 SDK `E:\deepseek-harness\work-workspace\.tools\flutter-3.50.4\bin\flutter.bat`）：
   - `flutter pub get`（触发 l10n 生成）或 `flutter gen-l10n`
   - 校验生成的 `app_localizations_en.dart`、`app_localizations_zh.dart` 覆盖全部 key；检查 `git status` 生成文件变更可解释。
6. 加一条测试：遍历 `AppLocalizations.supportedLocales` 加载 `en` 与 `zh` 文案，断言非空且关键占位符替换一致；加 `en` locale 下设置页/外观页/播放体验页 360dp + 2.0× 字体 widget overflow 测试（`tester.takeException()` 为 null，关键文本 `overflow != ellipsis` 或 `RenderParagraph.didExceedMaxLines == false`）。
7. 英文文案质量红线：英文是源模板后，所有新增 UI 必须提供自然英文原文而非拼音直译腔（除中国色专有名词拼音外）；中文作为对照译文维护语义一致。

## 10. 页面与组件修改文件清单（实施阶段按此核对）

### 新增/调整组件与主题
- `app/lib/ui/icons.dart`：扩充 Lucide 图标集（`circleAlert`、`circlePlay`、`listMusic`、`repeat1` 标准几何、`chevronDown`、`ellipsis`、`infinity`/`waves`、`audioLines` 等）。
- `app/lib/ui/controls.dart`：新增/落地 `UiSlidingSegmented`（40dp 滑动胶囊）；`UiTextField` 密码显隐改 `MinusicIcons` + ARB。
- `app/lib/ui/surfaces.dart`、`app/lib/ui/feedback.dart`、`app/lib/ui/tokens.dart`：Sheet 底色换 `opaqueSurface`；`importantToastTopOffset` 8→64；Toast important 5s 自动关与横滑；`iconSizeXs` 等尺寸常量。
- `app/lib/ui/buttons.dart`：确认 `UiIconButton` 默认透明无背景（现文档已写 `filled:false`），支持 20/22dp 尺寸参数。
- `app/lib/core/theme/app_theme.dart`：背景按 palette 联动 tint、`opaqueSurface`、对比度守卫；`AppColors` 的 `copyWith/lerp` 补新字段。
- `app/lib/l10n/app_en.arb`（升为模板）、`app_zh.arb`、`app/l10n.yaml` 与重新生成的 `app_localizations*.dart`。

### 壳层、底栏、页面与 Sheet
- `app/lib/core/router/app_shell.dart`：`resizeToAvoidBottomInset:false`；`/sources` 隐藏底栏；小唱片四态点击（起播全部音乐 / 续播 / 重试 / 仅进页）；加载态反馈；播放页底栏由页内接管（若选方案 A/B 页内绘制）或精确同线绘制；catch 不静默。
- `app/lib/shared/widgets/floating_nav_bar.dart`：待机小唱片非黑主题唱纹样式；去 5dp 挖槽圈改为叠放描边+投影；图标尺寸与 token 化（去掉或收敛 `_NavGlyph` 私有 painter 与 `MinusicIcons` 重复的问题，统一用 `MinusicIcon`）；`canTapCenter` 规则与 §3.2 对齐。
- `app/lib/features/library/ui/library_page.dart`：`CustomScrollView` + 吸顶 `SearchWrapHeaderDelegate`、全宽搜索入口、删排序行与 48dp 空块、去掉 `person_outline` 右上冗余入口（歌手仍可从搜索 scope 或路由进；若主人想保留歌手快捷入口可在 D5 备注）、行尾时长+more、通知走 Overlay、多选悬浮胶囊 + 隐藏底栏、底部 112dp 净空。
- `app/lib/features/library/ui/{artists_page,albums_page,search_page,sources_page,track_info_page,track_edit_page,filtered_tracks_page,immersive_detail_scaffold,artist_detail_page,album_detail_page}.dart`：底部净空 helper 统一、来源页无 disc 适配、`Icons.*` 全换、`InlineFeedbackBanner` 临时通知迁 Overlay。
- `app/lib/features/collections/ui/{mine_page,favorites_page,playlist_detail_page,recent_page,playlist_widgets}.dart`：底部净空、`Icons.*` 替换、Sheet 右上角叉号去除（299、368、598 处核实后删）、日期本地化。
- `app/lib/features/player/ui/player_page.dart`：布局重排（下箭头、meta+点赞下移贴进度条、单行平行五键无背景）、下拉互动关闭、唱臂改切下一曲、`_PlayerIconButton` 去 `Material` 圆底改透明热区、`_SheetTitleRow` 去右上叉号、队列/更多/歌单面板图标换 Lucide。
- `app/lib/features/player/ui/vinyl_disc.dart`：唱臂几何按 §4.1 第 2 条给出的**盘心相对坐标换算**（`+157k,+58k` / `+107k,-70k`）与 `ARM_REST=24` 收口（同步检查 `_TonearmPainter` 无独立硬编码坐标）；`onArmPreview` 不再回调进度 seek ratio 给 `_dragPosition`（可改为回调“是否处于落盘区”布尔或角度供视觉高亮，接口变更同步改测试）。
- `app/lib/features/player/ui/player_providers.dart` / `app/lib/shared/playback/queue_launcher.dart`：补“无当前曲从全部音乐按当前模式起播”的便捷方法（内部复用 `engine.play` + `TrackListParams(sort: TrackSort.title).toQuery`），并写单元测试验证 mode=shuffle 与顺序行为。
- `app/lib/shared/widgets/{app_bottom_sheet,sort_sheet,track_actions_sheet,playlist_picker_sheet,app_message_overlay,inline_feedback,track_tile,app_list_row,browse_cards,search_bar_shell,app_dialog}.dart`：Sheet 不透明 token、去标题栏 X、全量 Lucide 替换与尺寸收敛、`TrackTile` 去 Material `IconButton` 圆底样式或限定透明。
- `app/lib/features/settings/ui/{settings_widgets,settings_page,appearance_page,playback_settings_page,settings_labels,about_page}.dart`：40dp 滑动分段、4×2 配色网格/横向过渡卡与 `>=1.3` 回退、背景配色联动、英文文案收紧、全量 Lucide 替换、`SettingsIcon` 20dp。
- `app/lib/features/backup/ui/{backup_page,restore_page}.dart`、`app/lib/core/startup/database_downgrade_app.dart`：`Icons.*` 与硬编码中文清理。
- `app/pubspec.yaml`：如确认无 `CupertinoIcons` 引用则移除 `cupertino_icons` 依赖（跑 `flutter pub get`）。
- `docs/release/LICENSES.md`：补 Lucide ISC 许可证文本与来源版本。

### 同步更新的设计/契约/校验文档与脚本（确认后一次性同步，不提前改）
- `docs/design/prototype.html`：首页去路由字标并同步已确认细节；小唱片待机非黑/点击状态表与叠放视觉；播放页单播放键+4 键平行无背景布局、下箭头与下拉关闭演示、歌名组贴进度条、点赞无背景；唱臂拖拽切下一曲；通知条 `top:64px`（状态栏下 64）+ 自动消失+横滑；分段控件矮高+滑动动画；过渡与配色防溢出布局；Sheet 无右上 X、底色不透明；所有内联 SVG 图标路径同步为统一 Lucide 路径与尺寸。
- `docs/design/DESIGN.md`、`PAGES.md`、`MOTION.md`、`IMPLEMENTATION-HANDOFF.md`、`A11Y.md`（触控热区与手势替代说明）、`tokens.json` / `tokens.css`（同步新增 token 如 `sheetSurface`/通知 top 64/分段 40）。
- `docs/eng/UI-LIBRARY.md`：更新 `UiSlidingSegmented`、尺寸表、Sheet 不透明与 Toast 自动关闭规则、全量禁 `Icons.*` 规则。
- `scripts/validate_design.py`：重点改第 **78** 行（五键行断言）、第 **80** 行（小唱片纯进页断言）、第 **134** 行（`"不自动消失"` 断言），以及第 120 行附近若涉及 `top:-17px` 保留不变；新增反向断言（例如禁止 `showModalBottomSheet` 裸用已存在、禁止 `Icons.` 在 `lib` 中出现、PAGES 含新小唱片状态表关键句）。
- `scripts/prototype_behavior_check.js`：同步 75 项断言中小唱片点击、唱臂 seek、Sheet 叉号、通知条不自动消失等旧断言为新行为断言。
- `docs/product/CHANGES.md`：记录本次需求变更（撤销纯进页 B、撤销双播放键五键行、顶部通知自动关闭、来源页隐藏小唱片、多语言英文模板化但默认语言不变、全量 Lucide 图标）。
- `docs/qa/BUGS.md`、`docs/STATUS.md`、`docs/HANDOFF.md`、`docs/INDEX.md`、`CHANGELOG.md`：按 AGENTS.md 更新。

## 11. 测试与验收计划（TDD + 真机门禁）

### 11.1 自动化（先写失败测试，再实现）

1. **底栏与壳层 `app_shell_test.dart` / `floating_nav_bar_test.dart`**
   - `viewInsets.bottom = 700` 时 `FloatingNavBar` 全局 Y 坐标不移动（仍在屏幕底部，不被顶到键盘上方）。
   - `/sources` 路由下找不到可见小唱片（`navCenterKey` 不存在或所在 AnimatedOpacity 为 0 且 IgnorePointer/ExcludeSemantics 生效）。
   - 待机态小唱片渲染非 `colors.vinyl` 黑色（`AnimatedContainer` color 为 `accentSoft` 或带主题渐变/装饰），无封面有曲目时也不是纯黑块。
   - 小唱片点击四态：无曲时调用 mock `engine.play` 且 query 来自全部音乐、origin=library，并 push `/player`；暂停有曲调用 resume/toggle 且进页；playing 有曲仅进页不改变播放；error 状态调用 `retryCurrent`。
   - 播放页 `isUnavailable` 时底部/统一 56dp 播放键仍可点并触发 `retry`，不再禁用。
2. **首页 `library_page_test`**
   - 无排序按钮（`librarySortKey` 不存在）；无右上 `Icons.person_outline`；存在 52dp 高搜索框入口；标题文案「所有音乐」；滚动后搜索框吸顶 Y 不变且底缘有 1dp line；模拟部分失败通知不占文档流首行坐标（触发通知前后首行 Y 差 = 0）。
   - 多选进入后 Tabbar 与小唱片隐藏、显示四等分底部胶囊；退出恢复；360/390/411/480dp + 2.0× 字体 `tester.takeException()` 为 null。
3. **底部防遮挡**
   - 遍历 artists、albums、search、playlist detail、recent、mine 滚到列表末尾，断言最后一个 item 底缘 ≤ 屏幕底 - 底部净空阈值（有 disc 时 ≥96–100dp，无 disc 页 32dp）。
4. **播放页**
   - 页内 56dp 播放/暂停钮只有一颗（`playerPlayKey` 全局一个实例），4 个功能键中心 Y 与其相等（容差 0.5dp），4 键与点赞 `DecoratedBox`/`Material` 背景色为透明。
   - 歌名组底缘与进度条顶缘间距在 12–20dp 契约范围内（不再被 `Spacer` 撑出 >80dp 间距）。
   - 下箭头图标存在（key 标识），点击触发 pop；模拟竖直下拉 140dp 松手 pop，下拉 50dp 松手回弹不 pop；模拟横向拖唱臂不误触 pop。
   - 唱臂拖拽落盘释放触发 `engine.next` 且不调用 `engine.seek`（核心回归断言：切歌位置来自下一曲而非原曲 ratio）。
5. **通知条**
   - 顶部 warning 通知出现后 fakeAsync 推进 4.9s 仍在、推进至 5.1s 消失；带动作 6s；按住 `TestGesture` down 推进 10s 不消失，up 后继续倒计时。
   - 向左横滑 80dp 关闭、向右横滑 80dp 也关闭；横滑 30dp 松手回弹；点 × 立即关闭；位置 `top == viewPadding.top + 64`；两条类型并存互不覆盖。
6. **主题与配色**
   - 同一 material 下切换 `AccentChoice.zhuxian` → `zizhu` → `canglang`，`AppColors.background` 值必须不同（修复前相等，红绿测试），且 `text`/`muted`/`accentFg` 与 `background` 对比度均 ≥4.5。
   - `themeMode` light↔dark 切换背景明暗立即变化。
7. **BottomSheet 与图标**
   - 在 `glass` material 下打开 `AppBottomSheet` 与 `UiSheet`，断言内容 `Material.color.a == 1.0`；7 处面板标题栏代码点均无 `tooltip: l10n.close` 的标题行右上按钮（队列行移除按钮仍有 key 可区分）。
   - 静态源码守卫测试/脚本：`app/lib` 下除 `ui/icons.dart`（或完全无）外不含 `Icons.` 字样；`pubspec` 无未用 `cupertino_icons`。
8. **多语言**
   - `l10n.yaml` `template-arb-file` 为 `app_en.arb`；`app_en.arb` 与 `app_zh.arb` 非 `@` key 集合完全相等。
   - `resolveAppLocale` 行为测试：默认设置 `system` 不变；`Locale('fr')` 仍回退 `zh`，`Locale('zh','TW')` 仍解析 `zh`。
9. **分段滑动动画**
   - 控件高度 = 40dp；改变 `selected` 后在 `pump(90ms)` 时滑块 `dx` 严格处于起点和终点之间（证明是真实滑动而非瞬换色），`pump(200ms)` 后到达终点；`disableAnimations` 时瞬时完成。

### 11.2 项目门禁命令（本机 Medium IL 主代理 shell 执行）

按 HANDOFF 已知环境约束，用绝对路径并设 JDK 21：
- `E:\deepseek-harness\work-workspace\.tools\flutter-3.50.4\bin\dart.bat format --output=none --set-exit-if-changed lib test`（在 `app/` 下）
- `flutter.bat analyze --no-pub` → 必须 `No issues found!`（exit 0）
- `flutter.bat test --no-pub` → 全量通过（当前基线 651 项 + 本批新增用例；不得删除或弱化既有测试，口径变化的旧测试改写为断言新契约并在 PR 描述说明）
- `python scripts/validate_design.py` → PASSED（已同步新契约断言）
- `node scripts/prototype_behavior_check.js`（或对应运行方式）→ 全部 true
- Android 原生单测 `gradlew testDebugUnitTest`（设 `JAVA_HOME=E:\deepseek-harness\work-workspace\.tools\jdk-21`、`GRADLE_USER_HOME` 按 SDK-UPGRADE 文档）与 `flutter build apk --release`（发布前/真机验收用 release 包，安装前注意 `GeneratedPluginRegistrant` 规则：用带 pub 的 `flutter build apk --release` 重新生成）。

### 11.3 小米 12 Pro 真机验收矩阵（`ae7b51b1` / 2201122C / Android 15 / 1080×2400 @420dpi）

必须真机实测并留存截图/录屏证据到 `docs/qa/evidence/2026-12-30-p0-ux-batch/` 与报告 `docs/qa/reports/2026-12-30-p0-ux-batch.md`（证据含时间、设备/系统/App 版本、来源、结果与任务编号；临时调试截图不留项目目录）：

1. **Tabbar 与键盘**：首页点吸顶搜索框弹键盘 → 录屏证明 Tabbar 留在屏幕底部不随键盘弹起（被键盘覆盖）；输入中文/英文候选栏弹出正常；收起键盘后 Tabbar 无残留位移、点按正常。歌单内添加歌曲输入框、播放体验页歌词地址/令牌输入框 → 光标所在输入框不被键盘挡住。
2. **小唱片点击与待机**：清除应用数据首次启动（或用空队列场景）→ 小唱片为主题浅底唱纹而非黑色；点击小唱片 → 所有音乐直接开始播放并进入播放页；暂停态点小唱片续播并打开；播放中点小唱片只打开不暂停；制造不可播错误后点播放键能触发重试并有明确状态反馈，不出现“点了毫无反应”。
3. **小唱片叠放**：近景截图放大核对 5dp 背景色挖槽圈已消失，唱片直接压在白胶囊上且边缘干净；侧 Tab 切换挤压动画正常。
4. **首页还原与遮挡**：首页无排序行、有全宽吸顶搜索框，下滑吸顶不遮首行；歌手页/专辑页滚到最后一行，最后卡片不被底部小唱片遮住；音乐来源页确认不显示小唱片；长按多选进入深色四键胶囊且 Tabbar 消失，系统返回先退多选。
5. **主题配色**：设置→外观切换 7 个配色与自定义色段，确认页面整体背景色随之变化（标准/拟态/玻璃三材质各测一次），切换浅/深/跟随系统背景即时变化；重启 App 配色保持。
6. **英文与大字体**：语言切 English → 主题模式/语言分段完整显示且点击滑块滑动流畅；过渡五卡英文（Beat blend / Natural blend / Crossfade / Gapless / Off）无省略变形；配色 8 项名称完整显示（4×2 方案下）。系统字体调大测试 ≥1.3× 与 2.0× 下无 RenderFlex overflow。
7. **播放页交互与唱臂**：顶部为向下箭头；点下箭头、向下拖拽页面松手滑出关闭、小幅下拉回弹三种路径都实测；确认全屏只有一颗播放/暂停键，4 个切歌键平行无背景，点赞无背景且歌名组紧贴进度条上方；拖动唱臂落盘松手直接切下一曲（非快进当前曲），拖错/取消不串曲；检查唱臂新几何（舞台 pivot 352,214 换算后的盘心偏移与停靠角 24°）与原盘视觉对齐。
8. **通知条与 Sheet**：触发一次 warning（如模拟读取失败或既有可触发路径）→ 通知条落在标题下方、不遮返回键，5s 自动消失；再触发后分别左滑、右滑关闭；Modal Sheet（歌曲菜单、加入歌单、排序若仍保留入口、队列）确认右上角无叉号，切到玻璃材质时面板底色完全不透底，下拉/点遮罩/系统返回都能关闭。

装机注意（主人既定规则与小米限制）：执行 `adb install -r` 后若出现小米系统「继续安装/同意」确认框，先尝试自己通过 `uiautomator`/坐标点击同意；做不到就**停下来告诉主人，等主人回复后再装**。覆盖安装需保持签名一致以保留现有曲库与设置数据。

## 12. Git、分支与交付边界

- 当前本地 `main` HEAD `3b5a5d0`（`## main...origin/main`，开工时工作树干净）。
- 实施阶段从最新 `origin/main` 切分支 **`fix/p0-ux-batch-2026-12-30`**（不直接在本地 `main` 上写代码，不碰并行 worktree `local-music-player-tabbar`、`local-music-player-artists-albums`）。
- 按项目 Git 授权：Agent 自判 commit，提交后 push 特性分支；核对 `gh run list --branch fix/p0-ux-batch-2026-12-30` 的 exact-head CI `success` 且 `head_sha` 一致。**合并 `main`、打 tag、Release 需主人当次批准**，本方案不默认包含合并 `main`。
- 本方案评审阶段新增的候选稿与本文档**暂不 commit/push**（保持本地未提交评审态，避免把未确认方案推上远端主干）；主人确认方案后，在特性分支第一步提交文档与契约同步，再按 TDD 分批提交代码与测试。

## 13. 待主人拍板决策清单（D1–D12，附推荐默认值）

如主人回复「**全部按推荐方案执行**」，即按下列加粗推荐项进入实施；也可只改其中几项（如「D2 选 B，其余推荐」）。

| 决策 | 问题 | 选项与推荐 |
|---|---|---|
| **D1** | `tabbar不能随键盘一同弹起` 的目标行为 | **推荐 A：Tabbar 固定在屏幕原底部不随键盘上弹（键盘弹起时自然遮住 Tabbar）**；备选 B：键盘弹起时淡入隐藏 Tabbar（高度留白不顶内容），收键盘恢复。两者都不再出现 Tabbar 悬在键盘上方的现象 |
| **D2** | 播放页控制行位置（候选草稿 A/B） | **推荐 A：56dp 播放/暂停留在底部原小唱片锚点线，4 个无背景切歌键与它同一水平线左右分布；由 `PlayerPage` 统一画这一行，壳层不再叠画底部按钮**（与原飞入落点契约最吻合）；备选 B：整组（歌名+进度+五键）再往上移 32dp，离底部全面屏手势条更远，但播放键偏离原小唱片锚点 |
| **D3** | 非播放页暂停态点小唱片的行为 | **推荐：暂停/错误有当前曲时先恢复（或重试）当前曲并打开播放页；正在播放时只打开不暂停；无当前曲时从所有音乐起播并打开**。若主人只想“无当前曲才自动播、暂停仍纯进页”可选备选，但“点了没反应”感知会保留 |
| **D4** | 小唱片加载中（loading/seeking）点按 | **推荐：允许打开播放页看加载详情，但不重复发起播放命令；播放页内播放键转 20dp 进度圈防重复点**。备选：加载中禁止进页 |
| **D5** | 首页标题文案与右上歌手快捷图标 | **推荐：标题用设计稿「所有音乐」，去掉右上多余的搜索/歌手小图标，歌手入口走全宽搜索框（搜索页内已有歌手范围 Chip）及我的页歌手卡**；若想保留歌手小图标快捷入口可注明，图标统一换 20dp Lucide `users` |
| **D6** | 歌曲过渡卡与配色防溢出方案 | **推荐：过渡用方案甲（96dp 等宽横滑卡 + 右缘渐隐 + 选中自动滚入），配色用方案甲（4×2 全名网格，圆点 32dp）**。备选：过渡方案乙（3+2 网格）或配色方案乙（单行 8 点+下方选中色名） |
| **D7** | 唱臂拖出盘面释放是否还暂停 | **推荐：盘面内拖动释放 → 切下一曲；拖回外部停靠区释放 → 保持既有暂停语义**（兼容老用户肌肉记忆）；若希望唱臂怎么拖都只切歌/绝不暂停，选备选“盘面外释放仅回弹不暂停” |
| **D8** | 通知条自动关闭时长与下移量 | **推荐：顶部通知条位置 `viewPadding.top + 64dp`（下移整一个 56dp 条高），5s 自动关（带动作 6s，按住暂停），左右横滑均可关，保留 × 作为快捷方式**；备选：3.5s 更短或 8s 更长 |
| **D9** | 背景随配色染色的程度 | **推荐：标准材质浅色混入 `palette.soft` 52%、深色混入 `darkSoft` 50%**（能明显看出换色，又保持白卡层次与文字 ≥4.5 对比）；若想更淡雅可降到 35%，想更浓可到 65%（需对比度测试兜底） |
| **D10** | Sheet 内底部「关闭」文字操作行是否一并去掉 | **推荐只删右上角叉号，保留底部 `关闭` 操作行（如有）与遮罩/手势关闭**，符合“去掉右上角叉号”的字面范围；也可选择连底部关闭行一起去掉 |
| **D11** | 英文下 24 个自定义传统色名称 | **推荐：中文显示原名（胭脂、妃色…），英文显示简短英文名（如 Carmine、Apricot… ≤9 字母）**；备选英文用拼音（Yanzhi、Feise…） |
| **D12** | 英文为主翻译源后，系统语言非中英时的默认回退 | **推荐：模板源改英文，但 App 默认设置仍是“跟随系统”，非中英系统 locale 仍回退简体中文 `zh`**（严格满足“不是默认设置为英文”）；若主人希望跟随系统解析失败时回退英文则选备选 |

## 14. 风险与例外（实施前已预见）

1. **唱臂几何迁移回归风险**：Flutter 唱臂 painter 可能使用内部固定坐标而非 `_pivot/_needleBase` getter 全部联动；改原型新参数（舞台 pivot 352,214 须先减盘心 195,156 换算）时必须同步检查 `_TonearmPainter` 绘制坐标与 `_armHitPad` 命中带，跑唱臂角度函数单测与 360/390/411dp 金图/几何测试，不能只改两个 getter 导致画出来的臂和命中的臂错位。
2. **下拉关闭与唱臂/滑杆抢手势**：`VinylDisc` 唱臂用的是 `onPan`（全方向），若外层直接放 `onVerticalDrag` 会在斜向拖臂时进入竞技场争夺；按 §4.2 把唱臂热区排除在下拉起点之外 + 方向阈值分类，并用“斜向拖臂”widget 测试兜底。
3. **改 `template-arb-file` 生成代码差异**：`gen-l10n` 换模板后会按英文源重写默认 `AppLocalizations` 抽象成员的文档注释与 fallback 类逻辑；必须实际运行官方 `gen-l10n` 并跑全量测试，不手改生成文件。`database_downgrade_app` 独立 MaterialApp 需补 l10n delegates，否则降级页启动即红屏（须写 widget 测试）。
4. **来源页隐藏小唱片后的空库/失败跳转路径**：`sources_page.dart` 部分失败横幅原先也有小唱片遮挡问题，隐藏 disc 后底部按钮区要检查是否有足够底边距（改为 32dp + viewPadding）。
5. **移除 `Icons.*` 波及 34 个文件**：类型从 `IconData` 改为 `MinusicIconData` 会牵连若干公开小组件构造参数签名（如 `BrowseIconButton`、`SettingsSwitchRow`、`BrowseMessage`、`AppSheetActionRow`），测试中直接传 `Icons.xxx` 的旧用例也需同步改为 `MinusicIcons.xxx`（属接口同步，不删断言、不弱化检查）。若一次性改 `AppCheckRow` 等冷门签名产生大面积测试 churn，可先让这些共享组件参数接收 sealed/对象同时兼容 `Widget` 或直接迁移测试，推荐统一 `MinusicIconData` 干净收口。
6. **首页 `libraryFilterProvider` 保留 `sort` 字段兼容性**：部分查询/队列启动器引用 `TrackListParams(sort: filter.sort)`；删除 UI 排序后强制 `sort` 恒为 `TrackSort.title`，`setSort` 方法标记废弃或删除并清理 `sort_sheet.dart` 调用（`sort_sheet.dart` 若无任何入口引用则删除文件或保留未引用死文件清理——按 AGENTS 删除文件前核对路径并归档/说明，优先随确认授权移除死代码）。备份里的历史 sort 设置不恢复 UI 排序状态。
7. **真机加密曲目 `.kgg/.kgm` 不可解码**：主人曲库实测存在加密格式导致手动切歌失败恢复旧源暂停（既有既定策略）。小唱片“无队列直接播所有音乐”若第一首恰好是不可解码加密文件，需走既有 `skipErrors`（自动跳过错误，上限 5 次）或跳过不可播曲目找第一首可播曲，避免点了以后因第一首解码失败又回到暂停让主人误以为“还是没反应”。**推荐实现：从全部音乐起播时使用可播 availability 过滤，并保留 `skipErrors` 自动跳过解码失败曲目的策略**，同时在方案验收里专门测一首加密曲在列表首位时的起播表现。


## 15. 维护者最终确认与补充口径（编码阶段确认，已实现）

维护者复核候选草稿后回复「按照以上要求修改代码，优先处理p0任务」并追加以下定版（与前文候选默认值冲突处以此为准）：

1. 首页左上角标题显示 **`Minusic`**（App 名），右上角加 **设置图标**（进 `/settings`）；**「共多少首」整行不显示**；**首页歌曲列表不显示时长秒数**。（替代 D5 推荐标题「所有音乐」及行尾时长。）
2. 切换分段条从 40dp 候选**再加高一点**，定为 **`UiTokens.segmentedHeight = 44dp`**，保留滑动动画。
3. **未知系统语言回退英文**：`resolveAppLocale` 与数据库降级提示页对非中英/未知 locale 均回退 `Locale('en')`；默认设置仍为 `LanguageChoice.system`（不强制默认英文）。
4. 关于「小米 12 Pro 切配色背景没变」：维护者反馈其小米 17 Pro Max 正常、怀疑为特定设备现象；代码侧 `AppTheme.build` 原版背景 token 本就不随配色变化（已修背景与配色联动染色），实现后在小米 12 Pro 真机上实测采样验证并记录客观像素结果，同时注明设备差异观察。
5. 其余全部按方案推荐执行（D2-A 播放键在底部锚点线、D6 过渡横滑卡+配色 4×2 网格、D7 拖出暂停、D8 5s/下移 64dp、D9 浅 52%/深 50% 配色底色联动、D10 只删右上叉号、D11 英文名简短色名、D3 暂停续播并打开）。
