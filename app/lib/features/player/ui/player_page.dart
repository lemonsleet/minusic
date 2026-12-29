import 'dart:async';
import 'dart:math' as math;

// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/ui/player_disc_flight.dart';
import 'package:minusic/features/player/ui/player_providers.dart';
import 'package:minusic/features/player/ui/vinyl_disc.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/app_bottom_sheet.dart';
import 'package:minusic/shared/widgets/track_tile.dart';

const playerModeKey = Key('player-mode');
const playerFavoriteKey = Key('player-favorite');
const playerMoreKey = Key('player-more');
const playerTimeRowKey = Key('player-times');
const playerFeedbackKey = Key('player-feedback');
const playerTitleKey = Key('player-song-title');
const playerSourceKey = Key('player-source');
const playerPreviousKey = Key('player-previous');
const playerPlayKey = Key('player-play');
const playerNextKey = Key('player-next');
const playerQueueKey = Key('player-queue');
const playerQueueSheetKey = Key('player-queue-sheet');
const playerArtistKey = Key('player-song-artist');

class PlayerPage extends ConsumerStatefulWidget {
  const PlayerPage({super.key});

  @override
  ConsumerState<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends ConsumerState<PlayerPage> {
  final _discKey = GlobalKey();
  double? _dragPosition;
  String? _dragEntryId;
  Future<void> _armChain = Future.value();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final state = ref.watch(playerUiControllerProvider);
    final discFlight = ref.watch(playerDiscFlightProvider);
    final hideDiscForFlight = discFlight.active;
    final baseTrack = state.track;
    final liveTrack = baseTrack == null ? null : ref.watch(liveTrackProvider(baseTrack.id)).value;
    final track = liveTrack ?? baseTrack;
    final durationMs = state.snapshot.durationMs;
    final positionMs = (_dragPosition ?? state.snapshot.positionMs.toDouble()).clamp(
      0.0,
      math.max(1, durationMs).toDouble(),
    );
    final previewPositionMs = positionMs.round();
    final isPlaying = state.snapshot.status == PlaybackStatus.playing;
    final progressLabel = l10n.progressLabel(
      _formatTime(previewPositionMs),
      _formatTime(durationMs),
    );
    if (hideDiscForFlight) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final box = _discKey.currentContext?.findRenderObject() as RenderBox?;
        if (box != null && box.hasSize) {
          ref
              .read(playerDiscFlightProvider.notifier)
              .updateDestination(box.localToGlobal(Offset.zero) & box.size);
        }
      });
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.48, 1],
          colors: [
            Color.lerp(colors.background, colors.accentSoft, 0.58)!,
            Color.lerp(colors.background, colors.accentSoft, 0.18)!,
            colors.background,
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    22,
                    10,
                    22,
                    122 + MediaQuery.viewPaddingOf(context).bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _PlayerHeader(
                        l10n: l10n,
                        origin: ref.watch(playbackOriginProvider),
                        onMore: track == null ? null : () => _showMore(context, l10n, track.id),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: KeyedSubtree(
                          key: _discKey,
                          child: IgnorePointer(
                            ignoring: hideDiscForFlight,
                            child: ExcludeSemantics(
                              excluding: hideDiscForFlight,
                              child: Opacity(
                                opacity: hideDiscForFlight ? 0 : 1,
                                child: VinylDisc(
                                  size: _discSize(context, constraints),
                                  playing: isPlaying,
                                  artworkPath: track?.artworkRef,
                                  semanticsLabel: track == null
                                      ? l10n.openPlayerEmpty
                                      : (isPlaying
                                            ? l10n.pauseTrack(track.title)
                                            : l10n.playTrack(track.title)),
                                  onTap: track == null
                                      ? null
                                      : () => ref
                                            .read(playerUiControllerProvider.notifier)
                                            .togglePlay(),
                                  progress: durationMs == 0
                                      ? 0
                                      : (positionMs / durationMs).clamp(0.0, 1.0).toDouble(),
                                  onArmDragStart: () {
                                    // Generation is recorded at drag
                                    // start, even for a whole drag
                                    // outside the disc.
                                    _dragEntryId = state.snapshot.currentEntryId;
                                  },
                                  onArmCancel: () {
                                    _dragEntryId = null;
                                    if (_dragPosition != null) {
                                      setState(() => _dragPosition = null);
                                    }
                                  },
                                  onArmPreview: (ratio) {
                                    if (_dragEntryId != null &&
                                        _dragEntryId != state.snapshot.currentEntryId) {
                                      return;
                                    }
                                    // While loading, the ratio belongs
                                    // to the outgoing track; do not
                                    // preview it against its duration.
                                    final loading = state.snapshot.status == PlaybackStatus.loading;
                                    setState(
                                      () => _dragPosition = ratio == null || loading
                                          ? null
                                          : ratio * durationMs,
                                    );
                                  },
                                  onArmRelease: track == null
                                      ? null
                                      : (ratio) => _onArmRelease(ratio),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(width: 48),
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  track?.title ?? l10n.openPlayerEmpty,
                                  key: playerTitleKey,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: colors.text,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w400,
                                    height: 1.35,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  track == null
                                      ? ''
                                      : [
                                          track.artistName.trim().isEmpty
                                              ? l10n.unknownArtist
                                              : track.artistName,
                                          if ((track.albumName ?? '').trim().isNotEmpty)
                                            track.albumName!.trim(),
                                        ].join(' · '),
                                  key: playerArtistKey,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: colors.muted,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w400,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _PlayerIconButton(
                            key: playerFavoriteKey,
                            icon: state.isFavorite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            label: state.isFavorite
                                ? l10n.favoriteStateOn(track?.title ?? '')
                                : l10n.favoriteStateOff(track?.title ?? ''),
                            selected: state.isFavorite,
                            favorite: true,
                            onTap: track == null
                                ? null
                                : () => ref
                                      .read(playerUiControllerProvider.notifier)
                                      .toggleFavorite(),
                          ),
                        ],
                      ),
                      if (state.actionFeedback != null) ...[
                        const SizedBox(height: 10),
                        Semantics(
                          key: playerFeedbackKey,
                          liveRegion: true,
                          child: _InlineFeedback(
                            text: _feedbackText(l10n, state, title: track?.title ?? ''),
                            actionLabel: state.canUndo ? l10n.undo : null,
                            onAction: state.canUndo
                                ? () => ref.read(playerUiControllerProvider.notifier).undo()
                                : null,
                          ),
                        ),
                      ],
                      if (state.snapshot.error != null ||
                          state.snapshot.status == PlaybackStatus.deviceLost) ...[
                        const SizedBox(height: 10),
                        Semantics(
                          liveRegion: true,
                          child: _InlineFeedback(
                            text: state.snapshot.status == PlaybackStatus.deviceLost
                                ? l10n.deviceLost
                                : l10n.playbackFailed,
                            actionLabel: state.snapshot.status == PlaybackStatus.deviceLost
                                ? l10n.resume
                                : l10n.retry,
                            onAction: state.snapshot.status == PlaybackStatus.deviceLost
                                ? () => ref.read(playerUiControllerProvider.notifier).togglePlay()
                                : () => ref.read(playerUiControllerProvider.notifier).retry(),
                          ),
                        ),
                      ],
                      if (state.snapshot.notificationDenied)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(
                            l10n.notificationDenied,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: colors.muted, fontSize: 12),
                          ),
                        ),
                      const Spacer(),
                      const SizedBox(height: 24),
                      Semantics(
                        label: progressLabel,
                        child: SliderTheme(
                          data: SliderThemeData(
                            trackHeight: 3.5,
                            activeTrackColor: colors.accent,
                            inactiveTrackColor: colors.line,
                            overlayColor: colors.accent.withValues(alpha: 0.12),
                            thumbShape: _ProgressThumbShape(
                              accent: colors.accent,
                              fill: colors.surface,
                            ),
                            overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
                            trackShape: const RoundedRectSliderTrackShape(),
                          ),
                          child: Slider(
                            value: durationMs == 0 ? 0 : positionMs,
                            max: math.max(1, durationMs).toDouble(),
                            onChanged: durationMs == 0
                                ? null
                                : (value) => setState(() => _dragPosition = value),
                            onChangeEnd: durationMs == 0
                                ? null
                                : (value) async {
                                    try {
                                      await ref
                                          .read(playerUiControllerProvider.notifier)
                                          .seek(value.round());
                                    } finally {
                                      if (mounted) setState(() => _dragPosition = null);
                                    }
                                  },
                          ),
                        ),
                      ),
                      SizedBox(
                        key: playerTimeRowKey,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _formatTime(previewPositionMs),
                              style: TextStyle(
                                color: colors.muted,
                                fontSize: 12,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                            Text(
                              _formatTime(durationMs),
                              style: TextStyle(
                                color: colors.muted,
                                fontSize: 12,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _PlayerIconButton(
                            key: playerModeKey,
                            icon: _modeIcon(state.snapshot.mode),
                            label: l10n.playbackMode(_modeLabel(l10n, state.snapshot.mode)),
                            selected: state.snapshot.mode != PlaybackMode.sequence,
                            badge: state.snapshot.mode == PlaybackMode.one ? '1' : null,
                            onTap: () => ref.read(playerUiControllerProvider.notifier).cycleMode(),
                          ),
                          _PlayerIconButton(
                            key: playerPreviousKey,
                            icon: Icons.skip_previous_rounded,
                            label: l10n.previousTrack,
                            onTap: track == null
                                ? null
                                : () => ref.read(playerUiControllerProvider.notifier).previous(),
                          ),
                          _PlayerPlayButton(
                            key: playerPlayKey,
                            isPlaying: isPlaying,
                            label: track == null
                                ? l10n.openPlayerEmpty
                                : (isPlaying
                                      ? l10n.pauseTrack(track.title)
                                      : l10n.playTrack(track.title)),
                            onTap: track == null
                                ? null
                                : () => ref.read(playerUiControllerProvider.notifier).togglePlay(),
                          ),
                          _PlayerIconButton(
                            key: playerNextKey,
                            icon: Icons.skip_next_rounded,
                            label: l10n.nextTrack,
                            onTap: track == null
                                ? null
                                : () => ref.read(playerUiControllerProvider.notifier).next(),
                          ),
                          _PlayerIconButton(
                            key: playerQueueKey,
                            icon: Icons.queue_music_rounded,
                            label: l10n.currentPlaylist,
                            onTap: track == null ? null : () => _showQueue(context),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Disc diameter: min(80% width, 324dp) per design; on short screens
  /// or at large text scales it shrinks so the five-key row still fits.
  double _discSize(BuildContext context, BoxConstraints constraints) {
    final byWidth = math.min(constraints.maxWidth * 0.80, 324.0);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    if (constraints.maxWidth <= 480 && textScale <= 1.3) return byWidth;
    return math.min(byWidth, math.max(168.0, constraints.maxHeight - 560));
  }

  /// Tonearm dropped on the disc: seek to the needle position and play.
  /// Dragged back out: pause. Releases are serialized and read live
  /// state at execution time, using explicit idempotent play/pause, so
  /// fast drag-in/drag-out cannot invert and a track change mid-drag
  /// never receives the old track's ratio.
  void _onArmRelease(double? ratio) {
    final dragEntryId = _dragEntryId;
    _dragEntryId = null;
    _armChain = _armChain.then((_) async {
      final controller = ref.read(playerUiControllerProvider.notifier);
      try {
        final live = ref.read(playerUiControllerProvider).snapshot;
        // No generation (no track at drag start) or the track
        // changed mid-drag: never pause/seek the new track.
        if (dragEntryId == null || live.currentEntryId != dragEntryId) return;
        if (live.status == PlaybackStatus.loading) {
          // Release during loading only arms explicit play/pause
          // for the incoming track; the old ratio must not seek it.
          if (ratio == null) {
            await controller.pauseExplicit();
          } else {
            await controller.playExplicit();
          }
        } else if (ratio == null) {
          await controller.pauseExplicit();
        } else {
          if (live.durationMs > 0) {
            await controller.seek((ratio * live.durationMs).round());
          }
          await controller.playExplicit();
        }
      } finally {
        if (mounted) setState(() => _dragPosition = null);
      }
    });
    unawaited(_armChain);
  }

  Future<void> _showQueue(BuildContext context) =>
      showAppBottomSheet<void>(context: context, builder: (_) => const _QueueSheet());

  String _feedbackText(AppLocalizations l10n, PlayerUiState state, {required String title}) {
    return switch (state.actionFeedback!) {
      PlayerActionFeedback.favorited => l10n.favorited(title),
      PlayerActionFeedback.unfavorited => l10n.unfavorited(title),
      PlayerActionFeedback.undone => l10n.undone,
      PlayerActionFeedback.playlistAdded => l10n.addedToPlaylist(state.feedbackPlaylistName ?? ''),
    };
  }

  String _modeLabel(AppLocalizations l10n, PlaybackMode mode) => switch (mode) {
    PlaybackMode.sequence => l10n.modeSequence,
    PlaybackMode.shuffle => l10n.modeShuffle,
    PlaybackMode.list => l10n.modeList,
    PlaybackMode.one => l10n.modeOne,
  };

  IconData _modeIcon(PlaybackMode mode) => switch (mode) {
    PlaybackMode.sequence => Icons.format_list_bulleted_rounded,
    PlaybackMode.shuffle => Icons.shuffle_rounded,
    PlaybackMode.list => Icons.repeat_rounded,
    PlaybackMode.one => Icons.repeat_one_rounded,
  };

  Future<void> _showMore(BuildContext context, AppLocalizations l10n, String trackId) async {
    final action = await showAppBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SheetTitleRow(title: l10n.moreTrackActions),
              AppSheetActionRow(
                icon: Icons.playlist_add_rounded,
                label: l10n.addToPlaylist,
                onTap: () => Navigator.of(sheetContext).pop('playlist'),
              ),
              AppSheetActionRow(
                icon: Icons.edit_note_rounded,
                label: l10n.editTrack,
                accent: true,
                onTap: () => Navigator.of(sheetContext).pop('edit'),
              ),
              AppSheetActionRow(
                icon: Icons.info_outline_rounded,
                label: l10n.trackInfo,
                onTap: () => Navigator.of(sheetContext).pop('info'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted || action == null) return;
    if (action == 'playlist') {
      await _showPlaylistPicker(context);
      return;
    }
    final current = GoRouterState.of(context).uri.path;
    final prefix = current.startsWith('/mine') ? '/mine' : '/library';
    if (action == 'edit') {
      await context.push('$prefix/tracks/$trackId/edit');
    } else if (action == 'info') {
      await context.push('$prefix/tracks/$trackId');
    }
  }

  Future<void> _showPlaylistPicker(BuildContext context) =>
      showAppBottomSheet<void>(context: context, builder: (_) => const _PlaylistPicker());
}

class _PlayerHeader extends StatelessWidget {
  const _PlayerHeader({required this.l10n, required this.origin, required this.onMore});
  final AppLocalizations l10n;
  final PlaybackOrigin origin;
  final VoidCallback? onMore;

  String get _sourceName => switch (origin) {
    PlaybackOrigin.library => l10n.sourceMyLibrary,
    PlaybackOrigin.favorites => l10n.favoritesTitle,
    PlaybackOrigin.recent => l10n.recentTitle,
    PlaybackOrigin.playlist => l10n.playlistsTitle,
    PlaybackOrigin.search => l10n.sourceSearchResults,
    PlaybackOrigin.album => l10n.albumsTitle,
    PlaybackOrigin.artist => l10n.artistsTitle,
  };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          _PlayerIconButton(
            icon: Icons.chevron_left_rounded,
            label: l10n.back,
            onTap: () => Navigator.maybePop(context),
          ),
          Expanded(
            child: Column(
              key: playerSourceKey,
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  l10n.playingFrom,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.muted, fontSize: 12, height: 1.45),
                ),
                Text(
                  _sourceName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          _PlayerIconButton(
            key: playerMoreKey,
            icon: Icons.more_horiz_rounded,
            label: l10n.moreTrackActions,
            onTap: onMore,
          ),
        ],
      ),
    );
  }
}

class _SheetTitleRow extends StatelessWidget {
  const _SheetTitleRow({required this.title});
  final String title;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 0, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: colors.text, fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(Icons.close, color: colors.muted),
            tooltip: l10n.close,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          ),
        ],
      ),
    );
  }
}

