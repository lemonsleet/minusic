import 'dart:convert';

import 'package:minusic/features/backup/domain/backup_models.dart';

const _format = 'minusic-backup';
const _version = 1;

/// Schema version stamped into new backups. Must match
/// `AppDatabase.currentSchemaVersion` (asserted by test); it was previously
/// hardcoded to 7 while the database had already moved to 8, so backups
/// taken on a v8 database claimed to be v7.
const int backupAppSchemaVersion = 9;

/// Oldest backup schema this build can restore. Backups stamped 7 include
/// both genuine v7 documents and v8 documents mis-stamped by the old
/// hardcoded constant; both must remain restorable.
const int minBackupAppSchemaVersion = 7;

/// Device-local permission request markers (AGENTS.md / DATA.md 7: system
/// permissions never travel in backups). They are neither exported nor restored.
const Set<String> internalBackupSettingKeys = <String>{
  'audio_permission_requested',
  'notification_permission_requested',
};

/// Raised for any structurally invalid or foreign backup document. It is
/// thrown before the current user data is read, so an invalid file can
/// never trigger a partial restore (docs/arch/DATA.md 7).
class BackupFormatException implements Exception {
  const BackupFormatException(this.reason);
  final String reason;
  @override
  String toString() => 'BackupFormatException: $reason';
}

/// Pure, dependency-free encoder/decoder for the backup document.
class BackupCodec {
  static String encode(BackupPayload payload) {
    final map = <String, Object?>{
      'format': _format,
      'version': _version,
      'appSchemaVersion': backupAppSchemaVersion,
      'createdAt': payload.createdAt.millisecondsSinceEpoch,
      'favorites': [
        for (final f in payload.favorites) {'trackId': f.trackId, 'addedAtMs': f.addedAtMs},
      ],
      'playlists': [
        for (final p in payload.playlists)
          {'id': p.id, 'name': p.name, 'createdAtMs': p.createdAtMs, 'updatedAtMs': p.updatedAtMs},
      ],
      'playlistItems': [
        for (final i in payload.playlistItems)
          {
            'itemId': i.itemId,
            'playlistId': i.playlistId,
            'trackId': i.trackId,
            'position': i.position,
          },
      ],
      'genreOverrides': [
        for (final g in payload.genreOverrides)
          {'trackId': g.trackId, 'genreId': g.genreId, 'createdAtMs': g.createdAtMs},
      ],
      'playHistory': [
        for (final h in payload.history)
          {
            'id': h.id,
            'trackId': h.trackId,
            'playedAtMs': h.playedAtMs,
            'listenedMs': h.listenedMs,
          },
      ],
      'settings': [
        for (final s in payload.settings)
          {'key': s.key, 'value': s.value, 'schemaVersion': s.schemaVersion},
      ],
      if (payload.trackMetadata != null)
        'trackMetadata': [
          for (final m in payload.trackMetadata!)
            {
              'trackId': m.trackId,
              if (m.title != null) 'title': m.title,
              if (m.artistName != null) 'artistName': m.artistName,
              if (m.albumSource != null) 'albumName': m.albumName,
              if (m.albumSource != null) 'albumSource': m.albumSource,
              if (m.lyricsText != null) 'lyricsText': m.lyricsText,
              if (m.lyricsText != null) 'lyricsSource': m.lyricsSource,
              if (m.lyricsText != null) 'lyricsFileName': m.lyricsFileName,
            },
        ],
    };
    return jsonEncode(map);
  }

