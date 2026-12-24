import 'package:drift/drift.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/backup/data/backup_file_gateway.dart';
import 'package:minusic/features/backup/domain/backup_codec.dart';
import 'package:minusic/features/backup/domain/backup_models.dart';

/// Reads the restorable user-data sets, validates a backup against the current
/// library, and performs the single safe replace transaction. This is the only
/// bulk writer of the five user-data sets during a restore; incremental edits
/// still go through each feature's repository (AGENTS.md 4.3).
abstract interface class BackupRepository {
  Future<BackupArtifact> exportBackup(String requestId, {bool safety});
  Future<RestorePreview> inspectBackup(String requestId, String uri);
  Future<BackupPayload> readCurrentPayload();
  Future<Set<String>> existingTrackIds();
  Future<List<String>> pendingSourceNames();

  /// Writes the current data to a user-chosen document. Returns null on cancel.
  Future<String?> writeSafetyBackup(String requestId);

  /// Replaces the five user-data sets in one transaction.
  Future<void> replaceUserData(BackupPayload payload);
}

class DriftBackupRepository implements BackupRepository {
  DriftBackupRepository({required AppDatabase database, required BackupFileGateway gateway})
    : _database = database,
      _gateway = gateway;

  final AppDatabase _database;
  final BackupFileGateway _gateway;

  @override
  Future<BackupArtifact> exportBackup(String requestId, {bool safety = false}) async {
    final payload = await readCurrentPayload();
    return BackupArtifact(
      content: BackupCodec.encode(payload),
      suggestedFilename: _filename(payload.createdAt, safety: safety),
      createdAt: payload.createdAt,
      counts: payload.counts,
    );
  }

  @override
  Future<String?> writeSafetyBackup(String requestId) async {
    final payload = await readCurrentPayload();
    return _gateway.createDocument(
      _filename(payload.createdAt, safety: true),
      BackupCodec.encode(payload),
    );
  }

  @override
  Future<RestorePreview> inspectBackup(String requestId, String uri) async {
    final raw = await _gateway.readDocument(uri);
    final payload = BackupCodec.decode(raw);
    final current = await readCurrentPayload();
    final present = await existingTrackIds();
    final unresolved = _referencedTracks(payload).difference(present).toList()..sort();
    return RestorePreview(
      payload: payload,
      backupCounts: payload.counts,
      currentCounts: current.counts,
      unresolvedTrackIds: unresolved,
      pendingSourceNames: await pendingSourceNames(),
      earliestPlayedAt: _edgePlayedAt(payload, newest: false),
      latestPlayedAt: _edgePlayedAt(payload, newest: true),
    );
  }

  @override
  Future<BackupPayload> readCurrentPayload() async {
    final favorites = (await _database.select(_database.favorites).get())
        .map((row) => FavoriteBackup(trackId: row.trackId, addedAtMs: row.addedAt))
        .toList();
    final playlists = (await _database.select(_database.playlists).get())
        .map(
          (row) => PlaylistBackup(
            id: row.id,
            name: row.name,
            createdAtMs: row.createdAt,
            updatedAtMs: row.updatedAt,
          ),
        )
        .toList();
    final items = (await _database.select(_database.playlistItems).get())
        .map(
          (row) => PlaylistItemBackup(
            itemId: row.itemId,
            playlistId: row.playlistId,
            trackId: row.trackId,
            position: row.position,
          ),
        )
        .toList();
    final overrides = (await _database.select(_database.genreOverrides).get())
        .map(
          (row) => GenreOverrideBackup(
            trackId: row.trackId,
            genreId: row.genreId,
            createdAtMs: row.createdAt,
          ),
        )
        .toList();
    final history = (await _database.select(_database.playHistory).get())
        .map(
          (row) => HistoryBackup(
            trackId: row.trackId,
            playedAtMs: row.playedAt,
            listenedMs: row.listenedMs,
          ),
        )
        .toList();
    final settings = (await _database.select(_database.settingsEntries).get())
        .map((row) => SettingBackup(key: row.key, value: row.value))
        .toList();
    return BackupPayload(
      createdAt: DateTime.now().toUtc(),
      favorites: favorites,
      playlists: playlists,
      playlistItems: items,
      genreOverrides: overrides,
      history: history,
      settings: settings,
    );
  }

