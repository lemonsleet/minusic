import 'dart:io';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/collections/data/history_repository.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/ui/player_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';

const Key trackCoverScrimKey = Key('track-cover-playing-scrim');
const Key trackEqualizerKey = Key('track-equalizer');

/// The shape every track list feeds into [TrackTile].
class TrackTileData {
  const TrackTileData({
    required this.trackId,
    required this.title,
    required this.artistName,
    required this.availability,
    this.artworkRef,
    this.genres = const [],
    this.trailingText,
    this.durationMs,
  });

  final String trackId;
  final String title;
  final String artistName;
  final String availability;
  final String? artworkRef;
  final List<String> genres;
  final String? trailingText;
  final int? durationMs;

  bool get isPlayable => availability != 'revoked';

  TrackTileData copyWith({String? trailingText, int? durationMs}) => TrackTileData(
    trackId: trackId,
    title: title,
    artistName: artistName,
    availability: availability,
    artworkRef: artworkRef,
    genres: genres,
    trailingText: trailingText ?? this.trailingText,
    durationMs: durationMs ?? this.durationMs,
  );

  factory TrackTileData.fromTrack(Track track) => TrackTileData(
    trackId: track.id,
    title: track.title,
    artistName: track.artistName,
    availability: track.availability,
    artworkRef: track.artworkRef,
    genres: track.genres,
    durationMs: track.durationMs,
  );

  factory TrackTileData.fromFavorite(FavoriteEntry entry) => TrackTileData(
    trackId: entry.trackId,
    title: entry.title,
    artistName: entry.artistName,
    availability: entry.availability,
    artworkRef: entry.artworkRef,
  );

  factory TrackTileData.fromHistory(HistoryEntry entry) => TrackTileData(
    trackId: entry.trackId,
    title: entry.title,
    artistName: entry.artistName,
    availability: entry.availability,
    artworkRef: entry.artworkRef,
  );

  factory TrackTileData.fromPlaylistItem(PlaylistItemView item) => TrackTileData(
    trackId: item.trackId,
    title: item.title,
    artistName: item.artistName,
    availability: item.availability,
    artworkRef: item.artworkRef,
  );
}

String formatTrackDuration(int? durationMs) {
  if (durationMs == null || durationMs <= 0) return '--:--';
  final totalSeconds = durationMs ~/ 1000;
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

/// Presentational track row matching prototype .song (DESIGN.md §6):
/// 44dp R9 cover, 15/600 two-line title, artist · genres subtitle, duration and
/// 48dp menu button. Current track shows 50% vinyl scrim + 4-bar equalizer.
class TrackTile extends ConsumerWidget {
  const TrackTile({
    super.key,
    required this.data,
    this.onTap,
    this.onMenu,
    this.isFavorite = false,
    this.selecting = false,
    this.selected = false,
    this.onSelect,
  });

  final TrackTileData data;
  final VoidCallback? onTap;
  final VoidCallback? onMenu;
  final bool isFavorite;
  final bool selecting;
  final bool selected;
  final VoidCallback? onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final current = ref.watch(
      playerUiControllerProvider.select(
        (s) => (
          trackId: s.snapshot.currentTrackId,
          playing: s.snapshot.status == PlaybackStatus.playing,
        ),
      ),
    );
    final isCurrent = current.trackId != null && current.trackId == data.trackId;
    final isPlaying = isCurrent && current.playing;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    final artistLabel = data.artistName.trim().isEmpty ? l10n.unknownArtist : data.artistName;
    final subtitle = data.genres.isEmpty
        ? artistLabel
        : '$artistLabel · ${data.genres.join(' / ')}';
    final durationText = data.trailingText ?? formatTrackDuration(data.durationMs);
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;

    final VoidCallback? rowTap = onSelect == null ? onTap : (selecting ? onSelect : onTap);
    final statusLabel = isCurrent
        ? (isPlaying ? l10n.nowPlaying : l10n.currentTrackPausedSemantics)
        : '';
    final semanticLabel = [
      data.title,
      subtitle,
      if (durationText.isNotEmpty) durationText,
      if (statusLabel.isNotEmpty) statusLabel,
      if (data.availability != 'available') _availabilityLabel(l10n, data.availability),
    ].join('，');

    final artwork = _CoverWithIndicator(
      artworkRef: data.artworkRef,
      isCurrent: isCurrent,
      playing: isPlaying,
      animate: isPlaying && !reducedMotion,
      vinylColor: colors.vinyl,
      accentSoft: colors.accentSoft,
    );

    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          data.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: isCurrent ? colors.accent : colors.text,
            fontSize: 15,
            height: 1.45,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: colors.muted, fontSize: 12, height: 1.5),
        ),
        if (data.availability != 'available')
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.wifi_off, size: 12, color: colors.accent),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(
                    _availabilityLabel(l10n, data.availability),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: colors.accent, fontSize: 11, height: 1.3),
                  ),
                ),
              ],
            ),
          ),
      ],
    );

    final mainContent = Row(
      children: [
        if (selecting) ...[
          SizedBox(
            width: 32,
            height: 48,
            child: Center(
              child: _SelectionCircle(
                on: selected,
                accent: colors.accent,
                muted: colors.muted,
                surface: colors.surface,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
        artwork,
        const SizedBox(width: 11),
        Expanded(child: texts),
      ],
    );

    final rowWidget = Container(
      constraints: const BoxConstraints(minHeight: 62),
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: largeText ? 8 : 9),
      decoration: selected && selecting
          ? BoxDecoration(color: colors.accentSoft, borderRadius: BorderRadius.circular(12))
          : null,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              enabled: rowTap != null,
              checked: selecting ? selected : null,
              label: semanticLabel,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: rowTap,
                  onLongPress: onSelect,
                  borderRadius: BorderRadius.circular(12),
                  child: ExcludeSemantics(child: mainContent),
                ),
              ),
            ),
          ),
          if (durationText.isNotEmpty && !(selecting))
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 84),
                child: Text(
                  durationText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.muted,
                    fontSize: 11,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          if (isFavorite && !selecting)
            Padding(
              padding: const EdgeInsets.only(left: 2),
              child: Icon(Icons.favorite, size: 16, color: colors.accent),
            ),
          if (onMenu != null)
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: IconButton(
                onPressed: onMenu,
                icon: const Icon(Icons.more_horiz, size: 20),
                color: colors.muted,
                tooltip: l10n.moreTrackActions,
                style: IconButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  tapTargetSize: MaterialTapTargetSize.padded,
                ),
              ),
            ),
        ],
      ),
    );

    return rowWidget;
  }

  static String _availabilityLabel(AppLocalizations l10n, String availability) =>
      switch (availability) {
        'offline' => l10n.availabilityOffline,
        'revoked' => l10n.availabilityRevoked,
        'removed' => l10n.availabilityRemoved,
        'pending' => l10n.availabilityPending,
        _ => l10n.availabilityAvailable,
      };
}

