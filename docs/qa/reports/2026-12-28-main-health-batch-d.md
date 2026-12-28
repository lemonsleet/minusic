# main 健康修复批次 D（UI/设计契约/P2）报告

> 基线 `d2f580d`（`origin/main`），本地分支 `batch-d-ui`，未推送、未合并 main、未删分支。真机未测（本机无 Android 真机/JDK/Android SDK）。
> `validate_design.py` 基线既有 6 项 prototype 失败（genres/playlists screen、分类变更预览、genreCount、手动分类/当前、organize flow 6 vs 5），本批未为它删功能/改校验；契约同步方式：以 DESIGN/PAGES/MOTION 文本契约为准改 Flutter 与文档，prototype.html 的 v1.13 差异（分类/流派移除等）待维护者裁决后再同步原型与校验脚本。

> **2026-12-28 复审订正**：下文 P2-2「CI format 改纯检查」仅为本地改动，因 GitHub App 无 workflows 权限（403）**未推送**，远端 CI 仍为旧 workflow，待维护者手动应用或授权后补推；不得读作已完成。残余清单另补：Overlay 动画（消息胶囊/重要卡入场与横滑关闭动效未完整落地）、设置页底距（32dp 与键盘避让的真机核对未做）、文档小项（部分历史报告中的分类/流派与 2221 表述仅作历史记录，现行契约以 PAGES/DESIGN 为准）。复审打回 F1（警告态撤销重试）与 F2（搜索入口 offset 接线）已在 v1.13 补做批同分支修复。

## 698e21f 差异冻结与逐项核对结论

`d2f580d` 是 `-s ours` 合并：第二父 `698e21f`（`design/prototype-align-v112`，自 `f3e965a` 的 2 个提交 `2a17acd`+`7b5955a`）内容被整体丢弃。`git diff --name-status f3e965a 698e21f` 共 111 个文件（清单见附录）。逐项结论：

### 本批已恢复/适配
- `search_page.dart`（OverflowBox 固定高度、onDrag 收键盘、吸顶搜索框+范围条、6 Chips、歌单分支、多选+PopScope 先退多选、清除 tooltip=清除搜索）+ 新增 `search_bar_shell.dart`、library 辅助函数与 `SearchWrapHeaderDelegate`、所需 l10n 键（三语）。
- `artists_page.dart` 120dp 圆图 2 列网格 + `ArtistSummary.artworkRef` DAO 子查询；`genres_page.dart` 四宫格卡 + `GenreSummary` 代表曲/封面聚合（DAO）。
- `confirm_dialog.dart` 不再原生 AlertDialog（新契约 `app_dialog.dart`，歌单名/失败明细框一并迁移）；业务页裸 ListTile/CheckboxListTile/RadioListTile 全清（新 `app_list_row.dart`，含 TrackTile）。
- UndoFeedback 文档流横幅全清，改为根 Overlay 消息/重要提示（`app_message_overlay.dart`）。偏差：可逆操作仍在胶囊提供「撤销」以免收藏/队列/歌单移除失去唯一恢复路径；v1.12「Toast 默认无撤销+菜单原地切换」需维护者裁决后另批补齐，`undoQueueEdit` 未删。
- `app_theme.dart` 补 `danger` token、dark `accentFg=#8CCBDC` 与 DESIGN 对齐。

### 已被 main 后续工作取代（不恢复旧版）
- 播放页/黑胶：main `c8852a5` 大黑胶 + `5637654` Tab 栏/飞入已取代 698 的 `vinyl_turntable.dart`/player 对齐；歌曲详情：main 详情重做取代 `immersive_track_detail.dart`；BottomSheet/歌曲菜单/分类/歌单面板：main 面板下拉与左图标右文字行更新；`app_shell/floating_nav_bar`：main 三态更新。

