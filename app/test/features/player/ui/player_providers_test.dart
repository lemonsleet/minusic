import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_engine.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/ui/player_providers.dart';

Track _track(String id) => Track(
  id: id,
  title: '歌曲$id',
  artistName: '歌手',
  uri: 'content://audio/$id',
  availability: 'available',
  durationMs: 180000,
);

QueueEntry _entry(String entryId, String trackId) =>
    QueueEntry(entryId: entryId, track: _track(trackId));

class _Engine implements PlaybackEngine {
  QueueSnapshot queue = QueueSnapshot(
    source: [_entry('s1', '1'), _entry('s2', '1')],
    originalSource: [_entry('s1', '1'), _entry('s2', '1')],
    manual: const [],
    current: _entry('s1', '1'),
    sourceCursor: 0,
    manualSerial: 0,
    mode: PlaybackMode.sequence,
    version: 1,
  );
  final calls = <String>[];

  @override
  PlaybackSnapshot get snapshot =>
      PlaybackSnapshot(currentTrackId: '1', currentEntryId: queue.current?.entryId);
  @override
  Track? get currentTrack => null;
  @override
  QueueSnapshot get queueSnapshot => queue;
  @override
  String? get currentEntryId => queue.current?.entryId;
  @override
  Stream<PlaybackSnapshot> watchSnapshot() => const Stream.empty();
  @override
  Future<PlaybackSnapshot> playExplicit(String requestId) async {
    calls.add('play');
    return snapshot;
  }

  @override
  Future<PlaybackSnapshot> pauseExplicit(String requestId) async {
    calls.add('pause');
    return snapshot;
  }

  @override
  Future<PlaybackSnapshot> jumpToEntry(String requestId, String entryId) async {
    calls.add('jump:$entryId');
    return snapshot;
  }

  @override
  Future<QueueRemoveResult> removeQueueEntry(String requestId, String entryId) async {
    calls.add('remove:$entryId');
    return QueueRemoveResult(removed: true, removedCurrent: false, snapshot: snapshot);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('loadQueueEntries reads the live engine queue, not a stale copy', () async {
    final engine = _Engine();
    final container = ProviderContainer(
      overrides: [playbackEngineProvider.overrideWith((ref) async => engine)],
    );
    addTearDown(container.dispose);
    await container.read(playbackEngineProvider.future);
    final controller = container.read(playerUiControllerProvider.notifier);

    var loaded = controller.loadQueueEntries();
    expect(loaded.entries.map((e) => e.entryId), ['s1', 's2']);
    expect(loaded.currentEntryId, 's1');

    // Natural advancement / removal in the engine is visible immediately,
    // including which duplicate copy is current.
    engine.queue = QueueSnapshot(
      source: [_entry('s2', '1')],
      originalSource: [_entry('s2', '1')],
      manual: const [],
      current: _entry('s2', '1'),
      sourceCursor: 0,
      manualSerial: 0,
      mode: PlaybackMode.sequence,
      version: 2,
    );
    loaded = controller.loadQueueEntries();
    expect(loaded.entries.map((e) => e.entryId), ['s2']);
    expect(loaded.currentEntryId, 's2');
  });

  test('queueDisplayEntries puts manual segment before source when cursor is -1', () {
    // Manual entry playing and the source entry under the cursor was
    // removed, so the cursor stepped back to -1: display order is
    // manual current, remaining manual entries, then the whole source
    // (matching QueueEngine.displayEntries, not source-first).
    final queue = QueueSnapshot(
      source: [_entry('s2', '2'), _entry('s3', '3')],
      originalSource: [_entry('s2', '2'), _entry('s3', '3')],
      manual: [_entry('m2', '5')],
      current: _entry('m1', '4'),
      sourceCursor: -1,
      manualSerial: 2,
      mode: PlaybackMode.sequence,
      version: 3,
    );
    expect(queueDisplayEntries(queue).map((e) => e.entryId), ['m1', 'm2', 's2', 's3']);
  });

  test('queue pick/remove and explicit play/pause delegate by entryId', () async {
    final engine = _Engine();
    final container = ProviderContainer(
      overrides: [playbackEngineProvider.overrideWith((ref) async => engine)],
    );
    addTearDown(container.dispose);
    await container.read(playbackEngineProvider.future);
    final controller = container.read(playerUiControllerProvider.notifier);

    await controller.playQueueEntry(_entry('s2', '1'));
    await controller.removeQueueEntry(_entry('s1', '1'));
    await controller.playExplicit();
    await controller.pauseExplicit();
    expect(engine.calls, ['jump:s2', 'remove:s1', 'play', 'pause']);
  });
}
