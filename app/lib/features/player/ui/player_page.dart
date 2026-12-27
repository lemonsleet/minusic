import 'dart:math' as math;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/ui/player_providers.dart';
import 'package:minusic/features/player/ui/vinyl_turntable.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/overlay/overlay_providers.dart';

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
  bool _lastNotificationDenied = false;
  ProviderSubscription<(String?, bool, bool)>? _alertSub;
  late AppLocalizations _l10n;

  @override
  void dispose() {
    _alertSub?.close();
    super.dispose();
  }

  void _handleAlertState((String?, bool, bool) next) {
    final err = next.$1;
    final lost = next.$2;
    final notifDenied = next.$3;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final l10n = _l10n;
      final alerts = ref.read(importantAlertProvider.notifier);
      if (lost) {
        alerts.resolve('player-playback-error');
        alerts.show(
          ImportantAlertData(
            dedupKey: 'player-device-lost',
            title: l10n.deviceLost,
            actionLabel: l10n.resume,
            keepOpenOnAction: true,
            onAction: () => ref.read(playerUiControllerProvider.notifier).togglePlay(),
          ),
        );
      } else if (err != null) {
        alerts.resolve('player-device-lost');
        alerts.show(
          ImportantAlertData(
            dedupKey: 'player-playback-error',
            title: l10n.playbackFailed,
            message: err,
            actionLabel: l10n.retry,
            keepOpenOnAction: true,
            onAction: () => ref.read(playerUiControllerProvider.notifier).retry(),
          ),
        );
      } else {
        alerts.resolve('player-playback-error');
        alerts.resolve('player-device-lost');
      }
      if (notifDenied && !_lastNotificationDenied) {
        alerts.show(
          ImportantAlertData(dedupKey: 'notification-denied', title: l10n.notificationDenied),
        );
      } else if (!notifDenied) {
        alerts.resolve('notification-denied');
      }
      _lastNotificationDenied = notifDenied;
    });
  }

  @override
  Widget build(BuildContext context) {
    _l10n = AppLocalizations.of(context)!;
    _alertSub ??= ref.listenManual<(String?, bool, bool)>(
      playerUiControllerProvider.select(
        (s) => (
          s.snapshot.error,
          s.snapshot.status == PlaybackStatus.deviceLost,
          s.snapshot.notificationDenied,
        ),
      ),
      (prev, next) => _handleAlertState(next),
      fireImmediately: true,
    );
    final l10n = _l10n;
    final colors = Theme.of(context).extension<AppColors>()!;
    final state = ref.watch(playerUiControllerProvider);
    final track = state.track;
    final durationMs = state.snapshot.durationMs;
    final positionMs = (_dragPosition ?? state.snapshot.positionMs.toDouble()).clamp(
      0.0,
      math.max(1, durationMs).toDouble(),
    );
    final previewPositionMs = positionMs.round();
    final progressLabel = l10n.progressLabel(
      _formatTime(previewPositionMs),
      _formatTime(durationMs),
    );
    final inset = MediaQuery.sizeOf(context).width < 375 ? 16.0 : 18.0;
    final isPlaying = state.snapshot.status == PlaybackStatus.playing;

    final noCover =
        track == null ||
        track.artistName.trim().isEmpty ||
        track.artworkRef == null ||
        track.artworkRef!.isEmpty;
    final artistText = noCover
        ? l10n.unknownArtist
        : (track.genres.isEmpty
              ? track.artistName
              : '${track.artistName} · ${track.genres.join(' / ')}');

    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            inset,
            0,
            inset,
            122 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: math.max(0, constraints.maxHeight - 122)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: IconButton(
                          constraints: const BoxConstraints.tightFor(width: 48, height: 48),
                          padding: EdgeInsets.zero,
                          onPressed: () => Navigator.maybePop(context),
                          icon: const Icon(Icons.chevron_left, size: 24),
                          color: colors.muted,
                          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          l10n.nowPlaying,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.text,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  track?.title ?? l10n.openPlayerEmpty,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 22,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  artistText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.muted, fontSize: 12, height: 1.5),
                ),
                const SizedBox(height: 12),
                Center(
                  child: VinylTurntable(
                    playing: isPlaying,
                    artworkPath: track?.artworkRef,
                    showCover: !noCover,
                  ),
                ),
                const SizedBox(height: 112),
                SizedBox(
                  height: 48,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _PlayerIconButton(
                        key: playerModeKey,
                        icon: _modeIcon(state.snapshot.mode),
                        label: l10n.playbackMode(_modeLabel(l10n, state.snapshot.mode)),
                        selected: state.snapshot.mode != PlaybackMode.sequence,
                        showSelectedDot: state.snapshot.mode != PlaybackMode.sequence,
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
                            onTap: track == null
                                ? null
                                : () => ref
                                      .read(playerUiControllerProvider.notifier)
                                      .toggleFavorite(),
                          ),
                          const SizedBox(width: 4),
                          _PlayerIconButton(
                            key: playerMoreKey,
                            icon: Icons.more_horiz,
                            label: l10n.moreTrackActions,
                            onTap: track == null ? null : () => _showMore(context, l10n, track.id),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 5,
                    activeTrackColor: colors.accent,
                    inactiveTrackColor: colors.line,
                    thumbColor: colors.accent,
                    overlayColor: colors.accent.withValues(alpha: 0.14),
                  ),
                  child: Semantics(
                    label: progressLabel,
                    child: SizedBox(
                      height: 48,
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
    );
  }

  String _modeLabel(AppLocalizations l10n, PlaybackMode mode) => switch (mode) {
    PlaybackMode.sequence => l10n.modeSequence,
    PlaybackMode.shuffle => l10n.modeShuffle,
    PlaybackMode.list => l10n.modeList,
    PlaybackMode.one => l10n.modeOne,
  };

  IconData _modeIcon(PlaybackMode mode) => switch (mode) {
    PlaybackMode.sequence => Icons.list,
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
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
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
    this.showSelectedDot = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final bool showSelectedDot;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: selected,
      label: label,
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: ExcludeSemantics(
            child: SizedBox(
              width: 48,
              height: 48,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(icon, size: 22, color: selected ? colors.accent : colors.muted),
                  if (showSelectedDot)
                    Positioned(
                      bottom: 3,
                      child: Container(
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(color: colors.accent, shape: BoxShape.circle),
                      ),
                    ),
                ],
              ),
            ),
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
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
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
    final l10n = AppLocalizations.of(context)!;
    await ref.read(playerUiControllerProvider.notifier).addToPlaylist(playlist.id, playlist.name);
    if (mounted) {
      Navigator.of(context).pop();
      ref.read(messageToastProvider.notifier).show(l10n.addedToPlaylist(playlist.name));
    }
  }

  Future<void> _createAndAdd() async {
    final name = _name.text.trim();
    if (name.isEmpty || _submitting) return;
    setState(() => _submitting = true);
    try {
      final id = await ref.read(playlistRepositoryProvider).createPlaylist(name);
      await ref.read(playerUiControllerProvider.notifier).addToPlaylist(id, name);
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        Navigator.of(context).pop();
        ref.read(messageToastProvider.notifier).show(l10n.addedToPlaylist(name));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}
