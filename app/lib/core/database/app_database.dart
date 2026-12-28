import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:minusic/features/collections/data/favorite_dao.dart';
import 'package:minusic/features/collections/data/history_dao.dart';
import 'package:minusic/features/collections/data/playlist_dao.dart';
import 'package:minusic/features/library/data/library_dao.dart';
import 'package:minusic/features/library/data/preset_genres.dart';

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
  TextColumn get identityKey => text().unique()();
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

class Genres extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  BoolColumn get isPreset => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class TrackGenres extends Table {
  TextColumn get trackId => text().references(Tracks, #id)();
  TextColumn get genreId => text().references(Genres, #id)();
  TextColumn get origin => text()();
  TextColumn get rawTagValue => text()();

  @override
  Set<Column<Object>> get primaryKey => {trackId, genreId, origin};
}

class TrackGenreTags extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get trackId => text().references(Tracks, #id)();
  TextColumn get genreId => text().references(Genres, #id)();
  TextColumn get rawTagValue => text()();
  IntColumn get position => integer()();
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

class GenreOverrides extends Table {
  TextColumn get trackId => text().references(Tracks, #id)();
  TextColumn get genreId => text().references(Genres, #id)();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {trackId, genreId};
}

class GenreAliases extends Table {
  TextColumn get alias => text()();
  TextColumn get genreId => text().references(Genres, #id)();

  @override
  Set<Column<Object>> get primaryKey => {alias};
}

@DriftDatabase(
  tables: [
    SettingsEntries,
    Sources,
    AudioFiles,
    Artists,
    Tracks,
    Genres,
    TrackGenres,
    TrackGenreTags,
    ScanJobs,
    PlaybackSnapshots,
    Favorites,
    Playlists,
    PlaylistItems,
    PlayHistory,
    GenreOverrides,
    GenreAliases,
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
  static const int currentSchemaVersion = 9;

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
      await _createRawTagIndex();
      await _createCollectionIndexes();
      await _createBrowseIndexes();
      await seedBrowseDefaults();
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
      await _createRawTagIndex();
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
      await seedBrowseDefaults();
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
  );

  Future<void> _createLibraryIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_audio_files_identity ON audio_files(identity_key)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tracks_primary_file ON tracks(primary_file_id)',
    );
    await customStatement('CREATE INDEX IF NOT EXISTS idx_tracks_artist ON tracks(artist_id)');
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_track_genres_track ON track_genres(track_id, genre_id)',
    );
  }

  Future<void> _createFileTrackIndex() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_audio_files_track ON audio_files(track_id)',
    );
  }

  Future<void> _createRawTagIndex() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_track_genre_tags_track ON track_genre_tags(track_id, position)',
    );
  }

  Future<void> _createBrowseIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_play_history_track ON play_history(track_id, played_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_play_history_time ON play_history(played_at DESC, id DESC)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_genre_overrides_track ON genre_overrides(track_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_genre_overrides_genre ON genre_overrides(genre_id, track_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_track_genres_genre ON track_genres(genre_id, track_id)',
    );
  }

  /// Seeds the approved preset categories and their explicit tag aliases.
  /// Idempotent so it can run on create, on upgrade, and after a restore.
  Future<void> seedBrowseDefaults() async {
    for (final preset in presetGenres) {
      await into(genres).insertOnConflictUpdate(
        GenresCompanion.insert(
          id: preset.id,
          name: preset.name,
          isPreset: const Value(true),
          sortOrder: Value(preset.sortOrder),
        ),
      );
    }
    await into(genres).insertOnConflictUpdate(
      GenresCompanion.insert(
        id: unclassifiedGenreId,
        name: '未分类',
        isPreset: const Value(false),
        sortOrder: const Value(9999),
      ),
    );
    for (final entry in presetGenreAliases.entries) {
      await into(genreAliases).insertOnConflictUpdate(
        GenreAliasesCompanion.insert(alias: entry.key, genreId: entry.value),
      );
    }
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
