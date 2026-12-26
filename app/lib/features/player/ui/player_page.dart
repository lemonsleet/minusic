import 'dart:io';
import 'dart:math' as math;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/ui/player_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';
import 'package:minusic/shared/widgets/playlist_picker_panel.dart';

const playerModeKey = Key('player-mode');
const playerFavoriteKey = Key('player-favorite');
const playerAddToPlaylistKey = Key('player-add-to-playlist');
const playerTrackInfoKey = Key('player-track-info');
const playerTimeRowKey = Key('player-times');
const playerFeedbackKey = Key('player-feedback');

class PlayerPage extends ConsumerStatefulWidget {
  const PlayerPage({super.key});

  @override
  ConsumerState<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends ConsumerState<PlayerPage> {
  double? _dragPosition;
  var _showPlaylistPanel = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final state = ref.watch(playerUiControllerProvider);
    final track = state.track;
    final durationMs = state.snapshot.durationMs;
    final positionMs = (_dragPosition ?? state.snapshot.positionMs.toDouble()).clamp(
      0.0,
      math.max(1, durationMs).toDouble(),
    );
    final previewPositionMs = positionMs.round();
    final coverSize = math.max(
      96.0,
      math.min(
        280.0,
        math.min(MediaQuery.sizeOf(context).width - 36, MediaQuery.sizeOf(context).height - 476),
      ),
    );
    final progressLabel = l10n.progressLabel(
      _formatTime(previewPositionMs),
      _formatTime(durationMs),
    );

    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  18,
                  12,
                  18,
                  158 + MediaQuery.viewPaddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.maybePop(context),
                          icon: const Icon(Icons.chevron_left),
                          tooltip: l10n.close,
                        ),
                        Expanded(
                          child: Text(
                            l10n.nowPlaying,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: coverSize,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 280),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: _PlayerCover(artworkPath: track?.artworkRef),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      track?.title ?? l10n.openPlayerEmpty,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _subtitle(l10n, track),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.muted, fontSize: 12),
                    ),
                    if (state.actionFeedback != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Semantics(
                          key: playerFeedbackKey,
                          liveRegion: true,
                          child: _InlineFeedback(
                            text: _feedbackText(l10n, state),
                            actionLabel: state.canUndo ? l10n.undo : null,
                            onAction: state.canUndo
                                ? () => ref.read(playerUiControllerProvider.notifier).undo()
                                : null,
                          ),
                        ),
                      ),
                    if (state.snapshot.error != null ||
                        state.snapshot.status == PlaybackStatus.deviceLost)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Semantics(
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
                      ),
                    if (state.snapshot.notificationDenied)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          l10n.notificationDenied,
                          style: TextStyle(color: colors.muted, fontSize: 12),
                        ),
                      ),
                    const Padding(padding: EdgeInsets.only(top: 10), child: UndoFeedback()),
                    const SizedBox(height: 28),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _PlayerIconButton(
                          key: playerModeKey,
                          icon: _modeIcon(state.snapshot.mode),
                          label: l10n.playbackMode(_modeLabel(l10n, state.snapshot.mode)),
                          selected: state.snapshot.mode != PlaybackMode.sequence,
                          onTap: () => ref.read(playerUiControllerProvider.notifier).cycleMode(),
                        ),
                        Row(
                          children: [
                            _PlayerIconButton(
                              key: playerFavoriteKey,
                              icon: state.isFavorite ? Icons.favorite : Icons.favorite_border,
                              label: state.isFavorite
                                  ? l10n.favoriteStateOn(track?.title ?? '')
                                  : l10n.favoriteStateOff(track?.title ?? ''),
                              selected: state.isFavorite,
                              onTap: () =>
                                  ref.read(playerUiControllerProvider.notifier).toggleFavorite(),
                            ),
                            _PlayerIconButton(
                              key: playerAddToPlaylistKey,
                              icon: Icons.playlist_add,
                              label: l10n.addToPlaylist,
                              selected: _showPlaylistPanel,
                              onTap: track == null
                                  ? null
                                  : () => setState(() => _showPlaylistPanel = !_showPlaylistPanel),
                            ),
                            _PlayerIconButton(
                              key: playerTrackInfoKey,
                              icon: Icons.info_outline,
                              label: l10n.trackInfo,
                              onTap: track == null
                                  ? null
                                  : () {
                                      final current = GoRouterState.of(context).uri.path;
                                      final prefix = current.startsWith('/mine')
                                          ? '/mine'
                                          : '/library';
                                      context.push('$prefix/tracks/${track.id}');
                                    },
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (_showPlaylistPanel && track != null)
                      PlaylistPickerPanel(
                        trackIds: [track.id],
                        onDone: () => setState(() => _showPlaylistPanel = false),
                      ),
                    const SizedBox(height: 8),
                    Semantics(
                      label: progressLabel,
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
                    SizedBox(
                      key: playerTimeRowKey,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatTime(previewPositionMs),
                            style: TextStyle(color: colors.muted, fontSize: 11),
                          ),
                          Text(
                            _formatTime(durationMs),
                            style: TextStyle(color: colors.muted, fontSize: 11),
                          ),
                        ],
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

  String _subtitle(AppLocalizations l10n, dynamic track) {
    final artist = track?.artistName as String? ?? l10n.unknownArtist;
    final genres = (track?.genres as List<String>?) ?? const <String>[];
    return genres.isEmpty ? artist : '$artist · ${genres.join('、')}';
  }

  String _feedbackText(AppLocalizations l10n, PlayerUiState state) {
    final title = state.track?.title ?? '';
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
    PlaybackMode.sequence => Icons.format_list_bulleted,
    PlaybackMode.shuffle => Icons.shuffle,
    PlaybackMode.list => Icons.repeat,
    PlaybackMode.one => Icons.repeat_one,
  };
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
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: SizedBox(
        width: 48,
        height: 48,
        child: IconButton(
          onPressed: onTap,
          icon: Icon(icon, color: selected ? colors.accent : colors.muted),
          tooltip: label,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FBFB),
        border: Border.all(color: const Color(0xFFD8E3E6)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(text, style: const TextStyle(color: Color(0xFF47616A), fontSize: 12)),
          ),
          if (actionLabel != null) TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}

class _PlayerCover extends ConsumerStatefulWidget {
  const _PlayerCover({this.artworkPath});

  final String? artworkPath;

  @override
  ConsumerState<_PlayerCover> createState() => _PlayerCoverState();
}

class _PlayerCoverState extends ConsumerState<_PlayerCover>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _sync();
    } else {
      _controller.stop();
    }
  }

  void _sync() {
    final state = ref.read(playerUiControllerProvider);
    final playing = state.track != null && state.snapshot.status == PlaybackStatus.playing;
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (playing && !reduced) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    _sync();
    final colors = Theme.of(context).extension<AppColors>()!;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: colors.surface, width: 10),
        boxShadow: const [
          BoxShadow(color: Color(0x21192B33), blurRadius: 22, offset: Offset(0, 8)),
        ],
      ),
      child: ClipOval(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) =>
              Transform.rotate(angle: _controller.value * math.pi * 2, child: child),
          child: widget.artworkPath == null
              ? ColoredBox(color: colors.vinyl, child: const SizedBox.expand())
              : Image.file(
                  File(widget.artworkPath!),
                  fit: BoxFit.cover,
                  cacheWidth: 560,
                  cacheHeight: 560,
                  errorBuilder: (context, error, stackTrace) =>
                      ColoredBox(color: colors.vinyl, child: const SizedBox.expand()),
                ),
        ),
      ),
    );
  }
}
