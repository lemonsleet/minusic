import 'package:go_router/go_router.dart';
// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/collections/ui/playlist_widgets.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/shared/widgets/confirm_dialog.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';
import 'package:minusic/shared/widgets/track_actions_sheet.dart';
import 'package:minusic/shared/widgets/track_tile.dart';
import 'package:minusic/shared/widgets/app_bottom_sheet.dart';
import 'package:minusic/shared/widgets/bottom_clearance.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/haptics.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/scroll_behavior.dart';
import 'package:minusic/ui/tokens.dart';

final playlistItemsProvider = StreamProvider.family<List<PlaylistItemView>, String>(
  (ref, id) => ref.watch(playlistRepositoryProvider).watchItems(id),
);

/// In-app playlist song list (v1.13 §2.4 + v1.13.3 top bar): back on the
/// left, search and more on the right (48dp targets). Rename / add songs /
/// delete live in the more sheet; search filters this playlist in place.
class PlaylistDetailPage extends ConsumerStatefulWidget {
  const PlaylistDetailPage({super.key, required this.playlistId});
  final String playlistId;
  @override
  ConsumerState<PlaylistDetailPage> createState() => _PlaylistDetailPageState();
}

class _PlaylistDetailPageState extends ConsumerState<PlaylistDetailPage> {
  var _busy = false;
  String? _notice;
  var _searching = false;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _closeSearch() {
    setState(() {
      _searching = false;
      _searchController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final itemsAsync = ref.watch(playlistItemsProvider(widget.playlistId));
    final summaries = ref.watch(playlistsProvider).value ?? const <PlaylistSummary>[];
    final summary = summaries.where((item) => item.id == widget.playlistId).firstOrNull;
    final items = itemsAsync.value ?? const <PlaylistItemView>[];
    final query = _searchController.text.trim().toLowerCase();
    final visible = query.isEmpty
        ? items
        : items
              .where(
                (item) =>
                    item.title.toLowerCase().contains(query) ||
                    item.artistName.toLowerCase().contains(query),
              )
              .toList();
    final tracks = items.map((item) => item.toTrack()).toList();
    return PopScope(
      canPop: !_searching,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _searching) _closeSearch();
      },
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomContentInset(context, discVisible: true)),
          child: Column(
            children: [
              _topBar(context, l10n, colors, summary),
              if (_searching)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: TextField(
                    key: const Key('playlist-detail-search-field'),
                    controller: _searchController,
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: l10n.playlistSearchSongsHint,
                      prefixIcon: const MinusicIcon(MinusicIcons.search, size: 20),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : UiIconButton(
                              plain: true,
                              icon: MinusicIcons.close,
                              iconSize: 18,
                              semanticLabel: l10n.clearSearch,
                              tooltip: l10n.clearSearch,
                              onPressed: () => setState(_searchController.clear),
                            ),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              if (_notice != null)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: InlineFeedbackBanner(
                    text: _notice!,
                    tone: UndoTone.warning,
                    onDismiss: () => setState(() => _notice = null),
                  ),
                ),
              if (items.isNotEmpty && !_searching)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      onPressed: tracks.isEmpty
                          ? null
                          : () => launchPlaybackFromTracks(
                              context,
                              tracks: tracks,
                              trackId: tracks.first.id,
                              entryIds: items.map((item) => item.itemId).toList(),
                              selectedEntryId: items.first.itemId,
                              reason: 'playlist',
                            ),
                      icon: MinusicIcon(
                        MinusicIcons.play,
                        size: 20,
                        color: UiColors.onAccent(context),
                      ),
                      label: Text(l10n.playlistPlayAll),
                    ),
                  ),
                ),
              Expanded(
                child: itemsAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (_, _) => BrowseMessage(
                    icon: MinusicIcons.circleAlert,
                    message: l10n.playlistLoadFailed,
                    actionLabel: l10n.retry,
                    onAction: () => ref.invalidate(playlistItemsProvider(widget.playlistId)),
                  ),
                  data: (value) {
                    if (value.isEmpty) {
                      return ListView(
                        padding: const EdgeInsets.all(24),
                        children: [
                          Text(l10n.playlistDetailEmpty, textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          Center(
                            child: FilledButton.icon(
                              onPressed: summary == null ? null : () => _addSongs(summary),
                              icon: MinusicIcon(
                                MinusicIcons.plus,
                                size: 20,
                                color: UiColors.onAccent(context),
                              ),
                              label: Text(l10n.playlistAddSongs),
                            ),
                          ),
                        ],
                      );
                    }
                    if (visible.isEmpty) {
                      return BrowseMessage(
                        icon: MinusicIcons.searchX,
                        message: l10n.playlistSearchNoResults,
                        actionLabel: l10n.clearSearch,
                        onAction: () => setState(_searchController.clear),
                      );
                    }
                    if (_searching) {
                      return ListView.builder(
                        itemCount: visible.length,
                        itemBuilder: (context, index) {
                          final item = visible[index];
                          return TrackTile(
                            key: ValueKey(item.itemId),
                            data: TrackTileData.fromPlaylistItem(item),
                            onTap: () => _playItem(item, items, tracks),
                            onMenu: () => _showItemMenu(item),
                          );
                        },
                      );
                    }
                    return ScrollConfiguration(
                      behavior: const AppClampingScrollBehavior(),
                      child: ReorderableListView.builder(
                        physics: const ClampingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        itemCount: value.length,
                        onReorderStart: (_) => AppHaptics.mediumImpact(),
                        onReorderEnd: (_) => AppHaptics.mediumImpact(),
                        onReorderItem: _busy ? (_, _) {} : _reorder,
                        itemBuilder: (context, index) {
                          final item = value[index];
                          return TrackTile(
                            key: ValueKey(item.itemId),
                            data: TrackTileData.fromPlaylistItem(item)
                                .copyWith(trailingText: '${index + 1}'),
                            onTap: () => _playItem(item, items, tracks),
                            onMenu: () => _showItemMenu(item),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar(
    BuildContext context,
    AppLocalizations l10n,
    AppColors colors,
    PlaylistSummary? summary,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      child: Row(
        children: [
          UiIconButton(
            key: const Key('playlist-detail-back'),
            plain: true,
            iconSize: 20,
            onPressed: () {
              if (_searching) {
                _closeSearch();
              } else {
                Navigator.maybePop(context);
              }
            },
            icon: MinusicIcons.back,
            semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          ),
          Expanded(
            child: Text(
              summary?.name ?? l10n.playlistsTitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: colors.text, fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ),
          UiIconButton(
            key: const Key('playlist-detail-search'),
            plain: true,
            iconSize: 20,
            onPressed: () => setState(() => _searching = !_searching),
            icon: MinusicIcons.search,
            semanticLabel: l10n.searchTitle,
            tooltip: l10n.searchTitle,
          ),
          UiIconButton(
            key: const Key('playlist-detail-more'),
            plain: true,
            iconSize: 20,
            onPressed: summary == null ? null : () => _showMoreSheet(summary),
            icon: MinusicIcons.more,
            semanticLabel: l10n.playlistMoreActions,
            tooltip: l10n.playlistMoreActions,
          ),
        ],
      ),
    );
  }

  void _playItem(PlaylistItemView item, List<PlaylistItemView> items, List<Track> tracks) {
    launchPlaybackFromTracks(
      context,
      tracks: tracks,
      trackId: item.trackId,
      entryIds: items.map((entry) => entry.itemId).toList(),
      selectedEntryId: item.itemId,
      reason: 'playlist',
    );
  }

  /// More sheet (v1.13.3): rename / add songs / delete as left-icon rows.
  Future<void> _showMoreSheet(PlaylistSummary summary) async {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final action = await showAppBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        summary.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(sheetContext).textTheme.titleLarge
                            ?.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              AppSheetActionRow(
                icon: MinusicIcons.edit,
                label: l10n.playlistRename,
                onTap: () => Navigator.pop(sheetContext, 'rename'),
              ),
              AppSheetActionRow(
                icon: MinusicIcons.listPlus,
                label: l10n.playlistAddSongs,
                onTap: () => Navigator.pop(sheetContext, 'add'),
              ),
              AppSheetActionRow(
                icon: MinusicIcons.trash,
                label: l10n.playlistDelete,
                onTap: () => Navigator.pop(sheetContext, 'delete'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'rename') await _rename(summary);
    if (action == 'add') await _addSongs(summary);
    if (action == 'delete') await _delete(summary);
  }

  Future<void> _addSongs(PlaylistSummary summary) async {
    await showAppBottomSheet<void>(
      context: context,
      builder: (_) => _AddSongsSheet(playlistId: summary.id, playlistName: summary.name),
    );
  }

  Future<void> _showItemMenu(PlaylistItemView item) async {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final items =
        ref.read(playlistItemsProvider(widget.playlistId)).value ?? const <PlaylistItemView>[];
    final index = items.indexWhere((entry) => entry.itemId == item.itemId);
    final action = await showAppBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.moreTrackActions,
                        style: Theme.of(sheetContext).textTheme.titleLarge
                            ?.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              AppSheetActionRow(
                icon: MinusicIcons.arrowUp,
                label: l10n.playlistMoveUp,
                enabled: index > 0,
                onTap: () => Navigator.pop(sheetContext, 'up'),
              ),
              AppSheetActionRow(
                icon: MinusicIcons.arrowDown,
                label: l10n.playlistMoveDown,
                enabled: index >= 0 && index < items.length - 1,
                onTap: () => Navigator.pop(sheetContext, 'down'),
              ),
              AppSheetActionRow(
                icon: MinusicIcons.more,
                label: l10n.moreTrackActions,
                onTap: () => Navigator.pop(sheetContext, 'track'),
              ),
              AppSheetActionRow(
                icon: MinusicIcons.edit,
                label: l10n.editTrack,
                accent: true,
                onTap: () => Navigator.pop(sheetContext, 'edit'),
              ),
              AppSheetActionRow(
                icon: MinusicIcons.listX,
                label: l10n.playlistRemove,
                onTap: () => Navigator.pop(sheetContext, 'remove'),
              ),
              AppSheetActionRow(
                icon: MinusicIcons.close,
                label: l10n.close,
                onTap: () => Navigator.pop(sheetContext),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'track') {
      await showTrackActionsSheet(
        context,
        data: TrackTileData.fromPlaylistItem(item),
        params: const TrackListParams(),
      );
      if (!mounted) return;
    }
    if (action == 'edit') {
      final prefix = playlistBranchPrefix(context);
      await context.push('$prefix/tracks/${item.trackId}/edit');
    }
    if (!mounted) return;
    if (action == 'remove') await _remove(item);
    if (action == 'up') await _moveByButton(item, -1);
    if (action == 'down') await _moveByButton(item, 1);
  }

  Future<void> _moveByButton(PlaylistItemView item, int direction) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final items = await ref.read(playlistItemsProvider(widget.playlistId).future);
      final index = items.indexWhere((entry) => entry.itemId == item.itemId);
      if (index < 0) return;
      final target = index + direction;
      if (target < 0 || target >= items.length) return;
      final beforeIndex = direction < 0 ? index - 1 : index + 2;
      final beforeId = beforeIndex < items.length ? items[beforeIndex].itemId : null;
      await ref.read(playlistRepositoryProvider).moveItemBefore(item.itemId, beforeId);
      ref.read(undoControllerProvider.notifier).clear();
    } catch (_) {
      if (mounted) setState(() => _notice = AppLocalizations.of(context)!.playlistSortFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(PlaylistItemView item) async {
    final l10n = AppLocalizations.of(context)!;
    final repository = ref.read(playlistRepositoryProvider);
    final removed = await repository.removeItem(item.itemId);
    ref
        .read(undoControllerProvider.notifier)
        .push(
          UndoAction(message: l10n.playlistRemoved, revert: () => repository.restoreItem(removed)),
        );
  }

  Future<void> _reorder(int oldIndex, int newIndex) async {
    final visible = ref.read(playlistItemsProvider(widget.playlistId)).value;
    if (visible == null || oldIndex < 0 || oldIndex >= visible.length) return;
    final reordered = List<PlaylistItemView>.of(visible);
    final moved = reordered.removeAt(oldIndex);
    final beforeId = newIndex < reordered.length ? reordered[newIndex].itemId : null;
    setState(() => _busy = true);
    try {
      await ref.read(playlistRepositoryProvider).moveItemBefore(moved.itemId, beforeId);
      ref.read(undoControllerProvider.notifier).clear();
    } catch (_) {
      if (mounted) setState(() => _notice = AppLocalizations.of(context)!.playlistSortFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _rename(PlaylistSummary summary) async {
    final l10n = AppLocalizations.of(context)!;
    await showPlaylistNameDialog<bool>(
      context,
      title: l10n.playlistRenameTitle,
      confirmLabel: l10n.save,
      initialName: summary.name,
      onSubmit: (name) async {
        await ref.read(playlistRepositoryProvider).renamePlaylist(summary.id, name);
        return true;
      },
    );
  }

  Future<void> _delete(PlaylistSummary summary) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.playlistDelete,
      message: l10n.playlistDeleteConfirm(summary.name),
      confirmLabel: l10n.playlistDelete,
      danger: true,
    );
    if (!confirmed || !mounted) return;
    await ref.read(playlistRepositoryProvider).deletePlaylist(summary.id);
    ref.read(undoControllerProvider.notifier).pushMessage(l10n.playlistDeleted(summary.name));
    if (!mounted) return;
    // Playlists live inside Mine now; return to the branch root.
    context.go(playlistBranchPrefix(context));
  }
}

/// Pick songs from the whole library to append to this playlist. Rows stay
/// tappable after adding (duplicate entries are supported), with the
/// in-playlist count shown so the state is never ambiguous.
class _AddSongsSheet extends ConsumerStatefulWidget {
  const _AddSongsSheet({required this.playlistId, required this.playlistName});

  final String playlistId;
  final String playlistName;

  @override
  ConsumerState<_AddSongsSheet> createState() => _AddSongsSheetState();
}

class _AddSongsSheetState extends ConsumerState<_AddSongsSheet> {
  final _searchController = TextEditingController();
  final Set<String> _adding = <String>{};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _add(Track track) async {
    if (_adding.contains(track.id)) return;
    setState(() => _adding.add(track.id));
    try {
      await ref.read(playlistRepositoryProvider).addTrack(widget.playlistId, track.id);
      final count = await ref
          .read(playlistRepositoryProvider)
          .watchItemCount(widget.playlistId)
          .first;
      if (!mounted) return;
      AppHaptics.lightImpact();
      ref
          .read(undoControllerProvider.notifier)
          .pushMessage(
            AppLocalizations.of(context)!.addedToPlaylistCount(widget.playlistName, count),
            tone: UndoTone.success,
          );
    } catch (_) {
      if (mounted) {
        ref
            .read(undoControllerProvider.notifier)
            .pushMessage(AppLocalizations.of(context)!.playlistLoadFailed);
      }
    } finally {
      if (mounted) setState(() => _adding.remove(track.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final query = _searchController.text.trim();
    final params = TrackListParams(search: query, sort: TrackSort.title);
    final tracksAsync = ref.watch(pagedTracksProvider(params));
    final items =
        ref.watch(playlistItemsProvider(widget.playlistId)).value ?? const <PlaylistItemView>[];
    final inPlaylist = <String, int>{};
    for (final item in items) {
      inPlaylist[item.trackId] = (inPlaylist[item.trackId] ?? 0) + 1;
    }
    final tracks = tracksAsync.value ?? const <Track>[];
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.72,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.playlistAddSongs,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  key: const Key('playlist-add-songs-search'),
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: l10n.searchHint,
                    prefixIcon: const MinusicIcon(MinusicIcons.search, size: 20),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : UiIconButton(
                            plain: true,
                            icon: MinusicIcons.close,
                            iconSize: 18,
                            semanticLabel: l10n.clearSearch,
                            tooltip: l10n.clearSearch,
                            onPressed: () => setState(_searchController.clear),
                          ),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              Expanded(
                child: tracksAsync.isLoading && tracks.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : tracks.isEmpty
                    ? BrowseMessage(icon: MinusicIcons.searchX, message: l10n.searchNoResults)
                    : NotificationListener<ScrollNotification>(
                        // Same bottom-trigger paging as album detail: the
                        // first page is 60 tracks, loadMore widens the
                        // window so the whole library stays reachable.
                        onNotification: (notification) {
                          if (notification.metrics.extentAfter < 240 &&
                              ref.read(pagedTracksProvider(params).notifier).canLoadMore()) {
                            ref.read(pagedTracksProvider(params).notifier).loadMore();
                          }
                          return false;
                        },
                        child: ListView.builder(
                          key: const Key('playlist-add-songs-list'),
                          itemCount:
                              tracks.length +
                              (tracks.length >= 60 &&
                                      ref.read(pagedTracksProvider(params).notifier).canLoadMore()
                                  ? 1
                                  : 0),
                          itemBuilder: (context, index) {
                            if (index == tracks.length) {
                              return Padding(
                                padding: const EdgeInsets.all(12),
                                child: TextButton(
                                  key: const Key('playlist-add-songs-load-more'),
                                  onPressed: () =>
                                      ref.read(pagedTracksProvider(params).notifier).loadMore(),
                                  child: Text(l10n.loadMore),
                                ),
                              );
                            }
                            final track = tracks[index];
                            final count = inPlaylist[track.id] ?? 0;
                            // No TrackTile onMenu here: its "…" affordance
                            // promises a menu, but this sheet only adds.
                            // The trailing playlist-add button says so.
                            return Row(
                              children: [
                                Expanded(
                                  child: TrackTile(
                                    key: ValueKey('playlist-add-${track.id}'),
                                    data: TrackTileData.fromTrack(track)
                                        .copyWith(trailingText: count == 0 ? null : '×$count'),
                                    onTap: () => _add(track),
                                  ),
                                ),
                                Tooltip(
                                  message: '${l10n.addToPlaylist}：${track.title}',
                                  excludeFromSemantics: true,
                                  child: UiPressable(
                                    key: ValueKey('playlist-add-button-${track.id}'),
                                    enabled: !_adding.contains(track.id),
                                    onTap: _adding.contains(track.id) ? null : () => _add(track),
                                    semanticLabel: '${l10n.addToPlaylist}：${track.title}',
                                    builder: (context, pressed) => SizedBox(
                                      width: 48,
                                      height: 48,
                                      child: Center(
                                        child: MinusicIcon(
                                          MinusicIcons.listPlus,
                                          size: 20,
                                          color: _adding.contains(track.id)
                                              ? colors.muted.withValues(alpha: 0.55)
                                              : pressed
                                              ? colors.accentFg.withValues(alpha: 0.72)
                                              : colors.accentFg,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
