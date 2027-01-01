import 'dart:io';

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

class _PlaylistDetailPageState extends ConsumerState<PlaylistDetailPage>
    with TrackSelection<PlaylistDetailPage> {
  final _outer = ScrollController();
  var _busy = false;
  String? _notice;
  var _searching = false;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _outer.dispose();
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
      canPop: !_searching && !selectingTracks,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _searching) _closeSearch();
        if (!didPop && selectingTracks) exitPicking();
      },
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                if (!_searching) _topBar(context, l10n, colors, summary),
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
                        prefixIcon: UiIconButton(
                          plain: true,
                          icon: MinusicIcons.back,
                          semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
                          onPressed: _closeSearch,
                        ),
                        suffixIcon: UiIconButton(
                          plain: true,
                          icon: MinusicIcons.close,
                          iconSize: 18,
                          semanticLabel: l10n.clearSearch,
                          tooltip: l10n.clearSearch,
                          onPressed: () => _searchController.text.isEmpty
                              ? _closeSearch()
                              : setState(_searchController.clear),
                        ),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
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
                Expanded(
                  child: NestedScrollView(
                    controller: _outer,
                    headerSliverBuilder: (context, _) => [
                      if (!_searching)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 18),
                            child: Column(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(18),
                                  child: SizedBox.square(
                                    dimension: 168,
                                    child: summary?.cover == null
                                        ? _fallback(context)
                                        : Image.file(
                                            File(summary!.cover!),
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, _, _) => _fallback(context),
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  summary?.name ?? l10n.playlistsTitle,
                                  maxLines: 2,
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: colors.text,
                                    fontSize: 23,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  l10n.trackCount(items.length),
                                  style: TextStyle(color: colors.muted),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                    body: Column(
                      children: [
                        if (selectingTracks)
                          selectionHeader([for (final entry in items) entry.itemId])
                        else if (items.isNotEmpty && !_searching)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 132,
                                  height: 48,
                                  child: FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      minimumSize: const Size(132, 40),
                                      shape: const StadiumBorder(),
                                    ),
                                    onPressed: tracks.isEmpty
                                        ? null
                                        : () => launchPlaybackFromTracks(
                                            context,
                                            tracks: tracks,
                                            trackId: tracks.first.id,
                                            playAll: true,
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
                                const Spacer(),
                                UiIconButton(
                                  key: const Key('playlist-select'),
                                  plain: true,
                                  icon: MinusicIcons.listCheck,
                                  semanticLabel: l10n.selectTrack,
                                  onPressed: startPicking,
                                ),
                              ],
                            ),
                          ),
                        Expanded(
                          child: itemsAsync.when(
                            loading: () => const Center(child: CircularProgressIndicator()),
                            error: (_, _) => BrowseMessage(
                              icon: MinusicIcons.circleAlert,
                              message: l10n.playlistLoadFailed,
                              actionLabel: l10n.retry,
                              onAction: () =>
                                  ref.invalidate(playlistItemsProvider(widget.playlistId)),
                            ),
                            data: (value) {
                              if (_searching && query.isEmpty) return const SizedBox.shrink();
                              if (value.isEmpty) {
                                return ListView(
                                  padding: const EdgeInsets.all(24),
                                  children: [
                                    Text(l10n.playlistDetailEmpty, textAlign: TextAlign.center),
                                    const SizedBox(height: 16),
                                    Center(
                                      child: FilledButton.icon(
                                        onPressed: summary == null
                                            ? null
                                            : () => _addSongs(summary),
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
                                  onAction: _closeSearch,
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
                                      onMenu: selectingTracks ? null : () => _showItemMenu(item),
                                    );
                                  },
                                );
                              }
                              return ScrollConfiguration(
                                behavior: const AppClampingScrollBehavior(),
                                child: ReorderableListView.builder(
                                  key: PageStorageKey(widget.playlistId),
                                  padding: EdgeInsets.only(
                                    bottom: bottomContentInset(context, discVisible: true),
                                  ),
                                  buildDefaultDragHandles: !selectingTracks,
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
                                      data: TrackTileData.fromPlaylistItem(item),
                                      selecting: selectingTracks,
                                      selected: picked(item.itemId),
                                      showSelectionCover: true,
                                      onSelect: selectingTracks
                                          ? () => toggleEntry(item.itemId)
                                          : null,
                                      onTap: () => _playItem(item, items, tracks),
                                      onMenu: selectingTracks ? null : () => _showItemMenu(item),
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
              ],
            ),
            if (selectingTracks)
              Positioned(
                left: 18,
                right: 18,
                bottom: MediaQuery.viewPaddingOf(context).bottom + 20,
                child: selectionActions([
                  for (final item in items)
                    if (picked(item.itemId)) item.trackId,
                ]),
              ),
          ],
        ),
      ),
    );
  }

  Widget _fallback(BuildContext context) => ColoredBox(
    color: UiColors.of(context).accentSoft,
    child: const Center(child: MinusicIcon(MinusicIcons.music, size: 62)),
  );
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
          const SizedBox(width: 48),
          Expanded(
            child: AnimatedBuilder(
              animation: _outer,
              builder: (context, _) {
                final distance = _outer.hasClients && _outer.position.hasContentDimensions
                    ? _outer.position.maxScrollExtent - _outer.offset
                    : double.infinity;
                if (distance >= 44) return const SizedBox.shrink();
                return Opacity(
                  opacity: (1 - distance / 44).clamp(0, 1),
                  child: Text(
                    summary?.name ?? l10n.playlistsTitle,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: colors.text, fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                );
              },
            ),
          ),
          UiIconButton(
            key: const Key('playlist-detail-search'),
            plain: true,
            iconSize: 20,
            onPressed: () {
              if (selectingTracks) exitPicking();
              setState(() => _searching = true);
            },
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
    await context.push('${GoRouterState.of(context).uri.path}/add-songs', extra: summary.name);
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
