import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/player/data/playback_snapshot_repository.dart';
import 'package:minusic/features/player/domain/playback_engine.dart';
import 'package:minusic/features/player/domain/queue_engine.dart';

class UnsupportedAudioDeletion implements Exception {}

class TrackRemoval {
  TrackRemoval(this.db, this.engine);
  final AppDatabase db;
  final PlaybackEngine engine;
  static const _channel = MethodChannel('local_music/library');

  Future<bool> run(Set<String> ids, {required bool files, String? playlistId}) async {
    if (playlistId != null && !files) {
      await db.playlistDao.deletePlaylist(playlistId);
      return true;
    }
    if (ids.isEmpty) return false;
    if (files) {
      if (ids.length > 2000) throw UnsupportedAudioDeletion();
      final uris = <String>{};
      for (final batch in _chunks(ids)) {
        final query = db.select(db.tracks).join([
          innerJoin(db.audioFiles, db.audioFiles.id.equalsExp(db.tracks.primaryFileId)),
        ])..where(db.tracks.id.isIn(batch));
        final rows = await query.get();
        if (rows.length != batch.length) throw UnsupportedAudioDeletion();
        for (final row in rows) {
          final file = row.readTable(db.audioFiles);
          if (file.availability != 'available' ||
              !RegExp(r'^content://media/external/audio/media/[0-9]+$').hasMatch(file.uri)) {
            throw UnsupportedAudioDeletion();
          }
          uris.add(file.uri);
        }
      }
      // Never edit the queue or the database before the system has approved.
      try {
        if (await _channel.invokeMethod<bool>('requestAudioDeletion', uris.toList()) != true) {
          return false;
        }
      } on PlatformException catch (e) {
        if (e.code == 'unsupported') throw UnsupportedAudioDeletion();
        rethrow;
      }
    }

    // Remove the current entry last so a deleted successor never starts.
    final queue = engine.queueSnapshot;
    final targets = QueueEngine.fromSnapshot(queue).displayEntries
        .where((e) => ids.contains(e.track.id))
        .toList();
    for (final entry in [
      ...targets.where((e) => e.entryId != queue.current?.entryId),
      ...targets.where((e) => e.entryId == queue.current?.entryId),
    ]) {
      await engine.removeQueueEntry('remove-${entry.entryId}', entry.entryId);
    }
    await db.transaction(() async {
      final snapshots = DriftPlaybackSnapshotRepository(db);
      final prior = await snapshots.read();
      if (prior != null &&
          (ids.contains(prior.snapshot.currentTrackId) ||
              QueueEngine.fromSnapshot(prior.queue).displayEntries
                  .any((e) => ids.contains(e.track.id)))) {
        await db.delete(db.playbackSnapshots).go();
        if (engine.queueSnapshot.current != null) {
          await snapshots.save(engine.snapshot, engine.queueSnapshot);
        }
      }
      for (final batch in _chunks(ids)) {
        await (db.delete(db.favorites)..where((r) => r.trackId.isIn(batch))).go();
        await (db.delete(db.playlistItems)..where((r) => r.trackId.isIn(batch))).go();
        await (db.delete(db.playHistory)..where((r) => r.trackId.isIn(batch))).go();
        final tracks = await (db.select(db.tracks)..where((r) => r.id.isIn(batch))).get();
        final primary = tracks.map((r) => r.primaryFileId).toList();
        final owned = await (db.select(db.audioFiles)..where((r) => r.trackId.isIn(batch))).get();
        // Break the circular foreign key before removing track and file rows.
        await (db.update(db.audioFiles)..where((r) => r.trackId.isIn(batch))).write(
          const AudioFilesCompanion(trackId: Value(null)),
        );
        await (db.delete(db.tracks)..where((r) => r.id.isIn(batch))).go();
        for (final files in _chunks({...primary, ...owned.map((r) => r.id)})) {
          await (db.delete(db.audioFiles)..where((r) => r.id.isIn(files))).go();
        }
      }
      if (playlistId != null) await db.playlistDao.deletePlaylist(playlistId);
    });
    return true;
  }

  Iterable<List<String>> _chunks(Set<String> values) sync* {
    final list = values.toList();
    for (var i = 0; i < list.length; i += 400) {
      yield list.sublist(i, (i + 400).clamp(0, list.length));
    }
  }
}