String _formatTime(int? milliseconds) {
  if (milliseconds == null || milliseconds <= 0) return '--:--';
  final totalSeconds = milliseconds ~/ 1000;
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

class _PlayerIconButton extends StatelessWidget {
  const _PlayerIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.badge,
    this.favorite = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final String? badge;
  final bool favorite;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final enabled = onTap != null;
    final fg = !enabled
        ? colors.muted.withValues(alpha: 0.45)
        : favorite && selected
        ? const Color(0xFFD95F4B)
        : selected
        ? colors.accentFg
        : colors.text;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Tooltip(
          message: label,
          child: Material(
            color: selected ? colors.accentSoft : colors.surface.withValues(alpha: 0.86),
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: 48,
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(icon, color: fg, size: 23),
                    if (badge != null)
                      Positioned(
                        right: 6,
                        top: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: colors.accent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            badge!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onPrimary,
                              fontSize: 9,
                              height: 1.3,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 64dp solid accent play/pause button in the five-key control row; shares
/// the same playing state as the bottom-nav anchor button.
class _PlayerPlayButton extends StatelessWidget {
  const _PlayerPlayButton({
    super.key,
    required this.isPlaying,
    required this.label,
    required this.onTap,
  });

  final bool isPlaying;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Tooltip(
          message: label,
          child: Material(
            color: colors.accent.withValues(alpha: enabled ? 1 : 0.45),
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            elevation: 6,
            shadowColor: colors.accent.withValues(alpha: 0.32),
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: 64,
                height: 64,
                child: Icon(
                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: Theme.of(context).colorScheme.onPrimary,
                  size: 30,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Current-playlist bottom sheet: ~62% height, drag handle (from
/// AppBottomSheet), no top-right X, rows reuse the all-songs TrackTile
/// design, per-row remove, current track highlighted. Picking a row keeps
/// the sheet open and updates the highlight.
class _QueueSheet extends ConsumerStatefulWidget {
  const _QueueSheet();

  @override
  ConsumerState<_QueueSheet> createState() => _QueueSheetState();
}

class _QueueSheetState extends ConsumerState<_QueueSheet> {
  var _busy = false;

  Future<void> _pick(QueueEntry entry) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      // Highlight derives from the live snapshot, so it only moves when
      // the jump actually succeeds; a failed pick stays retryable.
      await ref.read(playerUiControllerProvider.notifier).playQueueEntry(entry);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(QueueEntry entry, int entryCount) async {
    if (_busy || entryCount <= 1) return;
    setState(() => _busy = true);
    try {
      await ref.read(playerUiControllerProvider.notifier).removeQueueEntry(entry);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final state = ref.watch(playerUiControllerProvider);
    final isPlaying = state.snapshot.status == PlaybackStatus.playing;
    // Live in-memory queue + live current entry id: natural track
    // changes, removals and duplicate tracks all highlight correctly.
    final queue = ref.read(playerUiControllerProvider.notifier).loadQueueEntries();
    final entries = queue.entries;
    final currentEntryId = state.snapshot.currentEntryId ?? queue.currentEntryId;
    return SafeArea(
      top: false,
      child: SizedBox(
        key: playerQueueSheetKey,
        height: MediaQuery.sizeOf(context).height * 0.62,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
              child: Text(
                l10n.currentPlaylistCount(entries.length),
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.text, fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 12),
                itemCount: entries.length,
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  final isCurrent = entry.entryId == currentEntryId;
                  final canRemove = entries.length > 1 && !_busy;
                  return Container(
                    color: isCurrent ? colors.accentSoft : Colors.transparent,
                    child: Row(
                      children: [
                        Expanded(
                          child: TrackTile(
                            data: TrackTileData(
                              trackId: entry.track.id,
                              title: entry.track.title,
                              artistName: [
                                entry.track.artistName,
                                if ((entry.track.albumName ?? '').trim().isNotEmpty)
                                  entry.track.albumName!.trim(),
                              ].join(' · '),
                              availability: entry.track.availability,
                              artworkRef: entry.track.artworkRef,
                              trailingText: _formatTime(entry.track.durationMs),
                            ),
                            isCurrent: isCurrent,
                            isPlaying: isPlaying,
                            onTap: _busy || isCurrent ? null : () => _pick(entry),
                          ),
                        ),
                        Semantics(
                          button: true,
                          enabled: canRemove,
                          label: l10n.removeFromQueue(entry.track.title),
                          onTap: canRemove ? () => _remove(entry, entries.length) : null,
                          child: ExcludeSemantics(
                            child: IconButton(
                              onPressed: canRemove ? () => _remove(entry, entries.length) : null,
                              icon: Icon(
                                Icons.close_rounded,
                                size: 20,
                                color: colors.muted.withValues(
                                  alpha: entries.length > 1 ? 1 : 0.35,
                                ),
                              ),
                              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineFeedback extends StatelessWidget {
  const _InlineFeedback({required this.text, this.actionLabel, this.onAction});
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.accentSoft.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.accent.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.text, fontSize: 12.5),
            ),
          ),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 40),
                foregroundColor: colors.accentFg,
              ),
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}

class _ProgressThumbShape extends SliderComponentShape {
  const _ProgressThumbShape({required this.accent, required this.fill});
  final Color accent;
  final Color fill;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(20, 20);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    canvas.drawCircle(
      center + const Offset(0, 2),
      8,
      Paint()
        ..color = accent.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(center, 8, Paint()..color = accent);
    canvas.drawCircle(center, 5.2, Paint()..color = fill);
  }
}

class _PlaylistPicker extends ConsumerStatefulWidget {
  const _PlaylistPicker();

  @override
  ConsumerState<_PlaylistPicker> createState() => _PlaylistPickerState();
}

class _PlaylistPickerState extends ConsumerState<_PlaylistPicker> {
  final _name = TextEditingController();
  var _submitting = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final playlists = ref.watch(playlistsProvider);
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: media.size.height * 0.84),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SheetTitleRow(title: l10n.addToPlaylist),
              Flexible(
                child: playlists.when(
                  loading: () => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: LinearProgressIndicator(
                        color: colors.accent,
                        backgroundColor: colors.accentSoft,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  error: (_, _) => Padding(
                    padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
                    child: Row(
                      children: [
                        Expanded(child: Text(l10n.playlistLoadFailed)),
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: colors.accentFg,
                            minimumSize: const Size(48, 48),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: () => ref.invalidate(playlistsProvider),
                          child: Text(l10n.retry),
                        ),
                      ],
                    ),
                  ),
                  data: (items) => items.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
                          child: Text(l10n.noPlaylists, style: TextStyle(color: colors.muted)),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          padding: const EdgeInsets.only(bottom: 8),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final playlist = items[index];
                            return AppSheetActionRow(
                              icon: Icons.queue_music_rounded,
                              label: playlist.name,
                              subtitle: l10n.trackCount(playlist.itemCount),
                              enabled: !_submitting,
                              trailing: ExcludeSemantics(
                                child: Icon(Icons.add_rounded, size: 20, color: colors.accentFg),
                              ),
                              onTap: () => _addTo(playlist),
                            );
                          },
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.newPlaylist,
                      style: TextStyle(
                        color: colors.text,
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _name,
                      textInputAction: TextInputAction.done,
                      decoration: appInputDecoration(context: context, hintText: l10n.playlistName),
                      onSubmitted: (_) => _createAndAdd(),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _submitting ? null : _createAndAdd,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 50),
                        backgroundColor: colors.accent,
                        foregroundColor: Theme.of(context).colorScheme.onPrimary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Text(l10n.create),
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

  Future<void> _addTo(PlaylistSummary playlist) async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(playerUiControllerProvider.notifier).addToPlaylist(playlist.id, playlist.name);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) setState(() => _error = AppLocalizations.of(context)!.playlistLoadFailed);
    } finally {
      if (mounted && _submitting) setState(() => _submitting = false);
    }
  }

  Future<void> _createAndAdd() async {
    final name = _name.text.trim();
    if (name.isEmpty || _submitting) return;
    setState(() => _submitting = true);
    try {
      final id = await ref.read(playlistRepositoryProvider).createPlaylist(name);
      await ref.read(playerUiControllerProvider.notifier).addToPlaylist(id, name);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() => _error = AppLocalizations.of(context)!.playlistLoadFailed);
      }
    } finally {
      if (mounted && _submitting) setState(() => _submitting = false);
    }
  }
}
