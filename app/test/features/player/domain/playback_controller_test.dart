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
  List<Track>? queueTracks;
  final findGates = <String, Completer<void>>{};

  @override
  Future<Track?> findById(String trackId) async {
    final gate = findGates[trackId];
    if (gate != null) await gate.future;
    return tracks[trackId];
  }

  @override
  Future<List<Track>> loadQueue(TrackQuery query) async =>
      queueTracks ?? [tracks['a']!, tracks['b']!];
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
  var failPlay = false;
  var discardResult = PlaybackDiscardResult.restored;
  var failDiscardRestore = false;
  var failLoadRestore = false;
  Completer<void>? playGate;
  Completer<void>? discardGate;
  final retagCalls = <String>[];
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
    if (failLoadRestore) {
      return Future.error(
        PlaybackRestoreFailedException(
          originalError: Exception('decode'),
          restoreError: Exception('restore decode'),
        ),
      );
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
    final gate = playGate;
    if (gate != null) await gate.future;
    if (failPlay) throw StateError('playback_did_not_start');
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
    retagCalls.add(requestId);
    if (deferRetag) {
      final gate = Completer<void>();
      retagGates.add(gate);
      await gate.future;
    }
  }

  void completeRetag(int index) => retagGates[index].complete();

  @override
  Future<PlaybackDiscardResult> discard(String requestId) async {
    discardCalls.add(requestId);
    final gate = discardGate;
    if (gate != null) await gate.future;
    if (failDiscardRestore) {
      throw PlaybackRestoreFailedException(
        originalError: StateError('discarded_load'),
        restoreError: Exception('restore decode'),
      );
    }
    return discardResult;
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
  Object? error,
}) => PlaybackAudioEvent(
  type: type,
  requestId: requestId,
  queueVersion: version,
  trackId: trackId,
  positionMs: positionMs,
  error: error,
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
    // Confirmed: previous restored paused, no auto-resume; error code
    // lets the UI toast "起播失败，已恢复上一首并暂停".
    expect(failed.status, PlaybackStatus.paused);
    expect(failed.error, 'playback_failed_restored_paused');
  });

  test('start failure after load restores previous paused with toast code', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.failPlay = true;

    final failed = await controller.play('r2', 'b', const TrackQuery());

    expect(failed.currentTrackId, 'a');
    expect(failed.status, PlaybackStatus.paused);
    expect(failed.error, 'playback_failed_restored_paused');
    expect(audio.discardCalls, contains('r2'));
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

    audio.emit(event(PlaybackAudioEventType.completed, 'r1', 2, 'a'));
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
      audio.emit(event(PlaybackAudioEventType.position, 'r1', 2, 'a', positionMs: second * 1000));
    }
    expect(recorded, hasLength(1));

    audio.emit(event(PlaybackAudioEventType.completed, 'r1', 2, 'a'));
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

  test('skipErrors off: natural decode failure stops instead of advancing', () async {
    controller.skipErrors = false;
    await controller.play('r1', 'a', const TrackQuery());
    await controller.appendQueue('x');
    audio.failingTracks.add('x');

    audio.emit(event(PlaybackAudioEventType.completed, 'r1', 2, 'a'));
    await pumpEventQueue();

    expect(controller.snapshot.currentTrackId, 'x');
    expect(controller.snapshot.status, PlaybackStatus.error);
    expect(audio.loadCalls.map((call) => call.track.id), ['a', 'x']);
  });

  test('natural failures inspect a looping queue at most once per entry', () async {
    await controller.play('r1', 'a', const TrackQuery());
    await controller.setMode('r2', PlaybackMode.list);
    audio.failingTracks.add('b');
    audio.failingTracks.add('a');

    audio.emit(event(PlaybackAudioEventType.completed, 'r1', 2, 'a'));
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
  test('source failure keeps the current track and its events alive', () async {
    await controller.play('r1', 'a', const TrackQuery());
    resolver.queueTracks = [track('x')];

    final failed = await controller.play('r2', 'b', const TrackQuery());

    expect(failed.currentTrackId, 'a');
    expect(failed.status, PlaybackStatus.playing);
    expect(failed.error, 'source_offline');
    expect(failed.requestId, 'r1');
    // Progress and natural completion of the old track are not dropped.
    audio.emit(event(PlaybackAudioEventType.position, 'r1', 1, 'a', positionMs: 7000));
    expect(controller.snapshot.positionMs, 7000);
    audio.emit(event(PlaybackAudioEventType.completed, 'r1', 1, 'a'));
    await pumpEventQueue();
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.playing);
  });

  test('explicit start failure is reported and can be retried', () async {
    await controller.play('r1', 'a', const TrackQuery());
    await controller.togglePlayPause('r2');
    audio.failPlay = true;

    final failed = await controller.togglePlayPause('r3');

    expect(failed.status, PlaybackStatus.paused);
    expect(failed.error, 'decode_failed');
    expect(failed.requestId, 'r2');
    audio.failPlay = false;
    final resumed = await controller.togglePlayPause('r4');
    expect(resumed.status, PlaybackStatus.playing);
    expect(resumed.error, isNull);
  });

  test('restore preloads the source and resets an end position to zero', () async {
    final queue = QueueEngine()..replaceSource([track('a'), track('b')], 'b');
    store.stored = PersistedPlayback(
      snapshot: PlaybackSnapshot(
        currentTrackId: 'b',
        status: PlaybackStatus.playing,
        positionMs: 10000,
        durationMs: 10000,
        queueVersion: queue.snapshot.version,
      ),
      queue: queue.snapshot,
      updatedAt: 1,
    );

    await controller.restore();

    expect(audio.loadCalls.single.track.id, 'b');
    expect(audio.loadCalls.single.initialPositionMs, 0);
    expect(controller.snapshot.status, PlaybackStatus.paused);
    expect(controller.snapshot.positionMs, 0);
    // Rapid toggles right after restore settle on playing, with no reload.
    final toggles = [
      controller.togglePlayPause('t1'),
      controller.togglePlayPause('t2'),
      controller.togglePlayPause('t3'),
    ];
    await Future.wait(toggles);
    expect(controller.snapshot.status, PlaybackStatus.playing);
    expect(audio.loadCalls, hasLength(1));
  });

  test('rapid track taps after restore commit only the latest', () async {
    final queue = QueueEngine()..replaceSource([track('a'), track('b')], 'a');
    store.stored = PersistedPlayback(
      snapshot: PlaybackSnapshot(
        currentTrackId: 'a',
        status: PlaybackStatus.paused,
        positionMs: 1000,
        durationMs: 10000,
        queueVersion: queue.snapshot.version,
      ),
      queue: queue.snapshot,
      updatedAt: 1,
    );
    await controller.restore();
    audio.deferLoads = true;

    final first = controller.playTracks('r1', [track('a'), track('b')], 'b');
    await pumpEventQueue();
    final second = controller.playTracks('r2', [track('a'), track('b')], 'a');
    await pumpEventQueue();
    audio.completeLoad('r2');
    await second;
    audio.completeLoad('r1');
    await first;

    expect(controller.snapshot.currentTrackId, 'a');
    expect(controller.snapshot.requestId, 'r2');
    expect(controller.snapshot.status, PlaybackStatus.playing);
    expect(audio.discardCalls, contains('r1'));
  });

  test('seek and mode change during loading apply to the incoming track', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.deferLoads = true;
    final switching = controller.play('r2', 'b', const TrackQuery());
    await pumpEventQueue();
    expect(controller.snapshot.status, PlaybackStatus.loading);

    await controller.seek('s1', 3000);
    await controller.setMode('m1', PlaybackMode.shuffle);
    // The outgoing track still reports progress while loading.
    audio.emit(event(PlaybackAudioEventType.position, 'r1', 1, 'a', positionMs: 9000));
    expect(controller.snapshot.positionMs, 9000);

    audio.completeLoad('r2');
    await switching;

    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.playing);
    expect(controller.snapshot.positionMs, 3000);
    expect(controller.snapshot.mode, PlaybackMode.shuffle);
    expect(audio.seekCalls, contains(3000));
  });

  test('headphone unplug during a track change blocks loudspeaker start', () async {
    await controller.play('r1', 'a', const TrackQuery());
    final playsBefore = audio.playCalls;
    audio.deferLoads = true;
    final switching = controller.play('r2', 'b', const TrackQuery());
    await pumpEventQueue();

    audio.emit(event(PlaybackAudioEventType.deviceLost, 'r1', 1, 'a'));
    await pumpEventQueue();
    audio.completeLoad('r2');
    await switching;

    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.deviceLost);
    expect(audio.playCalls, playsBefore);
    // Explicit resume reloads and plays the committed track.
    audio.deferLoads = false;
    final resumed = await controller.togglePlayPause('r3');
    expect(resumed.currentTrackId, 'b');
    expect(resumed.status, PlaybackStatus.playing);
  });

  test('failed resume keeps needing a load until playback really starts', () async {
    final queue = QueueEngine()..replaceSource([track('a'), track('b')], 'b');
    store.stored = PersistedPlayback(
      snapshot: PlaybackSnapshot(
        currentTrackId: 'b',
        status: PlaybackStatus.paused,
        positionMs: 2000,
        durationMs: 10000,
        queueVersion: queue.snapshot.version,
      ),
      queue: queue.snapshot,
      updatedAt: 1,
    );
    audio.failingTracks.add('b');
    await controller.restore();
    expect(controller.snapshot.status, PlaybackStatus.paused);
    expect(controller.snapshot.error, 'decode_failed');

    final failed = await controller.togglePlayPause('r1');
    expect(failed.status, PlaybackStatus.paused);
    expect(failed.error, 'decode_failed');

    audio.failingTracks.remove('b');
    final resumed = await controller.togglePlayPause('r2');
    expect(resumed.status, PlaybackStatus.playing);
    expect(audio.loadCalls.last.initialPositionMs, 2000);
  });

  test('rapid play-next taps keep call order despite slow lookups', () async {
    await controller.play('r1', 'a', const TrackQuery());
    final gate = Completer<void>();
    resolver.findGates['x'] = gate;
    final completed = <String>[];
    final first = controller.queueNext('x').then((_) => completed.add('x'));
    final second = controller.queueNext('y').then((_) => completed.add('y'));
    await pumpEventQueue();
    expect(completed, isEmpty);
    gate.complete();
    await Future.wait([first, second]);
    expect(completed, ['x', 'y']);

    await controller.next('r2');
    expect(controller.snapshot.currentTrackId, 'y');
    await controller.next('r3');
    expect(controller.snapshot.currentTrackId, 'x');
  });

  test('undoQueueEdit only undoes the most recent queue edit', () async {
    await controller.play('r1', 'a', const TrackQuery());
    final first = await controller.appendQueue('x');
    final second = await controller.appendQueue('y');

    expect(await controller.undoQueueEdit(first.entryId), isNull);
    expect(await controller.undoQueueEdit(second.entryId), isNotNull);
    expect(await controller.undoQueueEdit(second.entryId), isNull);

    await controller.next('r2');
    expect(controller.snapshot.currentTrackId, 'x');
    await controller.next('r3');
    expect(controller.snapshot.currentTrackId, 'b');
  });

  test('duck events do not pause playback', () async {
    await controller.play('r1', 'a', const TrackQuery());
    final pausesBefore = audio.pauseCalls;

    audio.emit(event(PlaybackAudioEventType.duckStart, 'r1', 1, 'a'));
    audio.emit(event(PlaybackAudioEventType.duckEnd, 'r1', 1, 'a'));
    await pumpEventQueue();

    expect(audio.pauseCalls, pausesBefore);
    expect(controller.snapshot.status, PlaybackStatus.playing);
  });

  // Regression (final review 2): double failures must not toast
  // restored-paused; they report decode_failed and reload on toggle.
  test('load double failure reports decode_failed and toggle reloads', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.failLoadRestore = true;
    final failed = await controller.play('r2', 'b', const TrackQuery());
    expect(failed.currentTrackId, 'a');
    expect(failed.status, PlaybackStatus.error);
    expect(failed.error, 'decode_failed');
    audio.failLoadRestore = false;
    final resumed = await controller.togglePlayPause('r3');
    expect(audio.loadCalls.last.track.id, 'a');
    expect(resumed.status, PlaybackStatus.playing);
    expect(resumed.error, isNull);
  });

  test('start double failure reports decode_failed and toggle reloads', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.failPlay = true;
    audio.failDiscardRestore = true;
    final failed = await controller.play('r2', 'b', const TrackQuery());
    expect(failed.currentTrackId, 'a');
    expect(failed.status, PlaybackStatus.error);
    expect(failed.error, 'decode_failed');
    audio.failPlay = false;
    audio.failDiscardRestore = false;
    final resumed = await controller.togglePlayPause('r3');
    expect(audio.loadCalls.last.track.id, 'a');
    expect(resumed.status, PlaybackStatus.playing);
  });

  test('superseded discard on start failure is not restored-paused', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.failPlay = true;
    audio.discardResult = PlaybackDiscardResult.superseded;
    final failed = await controller.play('r2', 'b', const TrackQuery());
    expect(failed.error, 'decode_failed');
    expect(failed.status, PlaybackStatus.error);
  });

  // Regression (final review 3): invalidation reaches the controller.
  test('source invalidation sets error and toggle reloads current track', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.emit(
      event(
        PlaybackAudioEventType.failure,
        'stale-request',
        1,
        'a',
        error: const PlaybackSourceInvalidatedException(),
      ),
    );
    expect(controller.snapshot.status, PlaybackStatus.error);
    expect(controller.snapshot.error, 'decode_failed');
    final loadsBefore = audio.loadCalls.length;
    final resumed = await controller.togglePlayPause('r2');
    expect(audio.loadCalls.length, loadsBefore + 1);
    expect(audio.loadCalls.last.track.id, 'a');
    expect(resumed.status, PlaybackStatus.playing);
    expect(resumed.error, isNull);
  });

  // Regression (concurrency review 2/3): invalidation during a gated
  // load is only marked; the load failing with a plain error then
  // reports decode_failed (not restored-paused) and toggle reloads.
  test('invalidation during gated load then plain failure is decode_failed', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.deferLoads = true;
    final loading = controller.play('r2', 'b', const TrackQuery());
    await pumpEventQueue();
    for (var i = 0; i < 2; i++) {
      audio.emit(
        event(
          PlaybackAudioEventType.failure,
          'stale-request',
          1,
          'a',
          error: const PlaybackSourceInvalidatedException(),
        ),
      );
    }
    // No early error flash while loading.
    expect(controller.snapshot.status, PlaybackStatus.loading);
    expect(controller.snapshot.error, isNull);
    audio.completeLoad('r2', fail: true);
    final failed = await loading;
    expect(failed.currentTrackId, 'a');
    expect(failed.status, PlaybackStatus.error);
    expect(failed.error, 'decode_failed');
    audio.deferLoads = false;
    final loadsBefore = audio.loadCalls.length;
    final resumed = await controller.togglePlayPause('r3');
    expect(audio.loadCalls.length, loadsBefore + 1);
    expect(audio.loadCalls.last.track.id, 'a');
    expect(resumed.status, PlaybackStatus.playing);
  });

  test('invalidation of outgoing track during load does not block commit', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.deferLoads = true;
    final loading = controller.play('r2', 'b', const TrackQuery());
    await pumpEventQueue();
    audio.emit(
      event(
        PlaybackAudioEventType.failure,
        'stale-request',
        1,
        'a',
        error: const PlaybackSourceInvalidatedException(),
      ),
    );
    expect(controller.snapshot.status, PlaybackStatus.loading);
    audio.completeLoad('r2');
    final snapshot = await loading;
    expect(snapshot.currentTrackId, 'b');
    expect(snapshot.status, PlaybackStatus.playing);
    expect(snapshot.error, isNull);
  });

  // Regression (concurrency review 3, non-commit branch): the
  // incoming source is invalidated while its load is still gated
  // (before any commit/play window) and the load then succeeds;
  // the result must still fail unified instead of committing b.
  test('invalidation of incoming track during load blocks commit on success', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.deferLoads = true;
    final loading = controller.play('r2', 'b', const TrackQuery());
    await pumpEventQueue();
    final playsBefore = audio.playCalls;
    audio.emit(
      event(
        PlaybackAudioEventType.failure,
        'r2',
        2,
        'b',
        error: const PlaybackSourceInvalidatedException(),
      ),
    );
    expect(controller.snapshot.status, PlaybackStatus.loading);
    expect(controller.snapshot.error, isNull);
    audio.completeLoad('r2');
    final failed = await loading;
    expect(failed.currentTrackId, 'a');
    expect(failed.status, PlaybackStatus.error);
    expect(failed.error, 'decode_failed');
    expect(audio.discardCalls, ['r2']);
    expect(audio.playCalls, playsBefore);
    audio.deferLoads = false;
    final resumed = await controller.togglePlayPause('r3');
    expect(audio.loadCalls.last.track.id, 'a');
    expect(resumed.status, PlaybackStatus.playing);
    expect(resumed.error, isNull);
  });

  test('invalidation in commit window is not dropped', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.deferLoads = true;
    final loading = controller.play('r2', 'b', const TrackQuery());
    await pumpEventQueue();
    final playGate = Completer<void>();
    audio.playGate = playGate;
    audio.completeLoad('r2');
    await pumpEventQueue();
    // Snapshot still shows a; invalidation targets incoming b.
    audio.emit(
      event(
        PlaybackAudioEventType.failure,
        'r2',
        2,
        'b',
        error: const PlaybackSourceInvalidatedException(),
      ),
    );
    expect(controller.snapshot.status, PlaybackStatus.loading);
    playGate.complete();
    final failed = await loading;
    expect(failed.currentTrackId, 'a');
    expect(failed.status, PlaybackStatus.error);
    expect(failed.error, 'decode_failed');
    audio.deferLoads = false;
    audio.playGate = null;
    final resumed = await controller.togglePlayPause('r3');
    expect(audio.loadCalls.last.track.id, 'a');
    expect(resumed.status, PlaybackStatus.playing);
  });

  // Regression (concurrency review 5): a superseded discard must not
  // emit its error over a newer play/pause intent.
  test('gated discard superseded by newer pause does not overwrite', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.failPlay = true;
    final discardGate = Completer<void>();
    audio.discardGate = discardGate;
    final loading = controller.play('r2', 'b', const TrackQuery());
    await pumpEventQueue();
    expect(audio.discardCalls, ['r2']);
    final paused = await controller.togglePlayPause('r3');
    expect(paused.status, PlaybackStatus.paused);
    discardGate.complete();
    final result = await loading;
    expect(result.status, PlaybackStatus.paused);
    expect(result.error, isNull);
    expect(controller.snapshot.requestId, 'r3');
    expect(controller.snapshot.error, isNull);
  });

  test('gated discard superseded by newer play does not overwrite', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.failPlay = true;
    final discardGate = Completer<void>();
    audio.discardGate = discardGate;
    final loading = controller.play('r2', 'b', const TrackQuery());
    await pumpEventQueue();
    audio.failPlay = false;
    final playing = await controller.play('r3', 'a', const TrackQuery());
    expect(playing.status, PlaybackStatus.playing);
    discardGate.complete();
    await loading;
    expect(controller.snapshot.currentTrackId, 'a');
    expect(controller.snapshot.status, PlaybackStatus.playing);
    expect(controller.snapshot.requestId, 'r3');
    expect(controller.snapshot.error, isNull);
  });

  test('seek and mode retag during gated discard keep latest report', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.failPlay = true;
    final discardGate = Completer<void>();
    audio.discardGate = discardGate;
    final loading = controller.play('r2', 'b', const TrackQuery());
    await pumpEventQueue();
    await controller.seek('r2', 1000);
    await controller.setMode('r2', PlaybackMode.one);
    discardGate.complete();
    final failed = await loading;
    expect(failed.currentTrackId, 'a');
    expect(failed.status, PlaybackStatus.paused);
    expect(failed.error, 'playback_failed_restored_paused');
  });

  test('superseded discard does not retag active request', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.failPlay = true;
    audio.discardResult = PlaybackDiscardResult.superseded;
    audio.retagCalls.clear();
    final failed = await controller.play('r2', 'b', const TrackQuery());
    expect(failed.error, 'decode_failed');
    expect(audio.retagCalls, isEmpty);
  });
}
