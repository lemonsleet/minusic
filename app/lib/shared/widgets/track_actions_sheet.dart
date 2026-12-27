// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/overlay/overlay_providers.dart';
import 'package:minusic/shared/widgets/genre_picker_sheet.dart';
import 'package:minusic/shared/widgets/playlist_picker_sheet.dart';
import 'package:minusic/shared/widgets/track_tile.dart';

/// Song action sheet per prototype sheet('song') and DESIGN.md §6 歌曲行/共用表面:
/// 收藏 / 下一首播放 / 添加到队列 toggle in place (checked semantics, check icon
/// and inline status, menu stays open, tap again cancels). Never pops Toast or
/// shows an undo banner. 加入歌单 / 手动分类 / 选择歌曲 / 歌曲信息 navigate out.
Future<void> showTrackActionsSheet(
  BuildContext context, {
  required TrackTileData data,
  required TrackListParams params,
  VoidCallback? onSelect,
}) async {
  final followUp = await showModalBottomSheet<_TrackAction>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: false,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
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
    case _TrackAction.info:
      final current = GoRouterState.of(context).uri.path;
      final prefix = current.startsWith('/mine') ? '/mine' : '/library';
      await context.push('$prefix/tracks/${data.trackId}');
  }
}

enum _TrackAction { select, playlist, genres, info }

const Key menuFavoriteKey = Key('track-menu-favorite');
const Key menuPlayNextKey = Key('track-menu-play-next');
const Key menuQueueAddKey = Key('track-menu-queue-add');

class _TrackActionsSheet extends ConsumerStatefulWidget {
  const _TrackActionsSheet({required this.data, this.onSelect});

  final TrackTileData data;
  final VoidCallback? onSelect;

  @override
  ConsumerState<_TrackActionsSheet> createState() => _TrackActionsSheetState();
}

class _TrackActionsSheetState extends ConsumerState<_TrackActionsSheet> {
  var _busy = false;
  String? _playNextEntryId;
  String? _queueAddEntryId;
  String? _queueError;

  bool get _playNextOn => _playNextEntryId != null;
  bool get _queueAddOn => _queueAddEntryId != null;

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
                padding: const EdgeInsets.fromLTRB(18, 14, 6, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        data.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.text,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
                      iconSize: 20,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                      color: colors.muted,
                      tooltip: l10n.close,
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                  // ignore: use_null_aware_elements
                  children: [
                    _optionRow(
                      key: menuFavoriteKey,
                      label: isFavorite ? l10n.unfavoriteLabel : l10n.favoriteLabel,
                      active: isFavorite,
                      icon: isFavorite ? Icons.favorite : Icons.favorite_border,
                      iconColor: isFavorite ? colors.accent : colors.text,
                      onTap: () => _toggleFavorite(isFavorite),
                    ),
                    _optionRow(
                      key: menuPlayNextKey,
                      label: l10n.playNextTrack,
                      statusText: _playNextOn ? l10n.queueNextSetShort : null,
                      icon: Icons.chevron_right,
                      accentTrailing: true,
                      active: _playNextOn,
                      subtitleText: _queueError != null && !_playNextOn ? _queueError : reason,
                      onTap: playable ? _togglePlayNext : null,
                    ),
                    _optionRow(
                      key: menuQueueAddKey,
                      label: l10n.addToQueue,
                      statusText: _queueAddOn ? l10n.queueAddedShort : null,
                      icon: Icons.add,
                      accentTrailing: true,
                      active: _queueAddOn,
                      subtitleText: _queueError != null && !_queueAddOn ? _queueError : reason,
                      onTap: playable ? _toggleQueueAdd : null,
                    ),
                    _optionRow(
                      icon: Icons.playlist_add,
                      label: l10n.addToPlaylist,
                      onTap: () => Navigator.of(context).pop(_TrackAction.playlist),
                    ),
                    _optionRow(
                      icon: Icons.list,
                      label: l10n.genresPanelTitle,
                      onTap: () => Navigator.of(context).pop(_TrackAction.genres),
                    ),
                    if (widget.onSelect != null)
                      _optionRow(
                        icon: Icons.check,
                        label: l10n.selectSongLabel,
                        onTap: () => Navigator.of(context).pop(_TrackAction.select),
                      ),
                    _optionRow(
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

  Widget _optionRow({
    Key? key,
    required String label,
    String? statusText,
    String? subtitleText,
    required IconData icon,
    Color? iconColor,
    bool accentTrailing = false,
    bool isToggle = false,
    bool active = false,
    VoidCallback? onTap,
  }) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final enabled = onTap != null && !_busy;
    final effectiveIcon = accentTrailing && active ? Icons.check : icon;
    final trailingColor =
        iconColor ?? (accentTrailing ? colors.accent : (enabled ? colors.text : colors.muted));
    final semanticLabel = [label, ?statusText, ?subtitleText].join('，');

    return Semantics(
      key: key,
      button: true,
      enabled: enabled,
      checked: isToggle ? active : null,
      label: semanticLabel,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: ExcludeSemantics(
            child: Container(
              constraints: const BoxConstraints(minHeight: 50),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: colors.line)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: colors.text, fontSize: 14),
                              ),
                            ),
                            if (statusText != null) ...[
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  statusText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: colors.muted, fontSize: 12),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (subtitleText != null && subtitleText.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              subtitleText,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: colors.muted, fontSize: 12),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Icon(effectiveIcon, size: 20, color: trailingColor),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggleFavorite(bool isFavorite) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    final repository = ref.read(favoriteRepositoryProvider);
    setState(() => _busy = true);
    try {
      await repository.setFavorite(widget.data.trackId, !isFavorite);
    } catch (_) {
      ref
          .read(importantAlertProvider.notifier)
          .show(ImportantAlertData(dedupKey: 'track-favorite-failed', title: l10n.favoriteFailed));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _togglePlayNext() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _queueError = null;
    });
    try {
      final engine = await ref.read(playbackEngineProvider.future);
      final existing = _playNextEntryId;
      if (existing != null) {
        final undone = await engine.undoQueueEdit(existing);
        if (!mounted) return;
        if (undone != null) {
          setState(() => _playNextEntryId = null);
        } else {
          setState(() => _queueError = l10n.queueUndoUnavailable);
        }
      } else {
        final result = await engine.queueNext(widget.data.trackId);
        if (!mounted) return;
        setState(() => _playNextEntryId = result.entryId);
      }
    } catch (_) {
      if (mounted) setState(() => _queueError = l10n.queueEditFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleQueueAdd() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _queueError = null;
    });
    try {
      final engine = await ref.read(playbackEngineProvider.future);
      final existing = _queueAddEntryId;
      if (existing != null) {
        final undone = await engine.undoQueueEdit(existing);
        if (!mounted) return;
        if (undone != null) {
          setState(() => _queueAddEntryId = null);
        } else {
          setState(() => _queueError = l10n.queueUndoUnavailable);
        }
      } else {
        final result = await engine.appendQueue(widget.data.trackId);
        if (!mounted) return;
        setState(() => _queueAddEntryId = result.entryId);
      }
    } catch (_) {
      if (mounted) setState(() => _queueError = l10n.queueEditFailed);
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
  final height = available * 0.85;
  return height < 240 ? 240 : height;
}