  static BackupPayload decode(String raw) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException catch (error) {
      throw BackupFormatException('not JSON: ${error.message}');
    }
    if (decoded is! Map<String, dynamic>) {
      throw BackupFormatException('top level is not an object');
    }
    if (decoded['format'] != _format) {
      throw BackupFormatException('unknown format');
    }
    if (decoded['version'] != _version) {
      throw BackupFormatException('unsupported version');
    }
    final appSchemaVersion = decoded['appSchemaVersion'];
    if (appSchemaVersion is! int ||
        appSchemaVersion < minBackupAppSchemaVersion ||
        appSchemaVersion > backupAppSchemaVersion) {
      throw BackupFormatException('unsupported schema version');
    }
    final createdAtMs = _intValue(decoded['createdAt'], 'createdAt');
    final favorites = _list(decoded['favorites'], 'favorites')
        .map(
          (row) =>
              FavoriteBackup(trackId: _string(row, 'trackId'), addedAtMs: _int(row, 'addedAtMs')),
        )
        .toList();
    _requireUnique(favorites.map((f) => f.trackId), 'favorite trackId');
    final playlists = _list(decoded['playlists'], 'playlists')
        .map(
          (row) => PlaylistBackup(
            id: _string(row, 'id'),
            name: _stringAllowEmpty(row, 'name'),
            createdAtMs: _int(row, 'createdAtMs'),
            updatedAtMs: _int(row, 'updatedAtMs'),
          ),
        )
        .toList();
    _requireUnique(playlists.map((p) => p.id), 'playlist id');
    final playlistIds = playlists.map((p) => p.id).toSet();
    final items = _list(decoded['playlistItems'], 'playlistItems')
        .map(
          (row) => PlaylistItemBackup(
            itemId: _string(row, 'itemId'),
            playlistId: _string(row, 'playlistId'),
            trackId: _string(row, 'trackId'),
            position: _int(row, 'position'),
          ),
        )
        .toList();
    _requireUnique(items.map((i) => i.itemId), 'playlist itemId');
    for (final item in items) {
      if (!playlistIds.contains(item.playlistId)) {
        throw BackupFormatException('item references missing playlist');
      }
    }
    final genreOverrides = _list(decoded['genreOverrides'], 'genreOverrides')
        .map(
          (row) => GenreOverrideBackup(
            trackId: _string(row, 'trackId'),
            genreId: _string(row, 'genreId'),
            createdAtMs: _int(row, 'createdAtMs'),
          ),
        )
        .toList();
    _requireUnique(genreOverrides.map((g) => '${g.trackId}\u0000${g.genreId}'), 'genre override');
    final history = _list(decoded['playHistory'], 'playHistory')
        .map(
          (row) => HistoryBackup(
            id: _int(row, 'id'),
            trackId: _string(row, 'trackId'),
            playedAtMs: _int(row, 'playedAtMs'),
            listenedMs: _int(row, 'listenedMs'),
          ),
        )
        .toList();
    _requireUnique(history.map((h) => '${h.id}'), 'history id');
    final settings = _list(decoded['settings'], 'settings')
        .map(
          (row) => SettingBackup(
            key: _string(row, 'key'),
            value: _stringAllowEmpty(row, 'value'),
            schemaVersion: row['schemaVersion'] == null ? 1 : _int(row, 'schemaVersion'),
          ),
        )
        .where((s) => !internalBackupSettingKeys.contains(s.key))
        .toList();
    _requireUnique(settings.map((s) => s.key), 'setting key');
    final trackMetadata = decoded['trackMetadata'] == null
        ? null
        : _list(decoded['trackMetadata'], 'trackMetadata')
              .map(
                (row) => TrackMetadataBackup(
                  trackId: _string(row, 'trackId'),
                  title: _stringOrNull(row, 'title'),
                  artistName: _stringOrNull(row, 'artistName'),
                  albumName: _stringOrNull(row, 'albumName'),
                  albumSource: _stringOrNull(row, 'albumSource'),
                  lyricsText: _stringOrNull(row, 'lyricsText'),
                  lyricsSource: _stringOrNull(row, 'lyricsSource'),
                  lyricsFileName: _stringOrNull(row, 'lyricsFileName'),
                ),
              )
              .toList();
    if (trackMetadata != null) {
      _requireUnique(trackMetadata.map((m) => m.trackId), 'track metadata trackId');
    }
    return BackupPayload(
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAtMs, isUtc: true),
      favorites: favorites,
      playlists: playlists,
      playlistItems: items,
      genreOverrides: genreOverrides,
      history: history,
      settings: settings,
      trackMetadata: trackMetadata,
    );
  }

  static List<Map<String, dynamic>> _list(Object? value, String field) {
    if (value is! List) throw BackupFormatException('$field is not a list');
    return value.map((row) {
      if (row is! Map<String, dynamic>) {
        throw BackupFormatException('$field row is not an object');
      }
      return row;
    }).toList();
  }

  static String _string(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value is! String || value.isEmpty) {
      throw BackupFormatException('$key must be a non-empty string');
    }
    return value;
  }

  static String? _stringOrNull(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value == null) return null;
    if (value is! String) {
      throw BackupFormatException('$key must be a string or null');
    }
    return value;
  }

  static String _stringAllowEmpty(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value is! String) throw BackupFormatException('$key must be a string');
    return value;
  }

  static int _int(Map<String, dynamic> row, String key) => _intValue(row[key], key);

  static int _intValue(Object? value, String key) {
    if (value is! int) throw BackupFormatException('$key must be an int');
    return value;
  }

  static void _requireUnique(Iterable<String> ids, String label) {
    final seen = <String>{};
    for (final id in ids) {
      if (!seen.add(id)) throw BackupFormatException('duplicate $label: $id');
    }
  }
}
