// Immutable value rows for the local backup document (docs/arch/DATA.md 7).

class FavoriteBackup {
  const FavoriteBackup({required this.trackId, required this.addedAtMs});
  final String trackId;
  final int addedAtMs;
  @override
  bool operator ==(Object other) =>
      other is FavoriteBackup && other.trackId == trackId && other.addedAtMs == addedAtMs;
  @override
  int get hashCode => Object.hash(trackId, addedAtMs);
}

class PlaylistBackup {
  const PlaylistBackup({
    required this.id,
    required this.name,
    required this.createdAtMs,
    required this.updatedAtMs,
  });
  final String id;
  final String name;
  final int createdAtMs;
  final int updatedAtMs;
  @override
  bool operator ==(Object other) =>
      other is PlaylistBackup &&
      other.id == id &&
      other.name == name &&
      other.createdAtMs == createdAtMs &&
      other.updatedAtMs == updatedAtMs;
  @override
  int get hashCode => Object.hash(id, name, createdAtMs, updatedAtMs);
}

class PlaylistItemBackup {
  const PlaylistItemBackup({
    required this.itemId,
    required this.playlistId,
    required this.trackId,
    required this.position,
  });
  final String itemId;
  final String playlistId;
  final String trackId;
  final int position;
  @override
  bool operator ==(Object other) =>
      other is PlaylistItemBackup &&
      other.itemId == itemId &&
      other.playlistId == playlistId &&
      other.trackId == trackId &&
      other.position == position;
  @override
  int get hashCode => Object.hash(itemId, playlistId, trackId, position);
}

class GenreOverrideBackup {
  const GenreOverrideBackup({
    required this.trackId,
    required this.genreId,
    required this.createdAtMs,
  });
  final String trackId;
  final String genreId;
  final int createdAtMs;
  @override
  bool operator ==(Object other) =>
      other is GenreOverrideBackup &&
      other.trackId == trackId &&
      other.genreId == genreId &&
      other.createdAtMs == createdAtMs;
  @override
  int get hashCode => Object.hash(trackId, genreId, createdAtMs);
}

class HistoryBackup {
  const HistoryBackup({
    required this.id,
    required this.trackId,
    required this.playedAtMs,
    required this.listenedMs,
  });
  final int id;
  final String trackId;
  final int playedAtMs;
  final int listenedMs;
  @override
  bool operator ==(Object other) =>
      other is HistoryBackup &&
      other.id == id &&
      other.trackId == trackId &&
      other.playedAtMs == playedAtMs &&
      other.listenedMs == listenedMs;
  @override
  int get hashCode => Object.hash(id, trackId, playedAtMs, listenedMs);
}

/// Manual metadata override and/or lyrics for one track. A field is only
/// present when the user actually overrode it: [title] when the title is
/// manual, [artistName] when the artist is manual, [albumSource] manual
/// (with [albumName] possibly null for a deliberately cleared album), and
/// the lyrics triple when lyrics are stored.
class TrackMetadataBackup {
  const TrackMetadataBackup({
    required this.trackId,
    this.title,
    this.artistName,
    this.albumName,
    this.albumSource,
    this.lyricsText,
    this.lyricsSource,
    this.lyricsFileName,
  });
  final String trackId;
  final String? title;
  final String? artistName;
  final String? albumName;
  final String? albumSource;
  final String? lyricsText;
  final String? lyricsSource;
  final String? lyricsFileName;
  @override
  bool operator ==(Object other) =>
      other is TrackMetadataBackup &&
      other.trackId == trackId &&
      other.title == title &&
      other.artistName == artistName &&
      other.albumName == albumName &&
      other.albumSource == albumSource &&
      other.lyricsText == lyricsText &&
      other.lyricsSource == lyricsSource &&
      other.lyricsFileName == lyricsFileName;
  @override
  int get hashCode => Object.hash(
    trackId,
    title,
    artistName,
    albumName,
    albumSource,
    lyricsText,
    lyricsSource,
    lyricsFileName,
  );
}

class SettingBackup {
  const SettingBackup({required this.key, required this.value, this.schemaVersion = 1});
  final String key;
  final String value;
  final int schemaVersion;
  @override
  bool operator ==(Object other) =>
      other is SettingBackup &&
      other.key == key &&
      other.value == value &&
      other.schemaVersion == schemaVersion;
  @override
  int get hashCode => Object.hash(key, value, schemaVersion);
}

class BackupCounts {
  const BackupCounts({
    required this.favorites,
    required this.playlists,
    required this.playlistItems,
    required this.genreOverrides,
    required this.playHistory,
    required this.settings,
    this.trackMetadata = 0,
  });
  final int favorites;
  final int playlists;
  final int playlistItems;
  final int genreOverrides;
  final int playHistory;
  final int settings;
  final int trackMetadata;
}

/// A decoded/validated backup document: the restorable user-data sets plus
/// settings and manual track metadata/lyrics, never sources/files, audio,
/// caches or the playback queue/snapshot (docs/arch/DATA.md 7).
class BackupPayload {
  const BackupPayload({
    required this.createdAt,
    required this.favorites,
    required this.playlists,
    required this.playlistItems,
    required this.genreOverrides,
    required this.history,
    required this.settings,
    this.trackMetadata,
  });
  final DateTime createdAt;
  final List<FavoriteBackup> favorites;
  final List<PlaylistBackup> playlists;
  final List<PlaylistItemBackup> playlistItems;
  final List<GenreOverrideBackup> genreOverrides;
  final List<HistoryBackup> history;
  final List<SettingBackup> settings;

  /// Manual title/artist/album overrides and lyrics. Null means the backup
  /// predates this section (legacy document): restoring it must preserve
  /// the current manual metadata instead of wiping it. A present list
  /// (even empty) replaces the current overrides wholesale.
  final List<TrackMetadataBackup>? trackMetadata;

  BackupCounts get counts => BackupCounts(
    favorites: favorites.length,
    playlists: playlists.length,
    playlistItems: playlistItems.length,
    genreOverrides: genreOverrides.length,
    playHistory: history.length,
    settings: settings.length,
    trackMetadata: trackMetadata?.length ?? 0,
  );
}

/// Thrown when data changed between the safety snapshot and the replacement.
/// The restore transaction aborts so a newer write is never lost (review C1).
class RestoreConcurrentModification implements Exception {
  const RestoreConcurrentModification();
  @override
  String toString() => 'RestoreConcurrentModification';
}

/// Result of restoring a validated backup into the user-data tables.
class RestoreResult {
  const RestoreResult({required this.safetyBackupUri, required this.pendingSourceNames});
  final String? safetyBackupUri;
  final List<String> pendingSourceNames;
}

/// Preview of what a backup would replace versus what exists now.
class RestorePreview {
  const RestorePreview({
    required this.payload,
    required this.backupCounts,
    required this.currentCounts,
    required this.unresolvedTrackIds,
    required this.pendingSourceNames,
    required this.earliestPlayedAt,
    required this.latestPlayedAt,
  });
  final BackupPayload payload;
  final BackupCounts backupCounts;
  final BackupCounts currentCounts;
  final List<String> unresolvedTrackIds;
  final List<String> pendingSourceNames;
  final DateTime? earliestPlayedAt;
  final DateTime? latestPlayedAt;
  bool get canReplace => unresolvedTrackIds.isEmpty;
}

/// A backup document ready to write to a SAF location.
class BackupArtifact {
  const BackupArtifact({
    required this.content,
    required this.suggestedFilename,
    required this.createdAt,
    required this.counts,
  });
  final String content;
  final String suggestedFilename;
  final DateTime createdAt;
  final BackupCounts counts;
}
