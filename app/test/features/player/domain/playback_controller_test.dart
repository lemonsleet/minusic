import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/domain/playback_audio_gateway.dart';
import 'package:minusic/features/player/domain/playback_controller.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/domain/play_history_tracker.dart';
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
  Completer<void>? saveGate;

  @override
  Future<PersistedPlayback?> read() async => stored;

  @override
  Future<void> save(PlaybackSnapshot snapshot, QueueSnapshot queue) async {
    final gate = saveGate;
    if (gate != null) await gate.future;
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
  final pauseImmediateFlags = <bool>[];
  var deferLoads = false;
  var failSeek = false;
  var deferRetag = false;
  final retagGates = <Completer<void>>[];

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
  Future<void> pause(String requestId, int queueVersion, {bool immediate = false}) async {
    pauseCalls += 1;
    pauseImmediateFlags.add(immediate);
  }

  @override
  Future<void> seek(String requestId, int queueVersion, int positionMs) async {
    seekCalls.add(positionMs);
    if (failSeek) throw StateError('seek_failed');
  }

  @override
  Future<void> retag(String requestId, int queueVersion) async {
    if (deferRetag) {
      final gate = Completer<void>();
      retagGates.add(gate);
      await gate.future;
    }
  }

  void completeRetag(int index) => retagGates[index].complete();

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
    await pumpEventQueue();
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
    expect(audio.pauseImmediateFlags, [true]);
    expect(controller.snapshot.status, PlaybackStatus.deviceLost);
  });

  test('focus return resumes only an interruption pause, never a user pause', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.emit(event(PlaybackAudioEventType.focusLost, 'r1', 1, 'a'));
    await pumpEventQueue();
    expect(audio.pauseImmediateFlags, [true]);
    audio.emit(event(PlaybackAudioEventType.focusRegained, 'r1', 1, 'a'));
    await pumpEventQueue();
    expect(audio.playCalls, 2);

    await controller.togglePlayPause('r2');
    expect(audio.pauseImmediateFlags, [true, false]);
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

  test('single repeat starts a new history session for the same queue entry', () async {
    final recorded = <int>[];
    controller = PlaybackController(
      trackResolver: resolver,
      audioGateway: audio,
      snapshotRepository: store,
      notificationPermission: notifications,
      history: PlayHistoryTracker(record: (_, listenedMs) async => recorded.add(listenedMs)),
    );
    await controller.play('r1', 'a', const TrackQuery());
    await controller.setMode('r2', PlaybackMode.one);
    for (var second = 1; second <= 5; second += 1) {
      audio.emit(event(PlaybackAudioEventType.position, 'r2', 2, 'a', positionMs: second * 1000));
    }
    expect(recorded, hasLength(1));

    audio.emit(event(PlaybackAudioEventType.completed, 'r2', 2, 'a'));
    await pumpEventQueue();
    final replayRequest = controller.snapshot.requestId;
    final replayVersion = controller.snapshot.queueVersion;
    for (var second = 1; second <= 5; second += 1) {
      audio.emit(
        event(
          PlaybackAudioEventType.position,
          replayRequest,
          replayVersion,
          'a',
          positionMs: second * 1000,
        ),
      );
    }

    expect(recorded, hasLength(2));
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

  test('playTracks selects and advances past duplicate playlist entries', () async {
    final snapshot = await controller.playTracks(
      'r1',
      [track('a'), track('a'), track('b')],
      'a',
      entryIds: ['item-1', 'item-2', 'item-3'],
      selectedEntryId: 'item-2',
    );

    expect(snapshot.currentTrackId, 'a');
    expect(snapshot.error, isNull);
    await controller.next('r2');
    expect(controller.snapshot.currentTrackId, 'b');
    expect(audio.loadCalls.map((call) => call.track.id), ['a', 'b']);
  });

  test('position progress persists at five second intervals', () async {
    await controller.play('r1', 'a', const TrackQuery());
    await pumpEventQueue(times: 20);
    final savesAfterPlay = store.saves.length;

    audio.emit(event(PlaybackAudioEventType.position, 'r1', 1, 'a', positionMs: 1000));
    expect(store.saves.length, savesAfterPlay);
    audio.emit(event(PlaybackAudioEventType.position, 'r1', 1, 'a', positionMs: 5000));
    await pumpEventQueue(times: 20);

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

  test('manual edits during loading are rebased into the candidate queue', () async {
    audio.deferLoads = true;
    final playing = controller.play('r1', 'b', const TrackQuery());
    await pumpEventQueue();
    await controller.appendQueue('x');
    await controller.queueNext('y');
    final versionAfterEdits = controller.snapshot.queueVersion;
    audio.completeLoad('r1');
    audio.deferLoads = false;

    await playing;
    await controller.next('r2');
    expect(controller.snapshot.currentTrackId, 'y');
    await controller.next('r3');
    expect(controller.snapshot.currentTrackId, 'x');
    expect(controller.snapshot.queueVersion, greaterThanOrEqualTo(versionAfterEdits));
  });

  test('natural decode failure advances to a playable track once', () async {
    await controller.play('r1', 'a', const TrackQuery());
    await controller.appendQueue('x');
    audio.failingTracks.add('x');

    audio.emit(event(PlaybackAudioEventType.completed, 'r1', 2, 'a'));
    await pumpEventQueue();

    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.playing);
    expect(audio.loadCalls.map((call) => call.track.id), ['a', 'x', 'b']);
  });

  test('natural failures inspect a looping queue at most once per entry', () async {
    await controller.play('r1', 'a', const TrackQuery());
    await controller.setMode('r2', PlaybackMode.list);
    audio.failingTracks.add('b');
    audio.failingTracks.add('a');

    audio.emit(event(PlaybackAudioEventType.completed, 'r2', 2, 'a'));
    await pumpEventQueue();

    expect(controller.snapshot.status, PlaybackStatus.paused);
    expect(audio.loadCalls.length, 2);
  });

  test('dispose flushes pending saves and persists a final paused position', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.emit(event(PlaybackAudioEventType.position, 'r1', 1, 'a', positionMs: 1250));
    final gate = Completer<void>();
    store.saveGate = gate;
    await controller.seek('r2', 1250);

    final savesBeforeDispose = store.saves.length;
    final disposing = controller.dispose();
    await pumpEventQueue();
    expect(store.saves.length, savesBeforeDispose);
    gate.complete();
    await disposing;

    expect(store.saves.last.snapshot.positionMs, 1250);
    expect(store.saves.last.snapshot.status, PlaybackStatus.paused);
  });

  test('a failed seek restores the previous real position and status', () async {
    await controller.play('r1', 'a', const TrackQuery());
    final before = controller.snapshot.positionMs;
    audio.failSeek = true;

    final result = await controller.seek('r2', 5000);

    expect(result.positionMs, before);
    expect(controller.snapshot.positionMs, before);
    expect(controller.snapshot.status, PlaybackStatus.playing);
  });

  test('a stale mode completion cannot overwrite the latest intent', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.deferRetag = true;
    final first = controller.setMode('m1', PlaybackMode.shuffle);
    await pumpEventQueue();
    final second = controller.setMode('m2', PlaybackMode.list);
    await pumpEventQueue();
    expect(audio.retagGates, hasLength(2));

    audio.completeRetag(1);
    await second;
    expect(controller.snapshot.mode, PlaybackMode.list);

    audio.completeRetag(0);
    await first;
    expect(controller.snapshot.mode, PlaybackMode.list);
  });
}
