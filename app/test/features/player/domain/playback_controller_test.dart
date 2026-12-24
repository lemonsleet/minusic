import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/domain/playback_audio_gateway.dart';
import 'package:minusic/features/player/domain/playback_controller.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/domain/queue_engine.dart';

Track track(String id) => Track(
  id: id,
  title: 'Track $id',
  artistName: 'Artist',
  uri: 'content://audio/$id',
  availability: 'available',
  durationMs: 10000,
);

class FakeTrackResolver implements PlaybackTrackResolver {
  final tracks = <String, Track>{
    for (final id in ['a', 'b', 'x', 'y']) id: track(id),
  };

  @override
  Future<Track?> findById(String trackId) async => tracks[trackId];

  @override
  Future<List<Track>> loadQueue(TrackQuery query) async => [tracks['a']!, tracks['b']!];
}

class FakeNotificationPermission implements PlaybackNotificationPermission {
  FakeNotificationPermission(this.granted);

  final bool granted;
  var calls = 0;

  @override
  Future<bool> ensureForPlayback() async {
    calls += 1;
    return granted;
  }
}

class FakeSnapshotRepository implements PlaybackSnapshotRepository {
  PersistedPlayback? stored;
  final saves = <PersistedPlayback>[];

  @override
  Future<PersistedPlayback?> read() async => stored;

  @override
  Future<void> save(PlaybackSnapshot snapshot, QueueSnapshot queue) async {
    stored = PersistedPlayback(snapshot: snapshot, queue: queue, updatedAt: saves.length + 1);
    saves.add(stored!);
  }
}

class LoadCall {
  const LoadCall(this.track, this.requestId, this.queueVersion, this.initialPositionMs);

  final Track track;
  final String requestId;
  final int queueVersion;
  final int initialPositionMs;
}

class FakeAudioGateway implements PlaybackAudioGateway {
  final _events = StreamController<PlaybackAudioEvent>.broadcast(sync: true);
  final loadCalls = <LoadCall>[];
  final _pendingLoads = <String, Completer<int>>{};
  final failingTracks = <String>{};
  final discardCalls = <String>[];
  final seekCalls = <int>[];
  var playCalls = 0;
  var pauseCalls = 0;
  var deferLoads = false;

  @override
  Stream<PlaybackAudioEvent> get events => _events.stream;

  @override
  Future<int> load({
    required Track track,
    required String requestId,
    required int queueVersion,
    int initialPositionMs = 0,
    bool playAfterLoad = true,
  }) {
    loadCalls.add(LoadCall(track, requestId, queueVersion, initialPositionMs));
    if (deferLoads) {
      final completer = Completer<int>();
      _pendingLoads[requestId] = completer;
      return completer.future;
    }
    if (failingTracks.contains(track.id)) return Future.error(Exception('decode'));
    return Future.value(track.durationMs ?? 0);
  }

  void completeLoad(String requestId, {bool fail = false}) {
    final completer = _pendingLoads.remove(requestId)!;
    if (fail) {
      completer.completeError(Exception('decode'));
    } else {
      completer.complete(10000);
    }
  }

  void emit(PlaybackAudioEvent event) => _events.add(event);

  @override
  Future<void> play(String requestId, int queueVersion) async {
    playCalls += 1;
  }

  @override
  Future<void> pause(String requestId, int queueVersion) async {
    pauseCalls += 1;
  }

  @override
  Future<void> seek(String requestId, int queueVersion, int positionMs) async {
    seekCalls.add(positionMs);
  }

  @override
  Future<void> retag(String requestId, int queueVersion) async {}

  @override
  Future<void> discard(String requestId) async {
    discardCalls.add(requestId);
  }

  @override
  Future<void> dispose() async {
    await _events.close();
  }
}

PlaybackAudioEvent event(
  PlaybackAudioEventType type,
  String requestId,
  int version,
  String trackId, {
  int positionMs = 0,
}) => PlaybackAudioEvent(
  type: type,
  requestId: requestId,
  queueVersion: version,
  trackId: trackId,
  positionMs: positionMs,
);

