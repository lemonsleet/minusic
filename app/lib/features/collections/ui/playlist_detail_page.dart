import 'package:go_router/go_router.dart';
// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/collections/ui/playlists_page.dart';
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

final playlistItemsProvider = StreamProvider.family<List<PlaylistItemView>, String>(
  (ref, id) => ref.watch(playlistRepositoryProvider).watchItems(id),
);

class PlaylistDetailPage extends ConsumerStatefulWidget {
  const PlaylistDetailPage({super.key, required this.playlistId});
  final String playlistId;
  @override
  ConsumerState<PlaylistDetailPage> createState() => _PlaylistDetailPageState();
}

class _PlaylistDetailPageState extends ConsumerState<PlaylistDetailPage> {
  var _busy = false;
  String? _notice;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final itemsAsync = ref.watch(playlistItemsProvider(widget.playlistId));
    final summaries = ref.watch(playlistsProvider).value ?? const <PlaylistSummary>[];
    final summary = summaries.where((item) => item.id == widget.playlistId).firstOrNull;
    final items = itemsAsync.value ?? const <PlaylistItemView>[];
    final tracks = items.map((item) => item.toTrack()).toList();
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: 122 + MediaQuery.viewPaddingOf(context).bottom),
        child: Column(
          children: [
            ListTile(
              leading: BackButton(onPressed: () => Navigator.maybePop(context)),
              title: Text(
                summary?.name ?? l10n.playlistsTitle,
                maxLines: 2,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              trailing: summary == null
                  ? null
                  : PopupMenuButton<String>(
                      onSelected: (value) =>
                          value == 'rename' ? _rename(summary) : _delete(summary),
                      itemBuilder: (context) => [
                        PopupMenuItem(value: 'rename', child: Text(l10n.playlistRename)),
                        PopupMenuItem(value: 'delete', child: Text(l10n.playlistDelete)),
                      ],
                    ),
            ),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: UndoFeedback()),
            if (_notice != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: InlineFeedbackBanner(
                  text: _notice!,
                  tone: UndoTone.warning,
                  onDismiss: () => setState(() => _notice = null),
                ),
              ),
            if (items.isNotEmpty)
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
                    icon: const Icon(Icons.play_arrow),
                    label: Text(l10n.playlistPlayAll),
                  ),
                ),
              ),
            Expanded(
              child: itemsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => BrowseMessage(
                  icon: Icons.error_outline,
                  message: l10n.playlistLoadFailed,
                  actionLabel: l10n.retry,
                  onAction: () => ref.invalidate(playlistItemsProvider(widget.playlistId)),
                ),
                data: (value) => value.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.all(24),
                        children: [Text(l10n.playlistDetailEmpty, textAlign: TextAlign.center)],
                      )
                    : ReorderableListView.builder(
                        itemCount: value.length,
                        onReorderItem: _busy ? (_, _) {} : _reorder,
                        itemBuilder: (context, index) {
                          final item = value[index];
                          return TrackTile(
                            key: ValueKey(item.itemId),
                            data: TrackTileData.fromPlaylistItem(item)
                                .copyWith(trailingText: '${index + 1}'),
                            onTap: () => launchPlaybackFromTracks(
                              context,
                              tracks: tracks,
                              trackId: item.trackId,
                              entryIds: items.map((entry) => entry.itemId).toList(),
                              selectedEntryId: item.itemId,
                              reason: 'playlist',
                            ),
                            onMenu: () => _showItemMenu(item),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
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
                padding: const EdgeInsets.fromLTRB(20, 0, 8, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.moreTrackActions,
                        style: Theme.of(sheetContext).textTheme.titleLarge
                            ?.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: const Icon(Icons.close_rounded),
                      tooltip: l10n.close,
                      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    ),
                  ],
                ),
              ),
              AppSheetActionRow(
                icon: Icons.arrow_upward_rounded,
                label: l10n.playlistMoveUp,
                enabled: index > 0,
                onTap: () => Navigator.pop(sheetContext, 'up'),
              ),
              AppSheetActionRow(
                icon: Icons.arrow_downward_rounded,
                label: l10n.playlistMoveDown,
                enabled: index >= 0 && index < items.length - 1,
                onTap: () => Navigator.pop(sheetContext, 'down'),
              ),
              AppSheetActionRow(
                icon: Icons.more_horiz_rounded,
                label: l10n.moreTrackActions,
                onTap: () => Navigator.pop(sheetContext, 'track'),
              ),
              AppSheetActionRow(
                icon: Icons.edit_note_rounded,
                label: l10n.editTrack,
                accent: true,
                onTap: () => Navigator.pop(sheetContext, 'edit'),
              ),
              AppSheetActionRow(
                icon: Icons.playlist_remove_rounded,
                label: l10n.playlistRemove,
                onTap: () => Navigator.pop(sheetContext, 'remove'),
              ),
              AppSheetActionRow(
                icon: Icons.close_rounded,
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
      final current = GoRouterState.of(context).uri.path;
      final prefix = current.startsWith('/mine') ? '/mine' : '/library';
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
    final prefix = browseBranchPrefix(context);
    context.go('$prefix/playlists');
  }
}