  @override
  Future<void> replaceUserData(BackupPayload payload) {
    return _database.transaction(() async {
      await _database.delete(_database.favorites).go();
      await _database.delete(_database.playlistItems).go();
      await _database.delete(_database.playlists).go();
      await _database.delete(_database.genreOverrides).go();
      await _database.delete(_database.playHistory).go();
      await _database.delete(_database.settingsEntries).go();
      for (final p in payload.playlists) {
        await _database
            .into(_database.playlists)
            .insert(
              PlaylistsCompanion.insert(
                id: p.id,
                name: p.name,
                createdAt: p.createdAtMs,
                updatedAt: p.updatedAtMs,
              ),
            );
      }
      for (final i in payload.playlistItems) {
        await _database
            .into(_database.playlistItems)
            .insert(
              PlaylistItemsCompanion.insert(
                itemId: i.itemId,
                playlistId: i.playlistId,
                trackId: i.trackId,
                position: i.position,
              ),
            );
      }
      for (final f in payload.favorites) {
        await _database
            .into(_database.favorites)
            .insert(FavoritesCompanion.insert(trackId: f.trackId, addedAt: f.addedAtMs));
      }
      for (final g in payload.genreOverrides) {
        await _database
            .into(_database.genreOverrides)
            .insert(
              GenreOverridesCompanion.insert(
                trackId: g.trackId,
                genreId: g.genreId,
                createdAt: g.createdAtMs,
              ),
            );
      }
      for (final h in payload.history) {
        await _database
            .into(_database.playHistory)
            .insert(
              PlayHistoryCompanion.insert(
                trackId: h.trackId,
                playedAt: h.playedAtMs,
                listenedMs: Value(h.listenedMs),
              ),
            );
      }
      for (final s in payload.settings) {
        await _database
            .into(_database.settingsEntries)
            .insert(SettingsEntriesCompanion.insert(key: s.key, value: s.value));
      }
    });
  }

  @override
  Future<Set<String>> existingTrackIds() async {
    final rows = await _database
        .customSelect('SELECT id FROM tracks', readsFrom: {_database.tracks})
        .get();
    return rows.map((row) => row.read<String>('id')).toSet();
  }

  @override
  Future<List<String>> pendingSourceNames() async {
    final rows = await _database
        .customSelect(
          "SELECT display_name FROM sources WHERE status != 'online'",
          readsFrom: {_database.sources},
        )
        .get();
    return rows.map((row) => row.read<String>('display_name')).toList();
  }

  Set<String> _referencedTracks(BackupPayload payload) => <String>{
    ...payload.favorites.map((f) => f.trackId),
    ...payload.playlistItems.map((i) => i.trackId),
    ...payload.genreOverrides.map((g) => g.trackId),
    ...payload.history.map((h) => h.trackId),
  };

  DateTime? _edgePlayedAt(BackupPayload payload, {required bool newest}) {
    if (payload.history.isEmpty) return null;
    final values = payload.history.map((h) => h.playedAtMs);
    final edge = newest
        ? values.reduce((a, b) => a > b ? a : b)
        : values.reduce((a, b) => a < b ? a : b);
    return DateTime.fromMillisecondsSinceEpoch(edge);
  }

  static String _filename(DateTime createdAt, {bool safety = false}) {
    String two(int value) => value.toString().padLeft(2, '0');
    final local = createdAt.toLocal();
    final stamp =
        '${local.year}${two(local.month)}${two(local.day)}'
        '-${two(local.hour)}${two(local.minute)}${two(local.second)}';
    final tag = safety ? '.safety' : '';
    return 'minusic-$stamp$tag.json';
  }
}