void main() {
  late FakeTrackResolver resolver;
  late FakeAudioGateway audio;
  late FakeSnapshotRepository store;
  late FakeNotificationPermission notifications;
  late PlaybackController controller;

  setUp(() {
    resolver = FakeTrackResolver();
    audio = FakeAudioGateway();
    store = FakeSnapshotRepository();
    notifications = FakeNotificationPermission(true);
    controller = PlaybackController(
      trackResolver: resolver,
      audioGateway: audio,
      snapshotRepository: store,
      notificationPermission: notifications,
    );
  });

  tearDown(() async {
    await controller.dispose();
  });

  test('play loads the selected source and reports one playing snapshot', () async {
    final snapshot = await controller.play('r1', 'a', const TrackQuery());

    expect(snapshot.currentTrackId, 'a');
    expect(snapshot.status, PlaybackStatus.playing);
    expect(snapshot.queueVersion, 1);
    expect(audio.loadCalls.single.requestId, 'r1');
    expect(audio.playCalls, 1);
    expect(notifications.calls, 1);
    expect(store.saves, isNotEmpty);
  });

  test('an older load cannot replace the latest track or queue', () async {
    audio.deferLoads = true;
    final first = controller.play('r1', 'a', const TrackQuery());
    await pumpEventQueue();
    final second = controller.play('r2', 'b', const TrackQuery());
    await pumpEventQueue();

    audio.completeLoad('r2');
    await second;
    audio.completeLoad('r1');
    await first;

    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.requestId, 'r2');
    expect(audio.discardCalls, contains('r1'));
  });

  test('decode failure keeps the last successfully playing track', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.failingTracks.add('b');

    final failed = await controller.play('r2', 'b', const TrackQuery());

    expect(failed.currentTrackId, 'a');
    expect(failed.status, PlaybackStatus.playing);
    expect(failed.error, 'decode_failed');
  });

  test('stale audio events are ignored', () async {
    await controller.play('r1', 'a', const TrackQuery());
    await controller.play('r2', 'b', const TrackQuery());

    audio.emit(event(PlaybackAudioEventType.position, 'r1', 1, 'a', positionMs: 9000));
    expect(controller.snapshot.positionMs, 0);
    audio.emit(event(PlaybackAudioEventType.position, 'r2', 1, 'b', positionMs: 1200));
    expect(controller.snapshot.positionMs, 1200);
  });

  test('notification denial does not block playback and is exposed for inline UI', () async {
    notifications = FakeNotificationPermission(false);
    controller = PlaybackController(
      trackResolver: resolver,
      audioGateway: audio,
      snapshotRepository: store,
      notificationPermission: notifications,
    );

    final snapshot = await controller.play('r1', 'a', const TrackQuery());

    expect(snapshot.status, PlaybackStatus.playing);
    expect(snapshot.notificationDenied, isTrue);
  });

  test('previous over three seconds seeks instead of loading another track', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.emit(event(PlaybackAudioEventType.position, 'r1', 1, 'a', positionMs: 4000));

    await controller.previous('r2');

    expect(audio.seekCalls, [0]);
    expect(audio.loadCalls.length, 1);
    expect(controller.snapshot.currentTrackId, 'a');
  });

  test('previous within three seconds loads the previous source track', () async {
    await controller.play('r1', 'a', const TrackQuery());
    await controller.next('r2');
    await controller.previous('r3');

    expect(controller.snapshot.currentTrackId, 'a');
    expect(audio.loadCalls.last.track.id, 'a');
  });

  test('restore is paused and first resume restores the saved position', () async {
    final queue = QueueEngine()..replaceSource([track('a'), track('b')], 'b');
    store.stored = PersistedPlayback(
      snapshot: PlaybackSnapshot(
        currentTrackId: 'b',
        status: PlaybackStatus.playing,
        positionMs: 1234,
        durationMs: 10000,
        queueVersion: queue.snapshot.version,
      ),
      queue: queue.snapshot,
      updatedAt: 1,
    );

    await controller.restore();
    expect(controller.snapshot.status, PlaybackStatus.paused);
    expect(controller.snapshot.positionMs, 1234);
    await controller.togglePlayPause('r1');

    expect(audio.loadCalls.single.initialPositionMs, 1234);
    expect(controller.snapshot.status, PlaybackStatus.playing);
  });

  test('output disconnection pauses and exposes device lost', () async {
    await controller.play('r1', 'a', const TrackQuery());

    audio.emit(event(PlaybackAudioEventType.deviceLost, 'r1', 1, 'a'));
    await pumpEventQueue();

    expect(audio.pauseCalls, 1);
    expect(controller.snapshot.status, PlaybackStatus.deviceLost);
  });

  test('focus return resumes only an interruption pause, never a user pause', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.emit(event(PlaybackAudioEventType.focusLost, 'r1', 1, 'a'));
    await pumpEventQueue();
    audio.emit(event(PlaybackAudioEventType.focusRegained, 'r1', 1, 'a'));
    await pumpEventQueue();
    expect(audio.playCalls, 2);

    await controller.togglePlayPause('r2');
    final playsAfterUserPause = audio.playCalls;
    audio.emit(event(PlaybackAudioEventType.focusRegained, 'r2', 1, 'a'));
    await pumpEventQueue();
    expect(audio.playCalls, playsAfterUserPause);
    expect(controller.snapshot.status, PlaybackStatus.paused);
  });

  test('single repeat seeks on natural completion only', () async {
    await controller.play('r1', 'a', const TrackQuery());
    await controller.setMode('r2', PlaybackMode.one);
    final playsBeforeCompletion = audio.playCalls;

    audio.emit(event(PlaybackAudioEventType.completed, 'r2', 2, 'a'));
    await pumpEventQueue();

    expect(controller.snapshot.currentTrackId, 'a');
    expect(audio.seekCalls, contains(0));
    expect(audio.playCalls, playsBeforeCompletion + 1);
  });

  test('manual queue edits advance through public queue service', () async {
    await controller.play('r1', 'a', const TrackQuery());
    await controller.appendQueue('x');
    await controller.queueNext('y');

    await controller.next('r2');
    expect(controller.snapshot.currentTrackId, 'y');
    await controller.next('r3');
    expect(controller.snapshot.currentTrackId, 'x');
    await controller.next('r4');
    expect(controller.snapshot.currentTrackId, 'b');
  });

  test('position progress persists at five second intervals', () async {
    await controller.play('r1', 'a', const TrackQuery());
    final savesAfterPlay = store.saves.length;

    audio.emit(event(PlaybackAudioEventType.position, 'r1', 1, 'a', positionMs: 1000));
    expect(store.saves.length, savesAfterPlay);
    audio.emit(event(PlaybackAudioEventType.position, 'r1', 1, 'a', positionMs: 5000));

    expect(store.saves.length, savesAfterPlay + 1);
    expect(store.stored!.snapshot.positionMs, 5000);
  });

  test('next at the sequence end pauses the active player', () async {
    await controller.play('r1', 'a', const TrackQuery());
    await controller.next('r2');
    final pausesBeforeEnd = audio.pauseCalls;

    await controller.next('r3');

    expect(audio.pauseCalls, pausesBeforeEnd + 1);
    expect(controller.snapshot.status, PlaybackStatus.paused);
  });
}
