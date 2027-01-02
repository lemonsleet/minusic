import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/player/domain/playback_models.dart';

class DriftPlaybackSnapshotRepository implements PlaybackSnapshotRepository {
  DriftPlaybackSnapshotRepository(this._database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _database;
  static const _failedKey = 'playback.failedTrackIds';
  static const _failedRecordsKey = 'playback.failedTracks.v2';

  Future<Set<String>> readFailed() async => (await readFailedRecords()).keys.toSet();

  Future<Map<String, TrackFailureRecord>> readFailedRecords() async {
    final v2 = await _database.readSetting(_failedRecordsKey);
    if (v2 != null) {
      try {
        final decoded = jsonDecode(v2);
        if (decoded is Map) {
          final records = <String, TrackFailureRecord>{};
          decoded.forEach((key, value) {
            if (key is String && value is Map) {
              records[key] = TrackFailureRecord.fromJson(value.cast<String, Object?>());
            }
          });
          return records;
        }
      } on FormatException {
        return {};
      }
    }
    final legacy = await _database.readSetting(_failedKey);
    if (legacy == null) return {};
    try {
      final list = jsonDecode(legacy);
      if (list is List) {
        return {
          for (final id in list.whereType<String>())
            id: const TrackFailureRecord(
              reason: TrackFailureReason.decodeFailed,
              scope: TrackFailureScope.persistent,
              recordedAtMs: 0,
            ),
        };
      }
    } on FormatException {
      return {};
    }
    return {};
  }

  Future<void> saveFailed(Set<String> ids) => saveFailedRecords({
    for (final id in ids)
      id: const TrackFailureRecord(
        reason: TrackFailureReason.decodeFailed,
        scope: TrackFailureScope.persistent,
        recordedAtMs: 0,
      ),
  });

  /// Persists only [TrackFailureScope.persistent] records while keeping the
  /// legacy ID list synced for backward compatibility.
  Future<void> saveFailedRecords(Map<String, TrackFailureRecord> records) async {
    final persistent = <String, Map<String, Object?>>{
      for (final entry in records.entries)
        if (entry.value.scope == TrackFailureScope.persistent) entry.key: entry.value.toJson(),
    };
    await _database.saveSetting(_failedRecordsKey, jsonEncode(persistent));
    await _database.saveSetting(_failedKey, jsonEncode(persistent.keys.toList()));
  }

  /// Loads current file fingerprints for [trackIds] via their primary audio file.
  Future<Map<String, TrackFileFingerprint>> readTrackFingerprints(Iterable<String> trackIds) async {
    final ids = trackIds.toSet().toList(growable: false);
    if (ids.isEmpty) return const {};
    final query = _database.select(_database.tracks).join([
      innerJoin(
        _database.audioFiles,
        _database.audioFiles.id.equalsExp(_database.tracks.primaryFileId),
      ),
    ])..where(_database.tracks.id.isIn(ids));
    final rows = await query.get();
    return {
      for (final row in rows)
        row.readTable(_database.tracks).id: TrackFileFingerprint(
          availability: row.readTable(_database.audioFiles).availability,
          sizeBytes: row.readTable(_database.audioFiles).sizeBytes,
          mtimeMs: row.readTable(_database.audioFiles).mtimeMs,
        ),
    };
  }

  final DateTime Function() _clock;

  @override
  Future<PersistedPlayback?> read() async {
    final row = await (_database.select(
      _database.playbackSnapshots,
    )..where((snapshot) => snapshot.id.equals(1))).getSingleOrNull();
    if (row == null) return null;
    final queue = QueueSnapshot.decode(row.queueJson);
    return PersistedPlayback(
      snapshot: PlaybackSnapshot(
        currentTrackId: row.currentTrackId,
        status: PlaybackStatus.paused,
        positionMs: row.positionMs,
        durationMs: queue.current?.track.durationMs ?? 0,
        queueVersion: row.queueVersion,
        mode: PlaybackMode.values.byName(row.mode),
      ),
      queue: queue,
      updatedAt: row.updatedAt,
    );
  }

  @override
  Future<void> save(PlaybackSnapshot snapshot, QueueSnapshot queue) async {
    final updatedAt = _clock().millisecondsSinceEpoch;
    await _database.transaction(() async {
      final existing = await (_database.select(
        _database.playbackSnapshots,
      )..where((row) => row.id.equals(1))).getSingleOrNull();
      if (existing != null &&
          (existing.queueVersion > queue.version ||
              (existing.queueVersion == queue.version && existing.updatedAt > updatedAt))) {
        return;
      }
      await _database
          .into(_database.playbackSnapshots)
          .insertOnConflictUpdate(
            PlaybackSnapshotsCompanion.insert(
              id: const Value(1),
              currentTrackId: Value(snapshot.currentTrackId),
              positionMs: Value(snapshot.positionMs),
              queueJson: queue.encode(),
              mode: Value(queue.mode.name),
              queueVersion: Value(queue.version),
              updatedAt: updatedAt,
            ),
          );
    });
  }
}