class _SelectionCircle extends StatelessWidget {
  const _SelectionCircle({
    required this.on,
    required this.accent,
    required this.muted,
    required this.surface,
  });

  final bool on;
  final Color accent, muted, surface;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? accent : surface,
        border: Border.all(color: on ? accent : muted, width: 2),
      ),
      child: on ? const Icon(Icons.check, size: 15, color: Colors.white) : null,
    );
  }
}

class _CoverWithIndicator extends StatelessWidget {
  const _CoverWithIndicator({
    required this.artworkRef,
    required this.isCurrent,
    required this.playing,
    required this.animate,
    required this.vinylColor,
    required this.accentSoft,
  });

  final String? artworkRef;
  final bool isCurrent;
  final bool playing;
  final bool animate;
  final Color vinylColor;
  final Color accentSoft;

  @override
  Widget build(BuildContext context) {
    final ref = artworkRef;
    return ClipRRect(
      borderRadius: BorderRadius.circular(9),
      child: SizedBox(
        width: 44,
        height: 44,
        child: ColoredBox(
          color: vinylColor,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (ref == null || ref.isEmpty)
                Center(child: Icon(Icons.music_note_outlined, size: 22, color: Colors.white70))
              else
                Image.file(
                  File(ref),
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                  cacheWidth: 132,
                  cacheHeight: 132,
                  errorBuilder: (_, _, _) => Center(
                    child: Icon(Icons.music_note_outlined, size: 22, color: Colors.white70),
                  ),
                ),
              if (isCurrent)
                ColoredBox(
                  key: trackCoverScrimKey,
                  color: const Color(0x80101418),
                  child: Center(
                    child: EqualizerBars(playing: animate, barColor: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Four-bar equalizer matching prototype CSS eq keyframes (1s cycle, phase
/// delays -0.3/-0.6/-0.15/-0.45s, scaleY .25<->1). Static [0.3, .8, .55, 1] when paused.
class EqualizerBars extends StatefulWidget {
  const EqualizerBars({super.key, required this.playing, required this.barColor});

  final bool playing;
  final Color barColor;

  @override
  State<EqualizerBars> createState() => _EqualizerBarsState();
}

class _EqualizerBarsState extends State<EqualizerBars>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );
  bool _lifecycleActive = true;

  static const List<double> _staticScales = [0.3, 0.8, 0.55, 1.0];
  static const List<double> _phases = [0.7, 0.4, 0.85, 0.55];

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
    _lifecycleActive = state == AppLifecycleState.resumed;
    _sync();
  }

  @override
  void didUpdateWidget(covariant EqualizerBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (widget.playing && _lifecycleActive) {
      if (!_controller.isAnimating) _controller.repeat();
    } else if (_controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    _sync();
    return ExcludeSemantics(
      child: SizedBox(
        key: trackEqualizerKey,
        height: 16,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(4, (i) {
                final double scale;
                if (!widget.playing) {
                  scale = _staticScales[i];
                } else {
                  final p = (_controller.value + _phases[i]) % 1.0;
                  final curved = p <= 0.5
                      ? Curves.easeInOut.transform(p * 2)
                      : Curves.easeInOut.transform((1 - p) * 2);
                  scale = 0.25 + 0.75 * curved;
                }
                return Padding(
                  padding: EdgeInsets.only(left: i == 0 ? 0 : 2),
                  child: Transform.scale(
                    scaleX: 1,
                    scaleY: scale,
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: 3,
                      height: 16,
                      decoration: BoxDecoration(
                        color: widget.barColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                );
              }),
            );
          },
        ),
      ),
    );
  }
}