### 仍丢失、本批未恢复（残余，需后续批次/裁决）
- 完整 v1.12 Overlay 系统（`shared/overlay/*`、`app_overlay_colors.dart`、重要/消息双通道分类、Dialog 四模板 busy 锁等）：本批只落地消息胶囊+重要卡+契约 Dialog 基础形，`queue_launcher` 等反馈分类未迁移，页面内 `InlineFeedbackBanner`（扫描/来源/批量摘要）仍在。
- 曲库吸顶全宽搜索框入口与移除排序（main 仍图标入口+排序面板；DESIGN 要求无排序入口）：本批只恢复搜索页吸顶，排序面板仅换契约行。
- 非 Tab 栏页面对齐的其余部分：backup/restore、favorites/recent/playlist(s) 细节、album/artist 详情沉浸、filtered_tracks、sources、tag_genres、appearance/settings 细节、cover_palette、browse_providers 等 698 改动未逐文件移植；其中专辑沉浸/流派卡/设置组在 main 已有 v1.11 实现，差异需逐页视觉验收后决定。
- 698 的测试与证据（prototype_parity、overlay 测试、真机截图/报告/计划、overlay_behavior_check）未恢复；本批新增契约组件测试与搜索/歌手/分类断言更新。
- `undo_controller.dart`/`inline_feedback.dart`/`sort_sheet.dart` 在 698 被删，main 保留；本批保留前两者（反馈通道）与排序（见上）。

## 本批改动（11/12/P2）
- 11：版本 `0.2.0+4`→`0.2.0+8`（高于真机已装 +7）；搜索页恢复（上）；UndoFeedback 横幅移除；清除 tooltip 改 `clearSearch`；过期文档状态行同步（STATUS/HANDOFF/CHANGELOG/QA 方案/PRD/REQUIREMENTS/PAGES/DESIGN）。
- 12：页面转场 180ms 淡入淡出+reduced-motion（router fadePage + pageTransitionsTheme 兜底，播放页保留 260/220 契约）；`/player` 按最近分支重定向；小唱片飞行 700ms 看门狗（锚点未测出不锁 `_discFlying/_openingPlayer`）；底栏三态已有透明度过渡、设置页隐藏改 140ms 淡出+不可聚焦/不可点/读屏排除；全库起播 await 后 TOCTOU 重检、非随机 O(1) 视图、排序/入队前让出飞行动画首帧；裸 ListTile/AlertDialog/歌手 ListTile+CircleAvatar 全改契约组件；danger token 与 dark accentFg 对齐。
- P2-1：核实 `analysis_options.yaml` 已有 `plugins: riverpod_lint ^3.2.0` 但 pubspec/lock 无依赖（未真正启用）；已加 dev_dependency `riverpod_lint: ^3.2.0`（3.x 官方 plugins 方式），analyze 暴露问题见验证记录。
- P2-2：CI 去掉先 `dart format .` 改写，只留 `--set-exit-if-changed` 纯检查；gen-l10n/build_runner 后加 `git diff --exit-code -- lib`，生成代码须与仓库提交一致。
- P2-3：未修（不假装）。当前 AGP 9.3.1/Gradle 9.5.0/KGP 2.4.20，`android.newDsl=false`+`builtInKotlin=false` 是 Flutter 3.50.4 模板值且为 legacy audio 插件 variant API 桥；弃用警告主要来自插件侧 KGP 应用与 jetifier。升级路径：① 等/升 just_audio、just_audio_background、audio_session、permission_handler 到支持 AGP9 built-in Kotlin+new DSL 的版本；② 删 `kotlin-android` 插件与 settings KGP、置 `builtInKotlin=true`（或删该行）、删 `newDsl=false`、删 `enableJetifier`；③ JDK21+Android SDK37 下跑 `gradlew testDebugUnitTest lintDebug`+debug/release 构建+真机播放矩阵。风险：插件未适配时构建直接失败或后台播放回归；本机无 JDK/Android SDK，未验证，故本批不动构建链。

