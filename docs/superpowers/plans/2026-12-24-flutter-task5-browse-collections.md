---
id: DOC-PLAN-TASK5
title: Task 5 实施方案：浏览、收藏、最近、歌单与来源恢复
status: approved-for-implementation
owner: 项目维护者
version: 1.0.0
updated: 2026-12-24
supersedes: null
tags: [flutter, task-5, plan, collections, browse, sources]
---

# Task 5 实施方案

> 依据 `docs/design/PAGES.md`、`docs/arch/DATA.md`、`docs/arch/API.yaml`、
> `docs/product/M0-DECISIONS.md` 与 `docs/superpowers/plans/
> 2026-12-23-flutter-technical-implementation.md` Task 5。所有范围均已在上述
> 已批准文档内，本文只固定实现细节与文件契约，不新增需求。

## 1. 目标

- 歌手、分类、搜索浏览；收藏、最近播放、歌单完整页面与多类归属。
- 手动分类（单一写入口）、失败摘要、歌曲信息 → 来源恢复路径。
- Drift v7：play_history、genre_overrides、genre_aliases + 预置分类种子。

## 2. 数据层决定

### 2.1 新表（schemaVersion 6 → 7）

| 表 | 字段 | 规则 |
| --- | --- | --- |
| play_history | id, trackId, playedAt, listenedMs | 听满 30 秒或过半（取早者）才写入；拖动进度不计入累计 |
| genre_overrides | trackId, genreId, createdAt | 手动覆盖优先；无覆盖行时按映射后的原始标签归类 |
| genre_aliases | alias, genreId | 明确别名→预置分类；大小写、空格、连字符不敏感 |

索引：`play_history(track_id, played_at)`、`play_history(played_at DESC, id DESC)`、
`genre_overrides(track_id)`、`genre_overrides(genre_id, track_id)`、
`track_genres(genre_id, track_id)`。

### 2.2 分类语义（实现细则）

- 预置分类取 `M0-DECISIONS.md`：古典、轻音乐、流行、摇滚、爵士、民谣、电子、
  嘻哈、原声；`id = preset:<名称>`，`isPreset = true`，`sortOrder` 按上面顺序。
- `unclassified` 是特殊分类行（`isPreset = false`），既作为「未分类」视图，也允许
  用户显式选择「就是不属于任何预置类」；未显式选择时，无有效分类的歌曲同样出现在
  「未分类」视图。
- 有效分类 = 有覆盖行 ? 覆盖行 : 映射后的标签行。映射只按名称与别名表，绝不从
  文件名、歌手或是否有人声猜测；原始标签值始终保留在 track_genres.raw_tag_value 与
  track_genre_tags 中。
- 覆盖保存只写实际变化的行；清空全部覆盖行 = 恢复自动归类（DATA.md 4）。
- 计数为「每类去重歌曲数」，同曲多类在各分类各计一次（PAGES.md 4）。

### 2.3 来源失联与恢复

- `reconcile(requestId)`：先把该来源 available 文件标为 `pending`，走一次
  MediaStore 扫描（`scanAll` 会把重新出现的文件写回 available），扫描结束后仍是
  `pending` 的文件判为 `offline`，并重算 tracks.primary_file_id。
- 移除来源只把 sources.status 置 `removed`、文件置 `revoked`；不删音轨、收藏、
  歌单、历史引用，也不删磁盘文件。
- 来源入口只有两处：曲库失败摘要与歌曲信息；设置页不出现来源入口（Task 6 负责设置页）。

### 2.4 最近播放

- 显示按曲目去重（取每曲最近一次），按本地日历天分组：今天 / 昨天 / 更早。
- 清空需要确认；清空不影响收藏与歌单。
- 歌单卡片「最近使用」= 该歌单内歌曲在 play_history 中的最大时间，派生值，不新增列。

### 2.5 队列与撤销

- 队列写操作只走 player 的 `PlaybackEngine`（REQ-011：下一首播放、添加到队列）。
- 撤销范围限定为「当前表面最后一次操作」：`UndoController` 只保留一条，旧操作不可撤销；
  清空历史与删除歌单不可撤销，因此不提供撤销按钮。

## 3. 单一写入口

| 数据 | 唯一写入者 |
| --- | --- |
| favorites | `FavoriteRepository` |
| playlists / playlist_items | `PlaylistRepository` |
| play_history | `HistoryRepository`（由 `PlayHistoryTracker` 触发） |
| genre_overrides | `ClassificationService` |
| sources / audio_files 状态 | `LibraryRepository` 与 `SourcesRepository`（同一 `LibraryDao`） |
| 队列 | `PlaybackEngine` |

## 4. 文件契约

### 4.1 共享表面（`lib/shared/`）

