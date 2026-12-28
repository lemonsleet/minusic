import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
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

  /// Writes the safety snapshot to a user-chosen document. Null on cancel.
  Future<String?> writeSafetyBackup(String requestId, BackupPayload payload);

  /// Replaces the five user-data sets in one transaction, aborting if the
  /// current rows no longer match [expectedCurrent] (review C1).
  Future<void> replaceUserData(BackupPayload payload, {required BackupPayload expectedCurrent});
}

class DriftBackupRepository implements BackupRepository {
  DriftBackupRepository({required this._database, required this._gateway});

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
  Future<String?> writeSafetyBackup(String requestId, BackupPayload payload) {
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
  Future<BackupPayload> readCurrentPayload() {
    // One read transaction gives an internally consistent snapshot of all five
    // user-data sets plus settings, so the safety backup is never torn (C1).
    return _database.transaction(() async {
      final favorites =
          (await (_database.select(
                _database.favorites,
              )..orderBy([(row) => OrderingTerm.asc(row.trackId)])).get())
              .map((row) => FavoriteBackup(trackId: row.trackId, addedAtMs: row.addedAt))
              .toList();
      final playlists =
          (await (_database.select(
                _database.playlists,
              )..orderBy([(row) => OrderingTerm.asc(row.id)])).get())
              .map(
                (row) => PlaylistBackup(
                  id: row.id,
                  name: row.name,
                  createdAtMs: row.createdAt,
                  updatedAtMs: row.updatedAt,
                ),
              )
              .toList();
      final items =
          (await (_database.select(_database.playlistItems)..orderBy([
                    (row) => OrderingTerm.asc(row.playlistId),
                    (row) => OrderingTerm.asc(row.position),
                    (row) => OrderingTerm.asc(row.itemId),
                  ]))
                  .get())
              .map(
                (row) => PlaylistItemBackup(
                  itemId: row.itemId,
                  playlistId: row.playlistId,
                  trackId: row.trackId,
                  position: row.position,
                ),
              )
              .toList();
      final overrides =
          (await (_database.select(_database.genreOverrides)..orderBy([
                    (row) => OrderingTerm.asc(row.trackId),
                    (row) => OrderingTerm.asc(row.genreId),
                  ]))
                  .get())
              .map(
                (row) => GenreOverrideBackup(
                  trackId: row.trackId,
                  genreId: row.genreId,
                  createdAtMs: row.createdAt,
                ),
              )
              .toList();
      final history =
          (await (_database.select(
                _database.playHistory,
              )..orderBy([(row) => OrderingTerm.asc(row.id)])).get())
              .map(
                (row) => HistoryBackup(
                  id: row.id,
                  trackId: row.trackId,
                  playedAtMs: row.playedAt,
                  listenedMs: row.listenedMs,
                ),
              )
              .toList();
      final settings =
          (await (_database.select(
                _database.settingsEntries,
              )..orderBy([(row) => OrderingTerm.asc(row.key)])).get())
              .where((row) => !internalBackupSettingKeys.contains(row.key))
              .map(
                (row) =>
                    SettingBackup(key: row.key, value: row.value, schemaVersion: row.schemaVersion),
              )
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
    });
  }

  @override
  Future<void> replaceUserData(BackupPayload payload, {required BackupPayload expectedCurrent}) {
    return _database.transaction(() async {
      // Re-read inside the transaction and abort on any concurrent write.
      final current = await readCurrentPayload();
      if (!_payloadsEqual(current, expectedCurrent)) {
        throw const RestoreConcurrentModification();
      }
      await _database.delete(_database.favorites).go();
      await _database.delete(_database.playlistItems).go();
      await _database.delete(_database.playlists).go();
      await _database.delete(_database.genreOverrides).go();
      await _database.delete(_database.playHistory).go();
      // Only replace user-preference settings; keep device permission markers
      // (audio_permission_requested / notification_permission_requested) intact (N3).
      final existingSettings = await _database.select(_database.settingsEntries).get();
      for (final row in existingSettings) {
        if (internalBackupSettingKeys.contains(row.key)) continue;
        await (_database.delete(
          _database.settingsEntries,
        )..where((item) => item.key.equals(row.key))).go();
      }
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
                id: Value(h.id),
                trackId: h.trackId,
                playedAt: h.playedAtMs,
                listenedMs: Value(h.listenedMs),
              ),
            );
      }
      for (final s in payload.settings) {
        if (internalBackupSettingKeys.contains(s.key)) continue;
        await _database
            .into(_database.settingsEntries)
            .insert(
              SettingsEntriesCompanion.insert(
                key: s.key,
                value: s.value,
                schemaVersion: Value(s.schemaVersion),
              ),
            );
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
          // 待授权来源 includes both authorization states: revoked
          // (permission withdrawn) and removed (needs re-adding).
          "SELECT display_name FROM sources WHERE status IN ('revoked', 'removed')"
          ' ORDER BY display_name ASC',
          readsFrom: {_database.sources},
        )
        .get();
    return rows.map((row) => row.read<String>('display_name')).toList();
  }

  /// Compares only the user-data rows; createdAt is generated per read and is
  /// intentionally excluded so the same data is never reported as diverged.
  static bool _payloadsEqual(BackupPayload a, BackupPayload b) {
    return listEquals(a.favorites, b.favorites) &&
        listEquals(a.playlists, b.playlists) &&
        listEquals(a.playlistItems, b.playlistItems) &&
        listEquals(a.genreOverrides, b.genreOverrides) &&
        listEquals(a.history, b.history) &&
        listEquals(a.settings, b.settings);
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
