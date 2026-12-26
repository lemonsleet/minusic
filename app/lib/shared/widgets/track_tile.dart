import 'dart:io';
import 'dart:math' as math;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/collections/data/history_repository.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/l10n/app_localizations.dart';

/// The shape every track list feeds into [TrackTile], so favorites, recent,
/// playlists, artists, genres and search all render the same row.
class TrackTileData {
  const TrackTileData({
    required this.trackId,
    required this.title,
    required this.artistName,
    required this.availability,
    this.artworkRef,
    this.genres = const [],
    this.trailingText,
  });

  final String trackId;
  final String title;
  final String artistName;
  final String availability;
  final String? artworkRef;
  final List<String> genres;
  final String? trailingText;

  bool get isPlayable => availability != 'revoked';

  TrackTileData copyWith({String? trailingText}) => TrackTileData(
    trackId: trackId,
    title: title,
    artistName: artistName,
    availability: availability,
    artworkRef: artworkRef,
    genres: genres,
    trailingText: trailingText ?? this.trailingText,
  );

  factory TrackTileData.fromTrack(Track track) => TrackTileData(
    trackId: track.id,
    title: track.title,
    artistName: track.artistName,
    availability: track.availability,
    artworkRef: track.artworkRef,
    genres: track.genres,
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

/// Presentational track row: artwork, two-line title, artist/genre subtitle,
/// availability note and page-inline actions. There is no song menu: the
/// favorite toggle and the track-info entry live on the row itself, and the
/// remaining actions (queue, playlist, genres) live on the track info page
/// (2026-12-26 circular-home plan, stage 1).
///
/// When [isCurrent] the artwork carries the v1.10.0 equalizer overlay
/// (50% vinyl mask + 4 bars) and the title turns accent; the bars only move
/// while [isPlayingCurrent] and animations are enabled.
class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.data,
    this.onTap,
    this.isFavorite = false,
    this.onToggleFavorite,
    this.onOpenInfo,
    this.isCurrent = false,
    this.isPlayingCurrent = false,
    this.selecting = false,
    this.selected = false,
    this.onSelect,
  });

  final TrackTileData data;
  final VoidCallback? onTap;
  final bool isFavorite;

  /// Row-inline favorite switch; null renders a passive marker instead.
  final VoidCallback? onToggleFavorite;

  /// Opens the track info page, where queue/playlist/genre actions live.
  final VoidCallback? onOpenInfo;
  final bool isCurrent;
  final bool isPlayingCurrent;
  final bool selecting;
  final bool selected;
  final VoidCallback? onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final subtitle = data.genres.isEmpty
        ? data.artistName
        : '${data.artistName} · ${data.genres.join('、')}';
    final showActions = !selecting;
    final trailing = <Widget>[
      if (data.trailingText != null)
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 64),
          child: Text(
            data.trailingText!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: colors.muted, fontSize: 12),
          ),
        ),
      if (showActions && onToggleFavorite != null)
        Semantics(
          toggled: isFavorite,
          child: IconButton(
            key: ValueKey('track-favorite-${data.trackId}'),
            onPressed: onToggleFavorite,
            icon: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              color: isFavorite ? colors.accent : colors.muted,
            ),
            tooltip: isFavorite ? l10n.unfavoriteTrack(data.title) : l10n.favoriteTrack(data.title),
            style: IconButton.styleFrom(
              minimumSize: const Size(48, 48),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
          ),
        )
      else if (isFavorite)
        Icon(Icons.favorite, size: 18, color: colors.accent, semanticLabel: l10n.favoritesTitle),
      if (showActions && onOpenInfo != null)
        IconButton(
          key: ValueKey('track-info-${data.trackId}'),
          onPressed: onOpenInfo,
          icon: const Icon(Icons.info_outline),
          tooltip: l10n.trackInfo,
          style: IconButton.styleFrom(
            minimumSize: const Size(48, 48),
            tapTargetSize: MaterialTapTargetSize.padded,
          ),
        ),
    ];
    final tile = ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      selected: selected,
      leading: selecting
          ? Checkbox(value: selected, onChanged: (_) => onSelect?.call())
          : _Artwork(data.artworkRef, isCurrent: isCurrent, isPlaying: isPlayingCurrent),
      title: Text(
        data.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: isCurrent ? TextStyle(color: colors.accent, fontWeight: FontWeight.w700) : null,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            subtitle.isEmpty ? l10n.unknownArtist : subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (data.availability != 'available')
            Text(
              _availabilityLabel(l10n, data.availability),
              style: TextStyle(color: colors.accent, fontSize: 12),
            ),
        ],
      ),
      trailing: trailing.isEmpty ? null : Row(mainAxisSize: MainAxisSize.min, children: trailing),
      onTap: onSelect == null ? onTap : (selecting ? onSelect : onTap),
      onLongPress: onSelect,
    );
    if (!isCurrent) return tile;
    return Semantics(label: isPlayingCurrent ? l10n.nowPlaying : l10n.pausedState, child: tile);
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

class _Artwork extends StatelessWidget {
  const _Artwork(this.path, {this.isCurrent = false, this.isPlaying = false});

  final String? path;
  final bool isCurrent;
  final bool isPlaying;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final ref = path;
    final Widget artwork;
    if (ref == null) {
      artwork = const SizedBox(width: 44, height: 44, child: Icon(Icons.music_note_outlined));
    } else {
      artwork = ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(
          File(ref),
          width: 44,
          height: 44,
          cacheWidth: 132,
          cacheHeight: 132,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              const SizedBox(width: 44, height: 44, child: Icon(Icons.music_note_outlined)),
        ),
      );
    }
    if (!isCurrent) return artwork;
    return SizedBox(
      width: 44,
      height: 44,
      child: Stack(
        fit: StackFit.expand,
        children: [
          artwork,
          ExcludeSemantics(
            child: IgnorePointer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: ColoredBox(
                  color: colors.vinyl.withValues(alpha: 0.5),
                  child: Center(child: _EqualizerBars(isPlaying: isPlaying)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Four 3dp bars (2dp gaps, max 16dp tall). Static scaleY when paused or when
/// the system asks for reduced motion; otherwise a gentle phase-shifted
/// pulse. The controller is stopped, never reset, so pausing freezes the
/// current shape instead of snapping back.
class _EqualizerBars extends StatefulWidget {
  const _EqualizerBars({required this.isPlaying});

  final bool isPlaying;

  @override
  State<_EqualizerBars> createState() => _EqualizerBarsState();
}

class _EqualizerBarsState extends State<_EqualizerBars> with SingleTickerProviderStateMixin {
  static const _staticScales = [0.3, 0.8, 0.55, 1.0];

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _EqualizerBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _sync() {
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (widget.isPlaying && !reduced) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final animate = widget.isPlaying && !reduced;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: 2),
              Container(
                key: ValueKey('equalizer-bar-$i'),
                width: 3,
                height: 16 * _scale(i, animate),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(1.5),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  double _scale(int index, bool animate) {
    if (!animate) return _staticScales[index];
    final phase = _controller.value * math.pi * 2 + index * 1.1;
    return 0.35 + 0.65 * (0.5 + 0.5 * math.sin(phase));
  }
}