```dart
// feedback/undo_controller.dart
class UndoAction {
  const UndoAction({
    required this.message,
    this.revert,
    this.viewLabel,
    this.onView,
  });
  final String message;
  final Future<void> Function()? revert; // null = 不可撤销提示
  final String? viewLabel;
  final VoidCallback? onView;
}
class UndoController extends Notifier<UndoAction?> { /* push / undo / clear */ }
final undoControllerProvider = NotifierProvider<UndoController, UndoAction?>(
  UndoController.new,
);

// widgets/inline_feedback.dart
enum FeedbackTone { neutral, success, warning }
class InlineFeedbackBanner extends StatelessWidget {
  const InlineFeedbackBanner({
    super.key,
    required this.text,
    this.tone = FeedbackTone.success,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
  });
}

// widgets/track_tile.dart
class TrackTileData {
  const TrackTileData({
    required this.trackId,
    required this.title,
    required this.artistName,
    required this.availability,
    this.artworkRef,
    this.genres = const [],
    this.trailingText,
  });
  factory TrackTileData.fromTrack(Track track);
  factory TrackTileData.fromFavorite(FavoriteEntry entry);
  factory TrackTileData.fromHistory(HistoryEntry entry);
  factory TrackTileData.fromPlaylistItem(PlaylistItemView item);
}
class TrackTile extends ConsumerWidget {
  const TrackTile({
    required this.data,
    this.onTap,
    this.onMenu,
    this.selected,
    this.onSelect,
    this.trailing,
  });
}
```

### 4.2 弹层（`lib/shared/widgets/`，全部 useRootNavigator，不用 Toast）

- `track_actions_sheet.dart`：`showTrackActionsSheet(context, {required TrackTileData data, required TrackListParams params})`，
  项目：收藏/取消收藏、下一首播放、添加到队列、加入歌单、编辑分类、歌曲信息。
- `playlist_picker_sheet.dart`：`showPlaylistPicker(context, {required List<String> trackIds})`，含搜索、新建、重复添加提示。
- `genre_picker_sheet.dart`：`showGenrePicker(context, {required String trackId})`，
  预置分类多选、未分类说明、原始标签只读。
- `batch_genre_sheet.dart`：`showBatchGenrePicker(context, {required List<String> trackIds})`，多选混合态。
- `filtered_tracks_page.dart`：歌手/分类详情共用的分页、多选、排序与播放列表。
- `sort_sheet.dart`：`showSortSheet(context, {required TrackSort current})` → 返回选择的 `TrackSort?`。
- `confirm_dialog.dart`：`showConfirmDialog(context, {required title, required message, required danger, defaultFocusCancel = true})` → `bool`。

### 4.3 页面与路由（均在两个分支下重复注册，保持 AppShell 固定三槽）

| 路由 | 页面文件 | 页面类 |
| --- | --- | --- |
| `/artists` | features/collections 之外：`features/library/ui/artists_page.dart` | `ArtistsPage` |
| `/artists/:artistId` | `features/library/ui/artist_detail_page.dart` | `ArtistDetailPage` |
| `/genres` | `features/library/ui/genres_page.dart` | `GenresPage` |
| `/genres/:genreId` | `features/library/ui/genre_detail_page.dart` | `GenreDetailPage` |
| `/search` | `features/library/ui/search_page.dart` | `SearchPage` |
| `/sources` | `features/library/ui/sources_page.dart` | `SourcesPage` |
| `/favorites` | `features/collections/ui/favorites_page.dart` | `FavoritesPage` |
| `/recent` | `features/collections/ui/recent_page.dart` | `RecentPage` |
| `/playlists` | `features/collections/ui/playlists_page.dart` | `PlaylistsPage` |
| `/playlists/:playlistId` | `features/collections/ui/playlist_detail_page.dart` | `PlaylistDetailPage` |
| `/mine` | `features/collections/ui/mine_page.dart` | `MinePage`（补齐卡片） |
| `/library` | `features/library/ui/library_page.dart` | `LibraryPage`（搜索入口、Chips、排序、多选、点歌播放） |

## 5. 验收

- 数据层：多分类归属与计数、重复歌单项独立 itemId、失联保留引用、只撤销最后操作、
  重连只自动关联可靠唯一匹配、v6→v7 迁移保留收藏/歌单/历史前数据。
- 规则：`PlayHistoryTracker` 的 30 秒/过半、拖动不计入、重复播放各自成一条。
- UI：360/390/480dp、2.0× 字体、语义标签、面板可键盘/读屏关闭、无 Toast/Snackbar。
- 命令：`dart format`、`flutter analyze`、`dart run build_runner build`、
  `dart run drift_dev make-migrations`、`flutter test`、`flutter build apk --debug`。