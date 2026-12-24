import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/playlist_dao.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/ui/player_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';

const playerModeKey = Key('player-mode');
const playerFavoriteKey = Key('player-favorite');
const playerMoreKey = Key('player-more');
const playerTimeRowKey = Key('player-times');
const playerFeedbackKey = Key('player-feedback');

class PlayerPage extends ConsumerStatefulWidget {
  const PlayerPage({super.key});

  @override
  ConsumerState<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends ConsumerState<PlayerPage> {
  double? _dragPosition;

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
        math.min(MediaQuery.sizeOf(context).width - 36, MediaQuery.sizeOf(context).height - 436),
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
                  138 + MediaQuery.viewPaddingOf(context).bottom,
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
                            style: Theme.of(
                              context,
                            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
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
                      style: Theme.of(
                        context,
                      ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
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
                              key: playerMoreKey,
                              icon: Icons.more_horiz,
                              label: l10n.moreTrackActions,
                              onTap: track == null
                                  ? null
                                  : () => _showMore(context, l10n, track.id),
                            ),
                          ],
                        ),
                      ],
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

  void _showMore(BuildContext context, AppLocalizations l10n, String trackId) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.moreTrackActions,
                      style: Theme.of(
                        context,
                      ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: l10n.close,
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.playlist_add),
              title: Text(l10n.addToPlaylist),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _showPlaylistPicker(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(l10n.trackInfo),
              onTap: () {
                Navigator.of(sheetContext).pop();
                final current = GoRouterState.of(context).uri.path;
                final prefix = current.startsWith('/mine') ? '/mine' : '/library';
                context.push('$prefix/tracks/$trackId');
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showPlaylistPicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => const _PlaylistPicker(),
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
    final hasTrack = ref.read(playerUiControllerProvider).track != null;
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (hasTrack && !reduced) {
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

class _PlaylistPicker extends ConsumerStatefulWidget {
  const _PlaylistPicker();

  @override
  ConsumerState<_PlaylistPicker> createState() => _PlaylistPickerState();
}

class _PlaylistPickerState extends ConsumerState<_PlaylistPicker> {
  final _name = TextEditingController();
  var _submitting = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final playlists = ref.watch(playlistsProvider);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.addToPlaylist,
                      style: Theme.of(
                        context,
                      ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: l10n.close,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              playlists.when(
                loading: () => const LinearProgressIndicator(),
                error: (error, stackTrace) => Row(
                  children: [
                    Expanded(child: Text(l10n.playlistLoadFailed)),
                    TextButton(
                      onPressed: () => ref.invalidate(playlistsProvider),
                      child: Text(l10n.retry),
                    ),
                  ],
                ),
                data: (items) => items.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(l10n.noPlaylists),
                      )
                    : ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 260),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final playlist = items[index];
                            return ListTile(
                              title: Text(playlist.name),
                              trailing: Text('${playlist.itemCount}'),
                              onTap: () => _addTo(playlist),
                            );
                          },
                        ),
                      ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _name,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: l10n.playlistName,
                  border: const OutlineInputBorder(),
                ),
                onSubmitted: (_) => _createAndAdd(),
              ),
              const SizedBox(height: 8),
              FilledButton(onPressed: _submitting ? null : _createAndAdd, child: Text(l10n.create)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addTo(PlaylistSummary playlist) async {
    await ref.read(playerUiControllerProvider.notifier).addToPlaylist(playlist.id, playlist.name);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _createAndAdd() async {
    final name = _name.text.trim();
    if (name.isEmpty || _submitting) return;
    setState(() => _submitting = true);
    try {
      final id = await ref.read(playlistRepositoryProvider).createPlaylist(name);
      await ref.read(playerUiControllerProvider.notifier).addToPlaylist(id, name);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}
