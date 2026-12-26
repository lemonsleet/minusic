# 圆形首页改版与移除歌曲操作弹窗实施方案

状态：已按推荐默认实施于本地工作区（2026-12-26 维护者要求直接写代码）；未 commit、未 push，待维护者真机验证与提交确认
分支：`design/circular-home`（基于 `main` `e20584b`，本地已切，未推送）
日期：2026-12-26

## 1. 依据与冲突

- 维护者指令：基于 `main` 切设计分支；先移除收藏、加入队列那类歌曲操作弹窗；再按圆形设计图改首页。
- 仓库内最新圆形设计依据是 `docs/design` v1.10.0：`docs/design/previews/library.jpg`（首页）、`docs/design/previews/bottom-nav.jpg`（圆形唱片底栏）、`docs/design/IMPLEMENTATION-HANDOFF.md`（几何与交互契约）。`docs/design/selected/fusion.jpg` 是较早的 V4 融合稿，只作历史参考，不作为本次首页施工图。
- 冲突一：v1.10.0 设计稿仍保留歌曲菜单（`previews/song-menu.jpg`），且明确“保留下一首播放/添加到队列，在歌曲菜单内原地勾选反馈”。维护者本次指令优先，实施时同步修订设计文档中与歌曲菜单有关的条目，不静默保留两套说法。
- 冲突二：仓库 `AGENTS.md` 要求先方案确认再编码、不擅自删除已确认功能。因此本方案默认“删弹窗形态、不删功能”，功能改走页面内入口；若维护者要连功能入口一起删，需在确认时明说。
- 不在本次范围：Toast/Snackbar（应用本就不用）、删除确认、系统权限流程、备份恢复确认。这类不是收藏/队列式操作菜单。

## 2. 第一阶段：移除歌曲操作弹窗

目标文件与调用方（已盘点）：

- 核心弹层：`app/lib/shared/widgets/track_actions_sheet.dart`（收藏、下一首播放、加入队列、加入歌单、编辑分类、歌曲信息、多选入口）。
- 调用方：`library_page.dart`（首页）、`search_page.dart`、`filtered_tracks_page.dart`、`favorites_page.dart`、`playlist_detail_page.dart`。
- 歌单详情另有一层歌曲条目菜单（`playlist_detail_page.dart` 的 `_showItemMenu`），播放页另有“更多”弹层（`player_page.dart`），同属操作菜单形态，一并纳入盘点，逐个给出保留/移除结论，不遗漏。
- 行组件：`app/lib/shared/widgets/track_tile.dart` 的 `onMenu` 与 `more_horiz` 入口。

推荐做法：

1. 列表行去掉 `...` 入口，不再弹任何歌曲操作菜单；删除 `track_actions_sheet.dart` 及各调用方的 `onMenu` 接线。
2. 收藏改为行内心形开关（已有 `isFavorite` 标记，升级为可点按的 48dp 触控目标，带语义标签与原地状态反馈）。
3. 下一首播放、加入队列、加入歌单、编辑分类、歌曲信息移到歌曲信息页的页面内操作区（已有 `/tracks/:trackId` 路由），从列表长按或行内信息入口进入；加入歌单/编辑分类若仍用底部选择器，须改成页面内展开区，否则“无弹窗”不成立——此项在确认时一并定。
4. 多选入口保留现有长按进入多选的路径，不依赖菜单。
5. 播放页“更多”弹层同理：加入歌单、歌曲信息改为页面内按钮。
6. 同步更新受影响的 Widget 测试（`track_tile_test.dart` 等）与文案（如收藏空状态“在歌曲菜单里点收藏”）。

## 3. 第二阶段：按 v1.10.0 圆形设计改首页

以 `previews/library.jpg` + `IMPLEMENTATION-HANDOFF.md` 第 2、5 节为准：

