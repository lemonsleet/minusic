import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:minusic/features/collections/data/favorite_dao.dart';
import 'package:minusic/features/collections/data/history_dao.dart';
import 'package:minusic/features/collections/data/playlist_dao.dart';
import 'package:minusic/features/library/data/library_dao.dart';

import 'app_database.steps.dart';
import 'data_repair.dart';

part 'app_database.g.dart';

/// Thrown when the on-disk database was written by a newer app version
/// than this build understands. Opening must stop with a clear prompt
/// instead of crashing or, worse, letting an old schema write into a
/// newer database. The database file is left untouched.
class DatabaseDowngradeException implements Exception {
  const DatabaseDowngradeException({required this.databaseVersion, required this.appVersion});

  final int databaseVersion;
  final int appVersion;

  @override
  String toString() =>
      'DatabaseDowngradeException: database schema v$databaseVersion '
      'is newer than this app supports (v$appVersion)';
}

class SettingsEntries extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  IntColumn get schemaVersion => integer().withDefault(const Constant(1))();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

class Sources extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()();
  TextColumn get uri => text()();
  TextColumn get displayName => text()();
  IntColumn get grantedAt => integer().nullable()();
  IntColumn get lastSeenAt => integer()();
  TextColumn get status => text().withDefault(const Constant('online'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class AudioFiles extends Table {
  TextColumn get id => text()();
  TextColumn get sourceId => text().references(Sources, #id)();
  TextColumn get externalId => text()();
  TextColumn get uri => text()();
  TextColumn get relativePath => text()();
  IntColumn get sizeBytes => integer().nullable()();
  IntColumn get mtimeMs => integer().nullable()();
  TextColumn get contentHash => text().nullable()();
  TextColumn get identityKey => text()();
  TextColumn get availability => text().withDefault(const Constant('available'))();

  /// Owning track (v9). This link, not the content hash, is how a rescan
  /// finds the existing track for a file whose tags were edited externally.
  TextColumn get trackId => text().nullable().references(Tracks, #id)();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {sourceId, externalId},
  ];
}

class Artists extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get normalizedName => text()();
  TextColumn get artworkRef => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('TrackRow')
class Tracks extends Table {
  TextColumn get id => text()();

  /// Content identity (hash hint). Not unique: two copies of the same
  /// content are two tracks with two primaries (v10 dropped the unique
  /// constraint that forced them to merge).
  TextColumn get identityKey => text()();
  TextColumn get primaryFileId => text().references(AudioFiles, #id)();
  TextColumn get title => text()();
  TextColumn get artistId => text().nullable().references(Artists, #id)();
  TextColumn get albumName => text().nullable()();
  IntColumn get durationMs => integer().nullable()();
  TextColumn get mimeType => text().nullable()();
  TextColumn get container => text().nullable()();
  TextColumn get codec => text().nullable()();
  TextColumn get titleSource => text().withDefault(const Constant('embedded'))();
  TextColumn get artistSource => text().withDefault(const Constant('embedded'))();
  TextColumn get artworkRef => text().nullable()();
  TextColumn get albumSource => text().withDefault(const Constant('embedded'))();
  TextColumn get lyricsText => text().nullable()();
  TextColumn get lyricsSource => text().nullable()();
  TextColumn get lyricsFileName => text().nullable()();

  /// Latest scanned tag values (v9), updated on every rescan even while a
  /// manual edit is displayed, so edits can be reverted to the tag value.
  TextColumn get scannedTitle => text().nullable()();
  TextColumn get scannedArtistName => text().nullable()();
  TextColumn get scannedAlbumName => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class ScanJobs extends Table {
  TextColumn get id => text()();
  TextColumn get sourceId => text().nullable().references(Sources, #id)();
  TextColumn get status => text()();
  IntColumn get processedCount => integer().withDefault(const Constant(0))();
  IntColumn get totalCount => integer().nullable()();
  TextColumn get errorSummary => text().nullable()();
  IntColumn get startedAt => integer()();
  IntColumn get finishedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('PlaybackSnapshotRow')
class PlaybackSnapshots extends Table {
  IntColumn get id => integer()();
  TextColumn get currentTrackId => text().nullable().references(Tracks, #id)();
  IntColumn get positionMs => integer().withDefault(const Constant(0))();
  TextColumn get queueJson => text()();
  TextColumn get mode => text().withDefault(const Constant('sequence'))();
  IntColumn get queueVersion => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer()();

  @override
  String get tableName => 'playback_snapshot';

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Favorites extends Table {
  TextColumn get trackId => text().references(Tracks, #id)();
  IntColumn get addedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {trackId};
}

class Playlists extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class PlaylistItems extends Table {
  TextColumn get itemId => text()();
  TextColumn get playlistId => text().references(Playlists, #id)();
  TextColumn get trackId => text().references(Tracks, #id)();
  IntColumn get position => integer()();

  @override
  Set<Column<Object>> get primaryKey => {itemId};
}

@DataClassName('PlayHistoryRow')
class PlayHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get trackId => text().references(Tracks, #id)();
  IntColumn get playedAt => integer()();
  IntColumn get listenedMs => integer().withDefault(const Constant(0))();
}

@DriftDatabase(
  tables: [
    SettingsEntries,
    Sources,
    AudioFiles,
    Artists,
    Tracks,
    ScanJobs,
    PlaybackSnapshots,
    Favorites,
    Playlists,
    PlaylistItems,
    PlayHistory,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  AppDatabase.forTest(super.executor);

  late final LibraryDao libraryDao = LibraryDao(this);
  late final FavoriteDao favoriteDao = FavoriteDao(this);
  late final PlaylistDao playlistDao = PlaylistDao(this);
  late final HistoryDao historyDao = HistoryDao(this);

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'minusic',
      native: const DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory),
    );
  }

  /// Current Drift schema version. Backup documents stamp this value as
  /// `appSchemaVersion`; keep the two in sync through this constant.
  static const int currentSchemaVersion = 10;

  @override
  int get schemaVersion => currentSchemaVersion;

  /// Forces the database open (running migrations) so startup can surface
  /// a [DatabaseDowngradeException] as a prompt instead of failing later
  /// inside unrelated providers.
  Future<void> ensureOpen() async {
    await customSelect('SELECT 1').get();
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
      await _createLibraryIndexes();
      await _createFileTrackIndex();
      await _createCollectionIndexes();
      await _createBrowseIndexes();
    },
    onUpgrade: (migrator, from, to) async {
      // Drift routes downgrades through onUpgrade as well. Refuse to open
      // a newer database with an older schema: no writes, no crash loop,
      // the caller shows a "please update the app" prompt instead.
      if (from > to) {
        throw DatabaseDowngradeException(databaseVersion: from, appVersion: to);
      }
      await _upgradeStepByStep(migrator, from, to);
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      // Idempotent (IF NOT EXISTS): heals databases that reached v10
      // before the A5 index recreation existed, where the tracks
      // rebuild had dropped its indexes and no migration runs again.
      await _createLibraryIndexes();
    },
  );

  late final OnUpgrade _upgradeStepByStep = stepByStep(
    from1To2: (migrator, schema) async {
      await migrator.createTable(schema.sources);
      await migrator.createTable(schema.audioFiles);
      await migrator.createTable(schema.artists);
      await migrator.createTable(schema.tracks);
      await migrator.createTable(schema.genres);
      await migrator.createTable(schema.trackGenres);
      await migrator.createTable(schema.scanJobs);
      await _createLibraryIndexes();
    },
    from2To3: (migrator, schema) async {
      await migrator.createTable(schema.trackGenreTags);
    },
    from3To4: (migrator, schema) async {
      await migrator.createTable(schema.playbackSnapshot);
    },
    from4To5: (migrator, schema) async {
      await migrator.createTable(schema.favorites);
    },
    from5To6: (migrator, schema) async {
      await migrator.createTable(schema.playlists);
      await migrator.createTable(schema.playlistItems);
      await _createCollectionIndexes();
    },
    from6To7: (migrator, schema) async {
      await migrator.createTable(schema.playHistory);
      await migrator.createTable(schema.genreOverrides);
      await migrator.createTable(schema.genreAliases);
      await _createBrowseIndexes();
    },
    from7To8: (migrator, schema) async {
      await migrator.addColumn(schema.tracks, schema.tracks.albumSource);
      await migrator.addColumn(schema.tracks, schema.tracks.lyricsText);
      await migrator.addColumn(schema.tracks, schema.tracks.lyricsSource);
      await migrator.addColumn(schema.tracks, schema.tracks.lyricsFileName);
    },
    from8To9: (migrator, schema) async {
      await migrator.addColumn(schema.audioFiles, schema.audioFiles.trackId);
      await migrator.addColumn(schema.tracks, schema.tracks.scannedTitle);
      await migrator.addColumn(schema.tracks, schema.tracks.scannedArtistName);
      await migrator.addColumn(schema.tracks, schema.tracks.scannedAlbumName);
      await _createFileTrackIndex();
      // Merge split artists/tracks and backfill file->track links.
      await repairLegacyLibraryData(this);
    },
    from9To10: (migrator, schema) async {
      // v1.13 removes categories/genres entirely: drop their tables (and
      // with them the manual overrides, aliases and raw-tag rows).
      // Favorites, playlists, history, lyrics and manual metadata live in
      // other tables and are untouched. Children first for foreign keys.
      await migrator.deleteTable('genre_overrides');
      await migrator.deleteTable('genre_aliases');
      await migrator.deleteTable('track_genre_tags');
      await migrator.deleteTable('track_genres');
      await migrator.deleteTable('genres');
      // Rebuild tracks without the identity_key unique constraint so
      // duplicate-content copies can coexist as separate tracks.
      await migrator.alterTable(TableMigration(schema.tracks));
      // The rebuild drops every index on tracks (A5); recreate them,
      // including the plain identity index that replaces the lookup
      // the old UNIQUE constraint used to serve.
      await _createLibraryIndexes();
    },
  );

  Future<void> _createLibraryIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_audio_files_identity ON audio_files(identity_key)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tracks_primary_file ON tracks(primary_file_id)',
    );
    await customStatement('CREATE INDEX IF NOT EXISTS idx_tracks_artist ON tracks(artist_id)');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_tracks_identity ON tracks(identity_key)');
  }

  Future<void> _createFileTrackIndex() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_audio_files_track ON audio_files(track_id)',
    );
  }

  Future<void> _createBrowseIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_play_history_track ON play_history(track_id, played_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_play_history_time ON play_history(played_at DESC, id DESC)',
    );
  }

  Future<void> _createCollectionIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_playlist_items_position ON playlist_items(playlist_id, position)',
    );
  }

  Future<void> saveSetting(String key, String value) {
    return into(settingsEntries)
        .insertOnConflictUpdate(SettingsEntriesCompanion.insert(key: key, value: value));
  }

  Future<String?> readSetting(String key) async {
    final row = await (select(
      settingsEntries,
    )..where((setting) => setting.key.equals(key))).getSingleOrNull();
    return row?.value;
  }
}
