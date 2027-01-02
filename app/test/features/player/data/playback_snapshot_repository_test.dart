import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/data/playback_snapshot_repository.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/domain/queue_engine.dart';

Track track(String id) => Track(
  id: stableTrackIdForFile('media-store:$id'),
  title: 'Track $id',
  artistName: 'Artist',
  uri: 'content://audio/$id',
  availability: 'available',
  durationMs: 10000,
);

void main() {
  late AppDatabase database;
  late var now = 1000;
  late DriftPlaybackSnapshotRepository repository;

  setUp(() async {
    database = AppDatabase.forTest(NativeDatabase.memory());
    for (final id in ['a', 'b']) {
      await database.libraryDao.upsertAudio(
        ScannedAudio(
          source: const AudioSource(
            id: 'media-store',
            type: SourceType.mediaStore,
            uri: 'content://media/external/audio/media',
            displayName: 'Device',
          ),
          file: AudioFileIdentity(
            externalId: id,
            identityKey: id,
            uri: 'content://audio/$id',
            relativePath: '$id.mp3',
          ),
          metadata: AudioMetadata(title: 'Track $id', artistName: 'Artist', artistId: 'artist'),
        ),
      );
    }
    now = 1000;
    repository = DriftPlaybackSnapshotRepository(
      database,
      clock: () => DateTime.fromMillisecondsSinceEpoch(now),
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('failed tracks survive repository recreation and can be cleared', () async {
    await repository.saveFailed({'x', 'y'});
    final reopened = DriftPlaybackSnapshotRepository(database);
    expect(await reopened.readFailed(), {'x', 'y'});
    await reopened.saveFailed({});
    expect(await repository.readFailed(), isEmpty);
  });

  test('saveFailedRecords persists only persistent records and drops session errors', () async {
    await repository.saveFailedRecords({
      'perm': const TrackFailureRecord(
        reason: TrackFailureReason.unsupportedFormat,
        scope: TrackFailureScope.persistent,
        recordedAtMs: 123,
        sizeBytes: 4096,
        mtimeMs: 999,
      ),
      'temp': const TrackFailureRecord(
        reason: TrackFailureReason.ioTemporary,
        scope: TrackFailureScope.session,
        recordedAtMs: 456,
      ),
    });
    final reopened = DriftPlaybackSnapshotRepository(database);
    final loaded = await reopened.readFailedRecords();
    expect(loaded.keys, {'perm'});
    expect(loaded['perm']!.reason, TrackFailureReason.unsupportedFormat);
    expect(loaded['perm']!.scope, TrackFailureScope.persistent);
    expect(loaded['perm']!.sizeBytes, 4096);
    expect(loaded['perm']!.mtimeMs, 999);
    expect(await reopened.readFailed(), {'perm'});
  });

  test('readTrackFingerprints returns availability and file metadata', () async {
    final trackA = stableTrackIdForFile('media-store:a');
    final fingerprints = await repository.readTrackFingerprints([trackA]);
    expect(fingerprints[trackA]?.availability, 'available');
  });

  test('schema v10 persists a paused snapshot and restores its queue', () async {
    final queue = QueueEngine()
      ..replaceSource([track('a'), track('b')], stableTrackIdForFile('media-store:b'));
    queue.setMode(PlaybackMode.list);
    final snapshot = PlaybackSnapshot(
      currentTrackId: stableTrackIdForFile('media-store:b'),
      status: PlaybackStatus.playing,
      positionMs: 2345,
      durationMs: 10000,
      queueVersion: queue.snapshot.version,
      mode: PlaybackMode.list,
    );

    await repository.save(snapshot, queue.snapshot);
    final restored = await repository.read();

    expect(database.schemaVersion, 10);
    expect(restored!.snapshot.status, PlaybackStatus.paused);
    expect(restored.snapshot.positionMs, 2345);
    expect(restored.queue.current!.track.id, stableTrackIdForFile('media-store:b'));
    expect(restored.queue.mode, PlaybackMode.list);
  });

  test('an older queue version cannot overwrite newer playback state', () async {
    final oldQueue = QueueEngine()
      ..replaceSource([track('a')], stableTrackIdForFile('media-store:a'));
    final newQueue = QueueEngine.fromSnapshot(oldQueue.snapshot)..appendQueue(track('x'));
    await repository.save(
      PlaybackSnapshot(
        currentTrackId: stableTrackIdForFile('media-store:a'),
        positionMs: 500,
        queueVersion: newQueue.snapshot.version,
      ),
      newQueue.snapshot,
    );
    now = 2000;

    await repository.save(
      PlaybackSnapshot(
        currentTrackId: stableTrackIdForFile('media-store:a'),
        positionMs: 9999,
        queueVersion: oldQueue.snapshot.version,
      ),
      oldQueue.snapshot,
    );
    final restored = await repository.read();

    expect(restored!.queue.version, newQueue.snapshot.version);
    expect(restored.snapshot.positionMs, 500);
    expect(restored.queue.manual.single.track.id, stableTrackIdForFile('media-store:x'));
  });
}
