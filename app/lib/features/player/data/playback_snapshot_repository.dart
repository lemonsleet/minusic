import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/player/domain/playback_models.dart';

class DriftPlaybackSnapshotRepository implements PlaybackSnapshotRepository {
  DriftPlaybackSnapshotRepository(this._database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _database;
  static const _failedKey = 'playback.failedTrackIds';
  Future<Set<String>> readFailed() async {
    final value = await _database.readSetting(_failedKey);
    if (value == null) return {};
    try {
      final list = jsonDecode(value);
      if (list is List) return list.whereType<String>().toSet();
    } on FormatException {
      return {};
    }
    return {};
  }

  Future<void> saveFailed(Set<String> ids) =>
      _database.saveSetting(_failedKey, jsonEncode(ids.toList()));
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