1. 首页只保留吸顶全宽搜索框（内容宽、18dp 页边距、52dp 高、16dp 圆角、不透明底、滚动时吸顶）与默认顺序歌曲列表；移除筛选/排序 Chips 行与排序入口（`_sortRow`、`showSortSheet` 调用、相关 `setSort` 入口），列表固定默认顺序。
2. 当前播放行：封面 50% 遮罩 + 4 根律动波纹（暂停/减少动态静止），曲名 accent 色，不显示“当前播放”文字徽标。
3. 底部导航按圆形唱片几何落地：208×62dp 底座、56dp 唱片圆心锚定底座顶边外露半圆、R34 托槽留 6dp 缝隙、三次贝塞尔肩弧、侧 Tab 纯图标无文字无小圆点、选中态 accent 胶囊底；唱片仅播放时 24 秒一圈旋转，暂停原地冻结。
4. 搜索页与首页共用搜索框几何（进入时位置尺寸不变，左侧图标原位变返回），下方可横滑范围筛选条。
5. 同步 `scripts/validate_design.py` 第 108 行旧几何断言（`top:-8px` → `top:-28px`），使设计校验恢复退出 0；同步 `AGENTS.md`、`docs/product` 中与排序/歌曲菜单有关的旧约定。

## 4. 验证

- 每阶段：`dart format`、`flutter analyze`、相关 Widget/单元测试；全量 `flutter test` 在第二阶段后跑一次。
- 360/390/480dp、2.0× 字体、TalkBack 语义、减少动态逐项核对；无 Flutter 工具链的环境只报未测，不宣称通过。
- 真机验证（播放、后台、权限）不在本方案自动结论内，单独标注未测。
- 提交与推送：本地分支先行；推送或提 PR 前经维护者确认具体动作，不自动 push。

## 5. 已定默认（2026-12-26 维护者要求直接写代码时采用推荐项）

1. 设计图来源：用仓库 v1.10.0 预览。
2. 功能去向：删弹窗形态、不删功能，功能改页面内入口（行内收藏开关、歌曲信息页操作区、播放页页面内按钮、歌单条目行下展开）。
3. 加入歌单/编辑分类/批量分类：改页面内展开面板，不保留底部选择器；`app/lib` 内已无 `showModalBottomSheet`。

## 6. 实施记录

- 第一阶段：删除 `track_actions_sheet.dart`、`playlist_picker_sheet.dart`、`genre_picker_sheet.dart`、`batch_genre_sheet.dart`、`sort_sheet.dart`；新增页面内面板 `playlist_picker_panel.dart`、`genre_picker_panel.dart`、`batch_genre_panel.dart` 与行内动作 `track_inline_actions.dart`；`TrackTile` 去 `onMenu`，加行内收藏开关、歌曲信息入口、当前行律动遮罩；各列表页（首页/搜索/歌手分类详情/收藏/歌单详情/最近）与播放页、歌曲信息页同步接线；收藏空状态文案与失效 l10n 键（排序/歌曲菜单）同步清理。
- 第二阶段：首页吸顶搜索框（`library_search_bar.dart` 共用几何、`SliverPersistentHeader` pinned）、移除排序行与 `setSort`、当前播放行律动、搜索页共用搜索框 + 范围筛选条（全部/歌曲/歌手/分类/歌单）、底栏 208×62 贝塞尔肩弧托槽 + 唱片半圆外露 + 纯图标侧 Tab + 播放页隐藏底座 + 仅播放旋转；`scripts/validate_design.py` 旧断言 `top:-8px` → `top:-28px` 并补肩弧/胶囊/旋转断言，校验恢复退出 0；`AGENTS.md`、`docs/product/PRD.md`、`docs/design/IMPLEMENTATION-HANDOFF.md` 相关约定同步。
- 验证（2026-12-26 本机临时下载 Flutter 3.50.4 / Dart 3.14.4，SHA-256 与官方 releases 清单一致）：`dart format` 137 files 0 changed（复查 `--set-exit-if-changed` 退出 0）、`flutter analyze` No issues found、`flutter test` 全量 **287/287 passed**、`python3 scripts/validate_design.py` 退出 0、`git diff --check` 退出 0。真机验证（播放/后台/权限/TalkBack/360-480dp 实机手感）未做；未 commit、未 push。
