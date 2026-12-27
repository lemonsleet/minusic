// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/app_bottom_sheet.dart';
import 'package:minusic/shared/widgets/genre_picker_sheet.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';
import 'package:minusic/shared/widgets/playlist_picker_sheet.dart';
import 'package:minusic/shared/widgets/track_tile.dart';

/// The song menu shared by every list that shows a [TrackTile]
/// (docs/design/PAGES.md 3).
///
/// Order: select (optional), favorite, play next, add to queue, add to playlist,
/// edit genres, edit song, track info. Playback actions stay disabled with reason on
/// their own row when the source is not available; organising actions keep
/// working. Feedback stays inside the sheet, so the menu stays open after a
/// favorite or queue edit and the last action can be undone from here.
///
/// [params] is the list context the menu was opened from.
Future<void> showTrackActionsSheet(
  BuildContext context, {
  required TrackTileData data,
  required TrackListParams params,
  VoidCallback? onSelect,
}) async {
  final followUp = await showAppBottomSheet<_TrackAction>(
    context: context,
    builder: (sheetContext) => _TrackActionsSheet(data: data, onSelect: onSelect),
  );
  if (followUp == null || !context.mounted) return;
  switch (followUp) {
    case _TrackAction.select:
      onSelect?.call();
    case _TrackAction.playlist:
      await showPlaylistPicker(context, trackIds: [data.trackId]);
    case _TrackAction.genres:
      await showGenrePicker(context, trackId: data.trackId);
    case _TrackAction.edit:
      final current = GoRouterState.of(context).uri.path;
      final prefix = current.startsWith('/mine') ? '/mine' : '/library';
      await context.push('$prefix/tracks/${data.trackId}/edit');
    case _TrackAction.info:
      final current = GoRouterState.of(context).uri.path;
      final prefix = current.startsWith('/mine') ? '/mine' : '/library';
      await context.push('$prefix/tracks/${data.trackId}');
  }
}

enum _TrackAction { select, playlist, genres, edit, info }

class _TrackActionsSheet extends ConsumerStatefulWidget {
  const _TrackActionsSheet({required this.data, this.onSelect});

  final TrackTileData data;
  final VoidCallback? onSelect;

  @override
  ConsumerState<_TrackActionsSheet> createState() => _TrackActionsSheetState();
}

class _TrackActionsSheetState extends ConsumerState<_TrackActionsSheet> {
  var _busy = false;
  var _showFeedback = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final data = widget.data;
    final isFavorite = ref.watch(favoriteIdsProvider).value?.contains(data.trackId) ?? false;
    final playable = data.isPlayable;
    final reason = playable ? null : _availabilityReason(l10n, data.availability);
    final media = MediaQuery.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: _sheetMaxHeight(media)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 8, 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.moreTrackActions,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            data.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: colors.muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                      tooltip: l10n.close,
                    ),
                  ],
                ),
              ),
              if (_showFeedback)
                const Padding(padding: EdgeInsets.fromLTRB(18, 0, 18, 8), child: UndoFeedback()),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 8),
                  children: [
                    if (widget.onSelect != null)
                      _tile(
                        icon: Icons.check_box_outlined,
                        label: l10n.selectTrack,
                        onTap: () => Navigator.of(context).pop(_TrackAction.select),
                      ),
                    _tile(
                      icon: isFavorite ? Icons.favorite : Icons.favorite_border,
                      iconColor: isFavorite ? colors.accent : null,
                      label: isFavorite
                          ? l10n.unfavoriteTrack(data.title)
                          : l10n.favoriteTrack(data.title),
                      onTap: () => _toggleFavorite(isFavorite),
                    ),
                    _tile(
                      icon: Icons.queue_play_next,
                      label: l10n.playNextTrack,
                      reason: reason,
                      onTap: playable ? () => _enqueue(playNext: true) : null,
                    ),
                    _tile(
                      icon: Icons.playlist_add,
                      label: l10n.addToQueue,
                      reason: reason,
                      onTap: playable ? () => _enqueue(playNext: false) : null,
                    ),
                    _tile(
                      icon: Icons.playlist_add_check,
                      label: l10n.addToPlaylist,
                      onTap: () => Navigator.of(context).pop(_TrackAction.playlist),
                    ),
                    _tile(
                      icon: Icons.category_outlined,
                      label: l10n.editGenres,
                      onTap: () => Navigator.of(context).pop(_TrackAction.genres),
                    ),
                    _tile(
                      icon: Icons.edit_note_rounded,
                      label: l10n.editTrack,
                      accent: true,
                      onTap: () => Navigator.of(context).pop(_TrackAction.edit),
                    ),
                    _tile(
                      icon: Icons.info_outline,
                      label: l10n.trackInfo,
                      onTap: () => Navigator.of(context).pop(_TrackAction.info),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile({
    required IconData icon,
    required String label,
    String? reason,
    VoidCallback? onTap,
    Color? iconColor,
    bool accent = false,
  }) {
    final enabled = onTap != null && !_busy;
    return AppSheetActionRow(
      icon: icon,
      label: label,
      subtitle: reason,
      accent: accent,
      iconColor: iconColor,
      enabled: enabled,
      onTap: enabled ? onTap : null,
    );
  }

  Future<void> _toggleFavorite(bool isFavorite) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    final repository = ref.read(favoriteRepositoryProvider);
    final notifier = ref.read(undoControllerProvider.notifier);
    setState(() => _busy = true);
    try {
      final previousAddedAt = isFavorite
          ? await repository.favoriteAddedAt(widget.data.trackId)
          : null;
      await repository.setFavorite(widget.data.trackId, !isFavorite);
      notifier.push(
        UndoAction(
          message: isFavorite
              ? l10n.unfavorited(widget.data.title)
              : l10n.favorited(widget.data.title),
          revert: () => repository.setFavorite(
            widget.data.trackId,
            isFavorite,
            addedAt: isFavorite ? previousAddedAt : null,
          ),
        ),
      );
      if (mounted) setState(() => _showFeedback = true);
    } catch (_) {
      notifier.pushMessage(l10n.favoriteFailed);
      if (mounted) setState(() => _showFeedback = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _enqueue({required bool playNext}) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    final notifier = ref.read(undoControllerProvider.notifier);
    setState(() => _busy = true);
    try {
      final engine = await ref.read(playbackEngineProvider.future);
      final result = playNext
          ? await engine.queueNext(widget.data.trackId)
          : await engine.appendQueue(widget.data.trackId);
      notifier.push(
        UndoAction(
          message: playNext ? l10n.queueNextDone : l10n.queueAppendDone,
          revert: () async {
            final undone = await engine.undoQueueEdit(result.entryId);
            if (undone == null) {
              notifier.pushMessage(l10n.queueUndoUnavailable);
            }
          },
        ),
      );
      if (mounted) setState(() => _showFeedback = true);
    } catch (_) {
      notifier.pushMessage(l10n.queueEditFailed);
      if (mounted) setState(() => _showFeedback = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

String _availabilityReason(AppLocalizations l10n, String availability) => switch (availability) {
  'offline' => l10n.availabilityOffline,
  'revoked' => l10n.availabilityRevoked,
  'removed' => l10n.availabilityRemoved,
  'pending' => l10n.availabilityPending,
  _ => l10n.availabilityOffline,
};

double _sheetMaxHeight(MediaQueryData media) {
  final available = media.size.height - media.viewInsets.bottom - media.padding.top;
  final height = available * 0.9;
  return height < 240 ? 240 : height;
}