## 验证（实跑，Flutter 3.50.4/Dart 3.14.4，~/workspace/tools/flutter-3.50.4）
- `dart format --output=none --set-exit-if-changed lib test`：0 changed，exit 0。
- `flutter analyze --no-pub`（riverpod_lint 3.2.0 plugins 真启用后）：No issues found，exit 0。启用初期仅暴露 1 个 unused_import（已修），无 riverpod 专属 lint 命中。
- `flutter test --no-pub` 全量：**362/362 passed**，exit 0（含新增 contract_widgets 3 项、搜索 Chips/歌单/清除 tooltip、歌手网格、分类去重计数断言）。
- `python3 scripts/validate_design.py`：exit 1，仍为基线既有 6 项 prototype 失败，未新增。
- 未验证：Android 真机（搜索键盘漂移、飞行、底栏淡出、TalkBack、reduced-motion 实机）、原生单测/APK 构建（本机无 JDK/Android SDK）、build_runner 生成一致性（CI 新增 git diff 门禁，本地未跑 build_runner）、CI 远端。

## 附录：f3e965a..698e21f 111 文件清单
```
M	AGENTS.md
M	CHANGELOG.md
M	app/lib/app.dart
M	app/lib/core/router/app_router.dart
A	app/lib/core/theme/app_overlay_colors.dart
M	app/lib/core/theme/app_theme.dart
M	app/lib/features/backup/ui/backup_page.dart
M	app/lib/features/backup/ui/backup_providers.dart
M	app/lib/features/backup/ui/restore_page.dart
M	app/lib/features/collections/ui/favorites_page.dart
M	app/lib/features/collections/ui/playlist_detail_page.dart
M	app/lib/features/collections/ui/playlists_page.dart
M	app/lib/features/collections/ui/recent_page.dart
M	app/lib/features/library/data/library_dao.dart
M	app/lib/features/library/data/library_models.dart
M	app/lib/features/library/ui/album_detail_page.dart
M	app/lib/features/library/ui/albums_page.dart
M	app/lib/features/library/ui/artist_detail_page.dart
M	app/lib/features/library/ui/artists_page.dart
M	app/lib/features/library/ui/cover_palette.dart
M	app/lib/features/library/ui/filtered_tracks_page.dart
M	app/lib/features/library/ui/genres_page.dart
M	app/lib/features/library/ui/library_page.dart
M	app/lib/features/library/ui/search_page.dart
M	app/lib/features/library/ui/sources_page.dart
M	app/lib/features/library/ui/tag_genres_page.dart
A	app/lib/features/library/ui/widgets/immersive_track_detail.dart
M	app/lib/features/player/ui/player_page.dart
A	app/lib/features/player/ui/vinyl_turntable.dart
M	app/lib/features/settings/ui/appearance_page.dart
M	app/lib/features/settings/ui/settings_page.dart
M	app/lib/l10n/app_en.arb
M	app/lib/l10n/app_localizations.dart
M	app/lib/l10n/app_localizations_en.dart
M	app/lib/l10n/app_localizations_zh.dart
M	app/lib/l10n/app_zh.arb
M	app/lib/l10n/app_zh_Hant.arb
D	app/lib/shared/feedback/undo_controller.dart
A	app/lib/shared/overlay/app_dialog.dart
A	app/lib/shared/overlay/app_overlay_host.dart
A	app/lib/shared/overlay/overlay_models.dart
A	app/lib/shared/overlay/overlay_providers.dart
A	app/lib/shared/overlay/toast_widgets.dart
M	app/lib/shared/playback/queue_launcher.dart
M	app/lib/shared/widgets/batch_genre_sheet.dart
M	app/lib/shared/widgets/browse_cards.dart
M	app/lib/shared/widgets/confirm_dialog.dart
M	app/lib/shared/widgets/genre_picker_sheet.dart
D	app/lib/shared/widgets/inline_feedback.dart
M	app/lib/shared/widgets/playlist_picker_sheet.dart
A	app/lib/shared/widgets/search_bar_shell.dart
D	app/lib/shared/widgets/sort_sheet.dart
M	app/lib/shared/widgets/track_actions_sheet.dart
M	app/lib/shared/widgets/track_tile.dart
A	app/test/core/theme/app_overlay_colors_test.dart
M	app/test/features/backup/ui/backup_app_router_test.dart
M	app/test/features/backup/ui/backup_pages_test.dart
M	app/test/features/collections/ui/collection_pages_test.dart
A	app/test/features/collections/ui/playlist_delete_toast_test.dart
M	app/test/features/library/data/browse_repository_test.dart
M	app/test/features/library/ui/album_detail_page_test.dart
M	app/test/features/library/ui/browse_pages_test.dart
A	app/test/features/library/ui/prototype_parity_test.dart
M	app/test/features/onboarding/ui/startup_flow_test.dart
A	app/test/features/player/ui/vinyl_turntable_test.dart
M	app/test/features/shell/app_shell_test.dart
A	app/test/helpers/fake_playback_engine.dart
M	app/test/helpers/task5_page_harness.dart
D	app/test/shared/feedback/undo_controller_test.dart
A	app/test/shared/overlay/app_dialog_test.dart
A	app/test/shared/overlay/app_overlay_host_test.dart
A	app/test/shared/overlay/overlay_providers_test.dart
A	app/test/shared/overlay/toast_widgets_test.dart
M	app/test/shared/playback/queue_launcher_test.dart
M	app/test/shared/widgets/batch_genre_sheet_test.dart
M	app/test/shared/widgets/release_polish_test.dart
M	app/test/shared/widgets/track_tile_test.dart
M	docs/HANDOFF.md
M	docs/INDEX.md
M	docs/STATUS.md
M	docs/eng/TEST-PLAN.md
M	docs/product/CHANGES.md
A	docs/qa/evidence/2026-12-27-non-tabbar/01_library_initial.png
A	docs/qa/evidence/2026-12-27-non-tabbar/02_library_sticky_search.png
A	docs/qa/evidence/2026-12-27-non-tabbar/03_search_after_keyboard_close.png
A	docs/qa/evidence/2026-12-27-non-tabbar/04_search_query_old.png
A	docs/qa/evidence/2026-12-27-non-tabbar/05_library_after_search_back.png
A	docs/qa/evidence/2026-12-27-non-tabbar/06_song_menu_in_place_toggle.png
A	docs/qa/evidence/2026-12-27-non-tabbar/07_mine_2221_cards.png
A	docs/qa/evidence/2026-12-27-non-tabbar/08_genres_mosaic_cards.png
A	docs/qa/evidence/2026-12-27-non-tabbar/09_artists_circle_grid.png
A	docs/qa/evidence/2026-12-27-non-tabbar/10_artist_detail_hero.png
A	docs/qa/evidence/2026-12-27-non-tabbar/11_artist_detail_batch_inline.png
A	docs/qa/evidence/2026-12-27-non-tabbar/12_batch_message_toast_light.png
A	docs/qa/evidence/2026-12-27-non-tabbar/13_after_toast_auto_dismissed.png
A	docs/qa/evidence/2026-12-27-non-tabbar/17_dialog_input_keyboard.png
A	docs/qa/evidence/2026-12-27-non-tabbar/18_dialog_danger_confirm.png
A	docs/qa/evidence/2026-12-27-non-tabbar/19_playlist_deleted_toast_after_nav.png
A	docs/qa/evidence/2026-12-27-non-tabbar/20_appearance_dark.png
A	docs/qa/evidence/2026-12-27-non-tabbar/23_dialog_duplicate_inline_error.png
A	docs/qa/evidence/2026-12-27-non-tabbar/24_dark_message_toast.png
A	docs/qa/evidence/2026-12-27-non-tabbar/25_theme_restored_light.png
A	docs/qa/evidence/2026-12-27-non-tabbar/26_player_playing_A.png
A	docs/qa/evidence/2026-12-27-non-tabbar/27_player_playing_B.png
A	docs/qa/evidence/2026-12-27-non-tabbar/28_player_paused_C.png
A	docs/qa/evidence/2026-12-27-non-tabbar/29_player_paused_D.png
A	docs/qa/evidence/2026-12-27-non-tabbar/device_results.json
A	docs/qa/reports/2026-12-27-device-test-non-tabbar.md
A	docs/qa/reports/2026-12-27-prototype-align-non-tabbar.md
A	docs/superpowers/plans/2026-12-27-prototype-align-non-tabbar.md
A	scripts/overlay_behavior_check.mjs
```
