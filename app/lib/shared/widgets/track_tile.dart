import 'dart:io';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/collections/data/history_repository.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/app_list_row.dart';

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

  bool get isPlayable => availability != 'revoked' && availability != 'removed';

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
/// availability note, favorite marker and a menu affordance.
class TrackTile extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final subtitle = data.genres.isEmpty
        ? data.artistName
        : '${data.artistName} · ${data.genres.join('、')}';
    final trailing = <Widget>[
      if (data.trailingText != null)
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 96),
          child: Text(
            data.trailingText!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: colors.muted, fontSize: 12),
          ),
        ),
      if (isFavorite)
        Icon(Icons.favorite, size: 18, color: colors.accent, semanticLabel: l10n.favoritesTitle),
      if (onMenu != null)
        IconButton(
          onPressed: onMenu,
          icon: const Icon(Icons.more_horiz),
          tooltip: l10n.moreTrackActions,
          style: IconButton.styleFrom(
            minimumSize: const Size(48, 48),
            tapTargetSize: MaterialTapTargetSize.padded,
          ),
        ),
    ];
    return AppListRow(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      selected: selected && selecting,
      leading: selecting
          ? AppCheckbox(value: selected, onChanged: (_) => onSelect?.call())
          : _Artwork(data.artworkRef),
      title: Text(data.title, maxLines: 2, overflow: TextOverflow.ellipsis),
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
  const _Artwork(this.path);

  final String? path;

  @override
  Widget build(BuildContext context) {
    final ref = path;
    if (ref == null) {
      return const SizedBox(width: 44, height: 44, child: Icon(Icons.music_note_outlined));
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.file(
        File(ref),
        width: 44,
        height: 44,
        cacheWidth: 144,
        cacheHeight: 144,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            const SizedBox(width: 44, height: 44, child: Icon(Icons.music_note_outlined)),
      ),
    );
  }
}
