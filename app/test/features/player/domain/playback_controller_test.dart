import 'dart:async';

import 'package:minusic/features/player/data/just_audio_playback_gateway.dart';

import '../data/just_audio_playback_gateway_test.dart' as decks;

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
  final failingPlayTracks = <String>{};
  String? _loadedTrackId;
  String? _loadedTrackBeforeLoad;
  var durationToReturn = -1;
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
  Completer<void>? pauseGate;
  Completer<void>? seekGate;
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
    _loadedTrackBeforeLoad = _loadedTrackId;
    _loadedTrackId = track.id;
    return Future.value(durationToReturn >= 0 ? durationToReturn : (track.durationMs ?? 0));
  }

  void completeLoad(String requestId, {bool fail = false}) {
    final completer = _pendingLoads.remove(requestId)!;
    if (fail) {
      completer.completeError(Exception('decode'));
    } else {
      completer.complete(durationToReturn >= 0 ? durationToReturn : 10000);
    }
  }

  void emit(PlaybackAudioEvent event) => _events.add(event);

  @override
  Future<void> play(String requestId, int queueVersion) async {
    playCalls += 1;
    final gate = playGate;
    if (gate != null) await gate.future;
    if (failPlay) throw StateError('playback_did_not_start');
    if (failingPlayTracks.contains(_loadedTrackId)) {
      throw StateError('playback_did_not_start');
    }
  }

  @override
  Future<void> pause(String requestId, int queueVersion, {bool immediate = false}) async {
    pauseCalls += 1;
    pauseImmediateFlags.add(immediate);
    final gate = pauseGate;
    if (gate != null) await gate.future;
  }

  @override
  Future<void> seek(String requestId, int queueVersion, int positionMs) async {
    seekCalls.add(positionMs);
    final gate = seekGate;
    if (gate != null) await gate.future;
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
    if (discardResult == PlaybackDiscardResult.restored) {
      _loadedTrackId = _loadedTrackBeforeLoad;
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
  int durationMs = 0,
  Object? error,
}) => PlaybackAudioEvent(
  type: type,
  requestId: requestId,
  queueVersion: version,
  trackId: trackId,
  positionMs: positionMs,
  durationMs: durationMs,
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

  test('natural end skips failed track until explicit successful retry', () async {
    resolver.queueTracks = [track('a'), track('x'), track('b')];
    await controller.play('r1', 'a', const TrackQuery());
    audio.failingTracks.add('x');
    await controller.play('r2', 'x', const TrackQuery());
    expect(controller.isFailed('x'), isTrue);
    await controller.play('r3', 'a', const TrackQuery());
    audio.failingTracks.clear();
    audio.failingTracks.add('x');
    audio.emit(
      event(
        PlaybackAudioEventType.completed,
        controller.snapshot.requestId,
        controller.queueSnapshot.version,
        'a',
      ),
    );
    await pumpEventQueue();
    expect(controller.snapshot.currentTrackId, 'b');
    expect(audio.loadCalls.map((call) => call.track.id), ['a', 'x', 'a', 'b']);
    audio.failingTracks.clear();
    await controller.play('r5', 'x', const TrackQuery());
    expect(controller.isFailed('x'), isFalse);
    expect(controller.snapshot.currentTrackId, 'x');
  });

  test('manual next skips adjacent historically failed track when skipErrors is on', () async {
    resolver.queueTracks = [track('a'), track('x'), track('b')];
    await controller.play('r1', 'a', const TrackQuery());
    audio.failingTracks.add('x');
    await controller.play('r2', 'x', const TrackQuery());
    expect(controller.isFailed('x'), isTrue);
    await controller.play('r3', 'a', const TrackQuery());

    final result = await controller.next('r4');

    expect(audio.loadCalls.last.track.id, 'b');
    expect(result.currentTrackId, 'b');
    expect(result.displayTrack, isNull);
    expect(result.status, PlaybackStatus.playing);
    expect(result.error, isNull);
    expect(result.notice, 'skipped_single');
    expect(result.noticeTrackTitle, 'Track x');
  });

  test('native advance follows queue-next then returns to the source', () async {
    final factory = decks.DeckFactory();
    final engine = PlaybackController(
      trackResolver: resolver,
      audioGateway: JustAudioPlaybackGateway(factory: factory, session: decks.FakeSession()),
      snapshotRepository: store,
      notificationPermission: notifications,
    );
    addTearDown(engine.dispose);
    await engine.play('r1', 'a', const TrackQuery());
    await Future<void>.delayed(Duration.zero);
    final deck = factory.players.single;
    expect(deck.staged.last, 'b');
    await engine.queueNext('y');
    await Future<void>.delayed(Duration.zero);
    expect(deck.staged.last, 'y');
    deck.advance();
    await Future<void>.delayed(Duration.zero);
    expect(engine.snapshot.currentTrackId, 'y');
    expect(deck.staged.last, 'b');
    deck.advance();
    await Future<void>.delayed(Duration.zero);
    expect(engine.snapshot.currentTrackId, 'b');
    expect(deck.setTrackCalls, hasLength(1));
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

  test('natural failure event during start window still skips to next playable', () async {
    resolver.queueTracks = [track('a'), track('x'), track('y'), track('b')];
    await controller.play('r1', 'a', const TrackQuery());
    final playGate = Completer<void>();
    audio.playGate = playGate;

    audio.emit(event(PlaybackAudioEventType.completed, 'r1', 1, 'a'));
    await pumpEventQueue();
    expect(controller.snapshot.status, PlaybackStatus.loading);
    expect(audio.loadCalls.last.track.id, 'x');

    // The platform retagged to r2 and briefly reported playing=true, then
    // emitted the real decode failure while gateway.play is still pending.
    audio.emit(event(PlaybackAudioEventType.failure, 'r2', 1, 'x'));
    playGate.complete();
    await pumpEventQueue();
    await pumpEventQueue();

    expect(controller.snapshot.currentTrackId, 'y');
    expect(controller.snapshot.status, PlaybackStatus.playing);
    expect(controller.snapshot.error, isNull);
    expect(controller.isFailed('x'), isTrue);
    expect(controller.isFailed('y'), isFalse);
    expect(audio.loadCalls.map((call) => call.track.id), ['a', 'x', 'y']);
  });

  test('failure event during load window stops truthfully when skipErrors is off', () async {
    controller.skipErrors = false;
    resolver.queueTracks = [track('a'), track('x'), track('b')];
    await controller.play('r1', 'a', const TrackQuery());
    audio.deferLoads = true;

    final nextFuture = controller.next('r2');
    await pumpEventQueue();
    audio.emit(event(PlaybackAudioEventType.failure, 'r2', 2, 'x'));
    audio.completeLoad('r2', fail: true);
    audio.deferLoads = false;
    final result = await nextFuture;

    expect(result.currentTrackId, 'x');
    expect(result.status, PlaybackStatus.error);
    expect(result.error, 'decode_failed');
    expect(result.notice, 'manual_track_unplayable_stopped');
    expect(result.displayTrack, isNull);
    expect(controller.isFailed('x'), isTrue);

    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(controller.snapshot.currentTrackId, 'x');
    expect(controller.snapshot.status, PlaybackStatus.error);
    expect(audio.loadCalls.map((call) => call.track.id), ['a', 'x']);
  });

  test('skipErrors off: natural decode failure stops on failed track', () async {
    controller.skipErrors = false;
    await controller.play('r1', 'a', const TrackQuery());
    await controller.appendQueue('x');
    audio.failingTracks.add('x');

    audio.emit(event(PlaybackAudioEventType.completed, 'r1', 2, 'a'));
    await pumpEventQueue();

    expect(controller.snapshot.currentTrackId, 'x');
    expect(controller.snapshot.status, PlaybackStatus.error);
    expect(controller.snapshot.error, 'decode_failed');
    expect(controller.snapshot.notice, 'natural_track_unplayable_stopped');
    expect(controller.snapshot.displayTrack, isNull);
    expect(audio.loadCalls.map((call) => call.track.id), ['a', 'x']);
  });

  test('natural failures inspect a looping queue at most once per entry', () async {
    await controller.play('r1', 'a', const TrackQuery());
    await controller.setMode('r2', PlaybackMode.list);
    audio.failingTracks.add('b');
    audio.failingTracks.add('a');

    audio.emit(event(PlaybackAudioEventType.completed, 'r1', 2, 'a'));
    await pumpEventQueue();

    expect(controller.snapshot.status, PlaybackStatus.error);
    expect(controller.snapshot.error, 'queue_all_unplayable');
    expect(controller.snapshot.notice, 'queue_all_unplayable');
    expect(audio.loadCalls.length, 2);
  });

  test('manual next skips consecutive unplayable tracks when skipErrors is on', () async {
    resolver.queueTracks = [track('a'), track('x1'), track('x2'), track('b')];
    await controller.play('r1', 'a', const TrackQuery());
    audio.failingTracks.addAll(['x1', 'x2']);

    final result = await controller.next('r2');

    expect(result.currentTrackId, 'b');
    expect(result.status, PlaybackStatus.playing);
    expect(result.error, isNull);
    expect(result.notice, 'skipped_multiple');
    expect(result.noticeCount, 2);
    expect(result.displayTrack, isNull);
    expect(controller.isFailed('x1'), isTrue);
    expect(controller.isFailed('x2'), isTrue);
    expect(audio.loadCalls.map((call) => call.track.id), ['a', 'x1', 'x2', 'b']);
  });

  test('manual previous skips consecutive unplayable tracks when skipErrors is on', () async {
    resolver.queueTracks = [track('a'), track('x1'), track('x2'), track('b')];
    await controller.play('r1', 'b', const TrackQuery());
    audio.failingTracks.addAll(['x1', 'x2']);

    final result = await controller.skipBack('r2');

    expect(result.currentTrackId, 'a');
    expect(result.status, PlaybackStatus.playing);
    expect(result.error, isNull);
    expect(result.notice, 'skipped_multiple');
    expect(result.noticeCount, 2);
    expect(controller.isFailed('x1'), isTrue);
    expect(controller.isFailed('x2'), isTrue);
    expect(audio.loadCalls.map((call) => call.track.id), ['b', 'x2', 'x1', 'a']);
  });

  test('manual next stops with queue_all_unplayable when all remaining tracks fail', () async {
    resolver.queueTracks = [track('a'), track('x1'), track('x2')];
    await controller.play('r1', 'a', const TrackQuery());
    audio.failingTracks.addAll(['x1', 'x2']);

    final result = await controller.next('r2');

    expect(result.status, PlaybackStatus.error);
    expect(result.error, 'queue_all_unplayable');
    expect(result.notice, 'queue_all_unplayable');
    expect(controller.isFailed('x1'), isTrue);
    expect(controller.isFailed('x2'), isTrue);
  });

  test('manual next start failure skips to next playable track when skipErrors is on', () async {
    resolver.queueTracks = [track('a'), track('x'), track('b')];
    await controller.play('r1', 'a', const TrackQuery());
    audio.failingPlayTracks.add('x');

    final result = await controller.next('r2');

    expect(result.currentTrackId, 'b');
    expect(result.status, PlaybackStatus.playing);
    expect(result.error, isNull);
    expect(result.notice, 'skipped_single');
    expect(result.noticeTrackTitle, 'Track x');
    expect(result.displayTrack, isNull);
    expect(controller.isFailed('x'), isTrue);
  });

  test('manual next start failure also stops truthfully on unplayable track', () async {
    controller.skipErrors = false;
    resolver.queueTracks = [track('a'), track('x'), track('b')];
    await controller.play('r1', 'a', const TrackQuery());
    audio.failingPlayTracks.add('x');

    final result = await controller.next('r2');

    expect(result.currentTrackId, 'x');
    expect(result.status, PlaybackStatus.error);
    expect(result.error, 'decode_failed');
    expect(result.notice, 'manual_track_unplayable_stopped');
    expect(result.displayTrack, isNull);
    expect(controller.isFailed('x'), isTrue);

    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(controller.snapshot.currentTrackId, 'x');
    expect(controller.snapshot.status, PlaybackStatus.error);
  });

  test('manual next stops truthfully when skipErrors is off and play retries same track', () async {
    controller.skipErrors = false;
    resolver.queueTracks = [track('a'), track('x'), track('b')];
    await controller.play('r1', 'a', const TrackQuery());
    audio.failingTracks.add('x');

    final result = await controller.next('r2');

    expect(result.currentTrackId, 'x');
    expect(result.status, PlaybackStatus.error);
    expect(result.error, 'decode_failed');
    expect(result.notice, 'manual_track_unplayable_stopped');
    expect(result.displayTrack, isNull);
    expect(audio.loadCalls.map((call) => call.track.id), ['a', 'x']);

    // Retrying while still broken keeps x in error (never secretly plays a).
    await controller.playExplicit('r-retry-fail');
    expect(controller.snapshot.currentTrackId, 'x');
    expect(controller.snapshot.status, PlaybackStatus.error);

    // Once fixed, retrying plays x and clears failure.
    audio.failingTracks.clear();
    await controller.playExplicit('r-retry-ok');
    expect(controller.snapshot.currentTrackId, 'x');
    expect(controller.snapshot.status, PlaybackStatus.playing);
    expect(controller.isFailed('x'), isFalse);
  });

  test('manual previous with skipErrors off stops truthfully on unplayable track', () async {
    controller.skipErrors = false;
    resolver.queueTracks = [track('a'), track('x'), track('b')];
    await controller.play('r1', 'b', const TrackQuery());
    audio.failingTracks.add('x');

    final result = await controller.skipBack('r2');

    expect(result.currentTrackId, 'x');
    expect(result.status, PlaybackStatus.error);
    expect(result.error, 'decode_failed');
    expect(result.notice, 'manual_track_unplayable_stopped');
    expect(result.displayTrack, isNull);
  });

  test('double failure on manual next still reports decode_failed', () async {
    controller.skipErrors = false;
    resolver.queueTracks = [track('a'), track('x'), track('b')];
    await controller.play('r1', 'a', const TrackQuery());
    audio.failingTracks.add('x');
    audio.failLoadRestore = true;

    final result = await controller.next('r2');

    expect(result.status, PlaybackStatus.error);
    expect(result.error, 'decode_failed');
    expect(result.displayTrack, isNull);
  });

  test('duration events during load window survive zero load duration and zero events', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.deferLoads = true;
    audio.durationToReturn = 0;

    final future = controller.play('r2', 'b', const TrackQuery());
    await Future<void>.delayed(Duration.zero);
    audio.emit(event(PlaybackAudioEventType.duration, 'r2', 2, 'b', durationMs: 45000));
    expect(controller.snapshot.durationMs, 10000);

    audio.completeLoad('r2');
    final result = await future;
    expect(result.durationMs, 45000);

    audio.emit(
      event(PlaybackAudioEventType.duration, 'r2', result.queueVersion, 'b', durationMs: 0),
    );
    expect(controller.snapshot.durationMs, 45000);
  });

  test('zero load duration falls back to track duration metadata', () async {
    audio.durationToReturn = 0;
    final result = await controller.play('r1', 'a', const TrackQuery());
    expect(result.durationMs, 10000);
  });

  test('loading a new track pins snapshot position and ignores position zero events', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.emit(event(PlaybackAudioEventType.position, 'r1', 1, 'a', positionMs: 5000));
    expect(controller.snapshot.positionMs, 5000);

    audio.deferLoads = true;
    final future = controller.next('r2');
    await pumpEventQueue();

    expect(controller.snapshot.status, PlaybackStatus.loading);
    expect(controller.snapshot.displayTrack?.id, 'b');
    audio.emit(event(PlaybackAudioEventType.position, 'r2', 2, 'b', positionMs: 0));
    audio.emit(event(PlaybackAudioEventType.position, 'r1', 1, 'a', positionMs: 0));
    expect(controller.snapshot.positionMs, 5000);

    audio.completeLoad('r2');
    audio.deferLoads = false;
    final result = await future;
    expect(result.currentTrackId, 'b');
    expect(result.displayTrack, isNull);
    expect(result.durationMs, 10000);
  });

  test('skipErrors off playing failure stops on current track', () async {
    controller.skipErrors = false;
    resolver.queueTracks = [track('a'), track('x'), track('b')];
    await controller.play('r1', 'a', const TrackQuery());
    await controller.play('r2', 'x', const TrackQuery());
    final req = controller.snapshot.requestId;
    final ver = controller.snapshot.queueVersion;

    audio.emit(event(PlaybackAudioEventType.failure, req, ver, 'x'));
    await pumpEventQueue();
    await pumpEventQueue();

    expect(controller.snapshot.currentTrackId, 'x');
    expect(controller.snapshot.status, PlaybackStatus.error);
    expect(controller.snapshot.error, 'decode_failed');
    expect(controller.snapshot.notice, 'natural_track_unplayable_stopped');
    expect(audio.pauseCalls, greaterThan(0));
  });

  test('late playing and paused events do not overwrite an error state', () async {
    await controller.play('r1', 'a', const TrackQuery());
    await controller.pauseExplicit('r-pause');
    final req = controller.snapshot.requestId;
    final ver = controller.snapshot.queueVersion;
    audio.emit(event(PlaybackAudioEventType.failure, req, ver, 'a'));
    expect(controller.snapshot.status, PlaybackStatus.error);

    audio.emit(event(PlaybackAudioEventType.playing, req, ver, 'a'));
    await pumpEventQueue();
    expect(controller.snapshot.status, PlaybackStatus.error);
    expect(controller.snapshot.error, 'decode_failed');

    audio.emit(event(PlaybackAudioEventType.paused, req, ver, 'a'));
    await pumpEventQueue();
    expect(controller.snapshot.status, PlaybackStatus.error);
    expect(controller.snapshot.error, 'decode_failed');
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
    // Outgoing track progress during loading must not overwrite the
    // incoming track's pending position or make the progress bar jump.
    audio.emit(event(PlaybackAudioEventType.position, 'r1', 1, 'a', positionMs: 9000));
    expect(controller.snapshot.positionMs, 3000);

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
    expect(failed.status, PlaybackStatus.error);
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

  test('explicit play and pause are idempotent', () async {
    await controller.play('r1', 'a', const TrackQuery());
    final plays = audio.playCalls;
    await controller.playExplicit('r2');
    expect(audio.playCalls, plays);
    expect(controller.snapshot.status, PlaybackStatus.playing);
    await controller.pauseExplicit('r3');
    expect(controller.snapshot.status, PlaybackStatus.paused);
    final pauses = audio.pauseCalls;
    await controller.pauseExplicit('r4');
    expect(audio.pauseCalls, pauses);
    await controller.playExplicit('r5');
    expect(controller.snapshot.status, PlaybackStatus.playing);
  });

  test('pause during loading commits the incoming track paused', () async {
    audio.deferLoads = true;
    final loading = controller.play('r1', 'a', const TrackQuery());
    while (audio.loadCalls.isEmpty) {
      await pumpEventQueue();
    }
    expect(controller.snapshot.status, PlaybackStatus.loading);
    await controller.pauseExplicit('r2');
    audio.completeLoad('r1');
    final snapshot = await loading;
    expect(snapshot.currentTrackId, 'a');
    expect(snapshot.status, PlaybackStatus.paused);
    expect(audio.playCalls, 0);
    audio.deferLoads = false;
    await controller.playExplicit('r3');
    expect(controller.snapshot.status, PlaybackStatus.playing);
  });

  test('play during loading does not cancel the track change', () async {
    audio.deferLoads = true;
    final loading = controller.play('r1', 'a', const TrackQuery());
    while (audio.loadCalls.isEmpty) {
      await pumpEventQueue();
    }
    await controller.playExplicit('r2');
    audio.completeLoad('r1');
    final snapshot = await loading;
    expect(snapshot.currentTrackId, 'a');
    expect(snapshot.status, PlaybackStatus.playing);
  });

  test('paused remove non-current is in-place and silent', () async {
    await controller.playTracks('r1', [track('a'), track('b'), track('x')], 'a');
    await controller.appendQueue('y');
    await controller.pauseExplicit('r2');
    final loads = audio.loadCalls.length;
    final plays = audio.playCalls;
    final b = controller.queueSnapshot.source[1];
    final result = await controller.removeQueueEntry('r3', b.entryId);
    expect(result.removed, isTrue);
    expect(result.removedCurrent, isFalse);
    expect(audio.loadCalls.length, loads);
    expect(audio.playCalls, plays);
    expect(controller.snapshot.status, PlaybackStatus.paused);
    expect(controller.snapshot.currentTrackId, 'a');
    expect(controller.queueSnapshot.manual.single.track.id, 'y');
    expect(controller.queueSnapshot.source.map((e) => e.track.id), ['a', 'x']);
  });

  test('paused remove current loads successor paused by entryId', () async {
    await controller.playTracks(
      'r1',
      [track('a'), track('a'), track('b')],
      'a',
      entryIds: ['item-1', 'item-2', 'item-3'],
      selectedEntryId: 'item-2',
    );
    expect(controller.currentEntryId, 'item-2');
    expect(controller.snapshot.currentEntryId, 'item-2');
    await controller.pauseExplicit('r2');
    final plays = audio.playCalls;
    final result = await controller.removeQueueEntry('r3', 'item-2');
    expect(result.removedCurrent, isTrue);
    expect(controller.currentEntryId, 'item-3');
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.paused);
    expect(audio.playCalls, plays);
  });

  test('jumpToEntry targets duplicate entry and failed jump keeps current', () async {
    await controller.playTracks(
      'r1',
      [track('a'), track('a'), track('b')],
      'a',
      entryIds: ['item-1', 'item-2', 'item-3'],
      selectedEntryId: 'item-1',
    );
    await controller.jumpToEntry('r2', 'item-2');
    expect(controller.currentEntryId, 'item-2');
    audio.failingTracks.add('b');
    final failed = await controller.jumpToEntry('r3', 'item-3');
    expect(failed.currentEntryId, 'item-2');
    expect(controller.currentEntryId, 'item-2');
    // Retryable: clearing the failure lets the same entry play.
    audio.failingTracks.remove('b');
    await controller.jumpToEntry('r4', 'item-3');
    expect(controller.currentEntryId, 'item-3');
  });

  // Round-2 review 2: removing the incoming entry while it loads
  // supersedes the load; it must not resurrect or steal highlight.
  test('removing incoming entry during loading supersedes the load', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.deferLoads = true;
    final switching = controller.next('r2');
    await pumpEventQueue();
    expect(controller.snapshot.status, PlaybackStatus.loading);
    final b = controller.queueSnapshot.source[1];
    final removed = await controller.removeQueueEntry('r3', b.entryId);
    expect(removed.removed, isTrue);
    expect(removed.removedCurrent, isFalse);
    final plays = audio.playCalls;
    audio.completeLoad('r2');
    final result = await switching;
    expect(result.currentTrackId, 'a');
    expect(result.currentEntryId, controller.queueSnapshot.source.single.entryId);
    expect(result.status, PlaybackStatus.paused);
    expect(controller.queueSnapshot.source.map((e) => e.track.id), ['a']);
    expect(audio.discardCalls, contains('r2'));
    expect(audio.playCalls, plays);
  });

  test('removing incoming entry during loading then load failure stays on current', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.deferLoads = true;
    final switching = controller.next('r2');
    await pumpEventQueue();
    final b = controller.queueSnapshot.source[1];
    await controller.removeQueueEntry('r3', b.entryId);
    audio.completeLoad('r2', fail: true);
    final result = await switching;
    expect(result.currentTrackId, 'a');
    expect(result.status, PlaybackStatus.paused);
    expect(result.error, isNull);
    expect(controller.queueSnapshot.source.map((e) => e.track.id), ['a']);
  });

  test('pause-after-load then removing current keeps successor silent', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.deferLoads = true;
    final switching = controller.next('r2');
    await pumpEventQueue();
    await controller.pauseExplicit('r3');
    final a = controller.queueSnapshot.source.first;
    final removing = controller.removeQueueEntry('r4', a.entryId);
    await pumpEventQueue();
    expect(audio.loadCalls.last.requestId, 'r4');
    final plays = audio.playCalls;
    audio.completeLoad('r4');
    final result = await removing;
    audio.completeLoad('r2');
    await switching;
    expect(result.removedCurrent, isTrue);
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.paused);
    expect(audio.playCalls, plays);
  });

  // Round-2 review 3: successor load/start failure commits the
  // successor as current/error, never resurrects the deleted track.
  test('remove current successor load failure commits successor error', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.failingTracks.add('b');
    final a = controller.queueSnapshot.source.first;
    final result = await controller.removeQueueEntry('r2', a.entryId);
    expect(result.removed, isTrue);
    expect(result.removedCurrent, isTrue);
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.currentEntryId, controller.queueSnapshot.source.single.entryId);
    expect(controller.snapshot.status, PlaybackStatus.error);
    expect(controller.snapshot.error, 'decode_failed');
    expect(controller.queueSnapshot.source.map((e) => e.track.id), ['b']);
    audio.failingTracks.remove('b');
    final resumed = await controller.togglePlayPause('r3');
    expect(resumed.currentTrackId, 'b');
    expect(resumed.status, PlaybackStatus.playing);
  });

  test('remove current successor start failure commits successor error', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.failPlay = true;
    final a = controller.queueSnapshot.source.first;
    final result = await controller.removeQueueEntry('r2', a.entryId);
    expect(result.removedCurrent, isTrue);
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.error);
    expect(controller.queueSnapshot.source.map((e) => e.track.id), ['b']);
    expect(audio.discardCalls, isNot(contains('r2')));
  });

  // Round-2 review 4: explicit play/pause are last-writer-wins even
  // while the opposite transport is still in flight.
  test('playExplicit during in-flight pause is not swallowed', () async {
    await controller.play('r1', 'a', const TrackQuery());
    final gate = Completer<void>();
    audio.pauseGate = gate;
    final pausing = controller.pauseExplicit('r2');
    await pumpEventQueue();
    final playing = controller.playExplicit('r3');
    await pumpEventQueue();
    gate.complete();
    await Future.wait([pausing, playing]);
    expect(controller.snapshot.status, PlaybackStatus.playing);
  });

  test('pauseExplicit during in-flight play is not swallowed', () async {
    await controller.play('r1', 'a', const TrackQuery());
    await controller.pauseExplicit('r2');
    final gate = Completer<void>();
    audio.playGate = gate;
    final playing = controller.playExplicit('r3');
    await pumpEventQueue();
    final pausing = controller.pauseExplicit('r4');
    await pumpEventQueue();
    gate.complete();
    await Future.wait([playing, pausing]);
    expect(controller.snapshot.status, PlaybackStatus.paused);
  });

  test('in-flight seek cannot overwrite a later explicit play', () async {
    await controller.play('r1', 'a', const TrackQuery());
    await controller.pauseExplicit('r2');
    final gate = Completer<void>();
    audio.seekGate = gate;
    final seeking = controller.seek('r3', 5000);
    await pumpEventQueue();
    expect(controller.snapshot.status, PlaybackStatus.seeking);
    await controller.playExplicit('r4');
    expect(controller.snapshot.status, PlaybackStatus.playing);
    gate.complete();
    await seeking;
    expect(controller.snapshot.status, PlaybackStatus.playing);
    expect(controller.snapshot.positionMs, isNot(5000));
  });

  test('in-flight seek cannot overwrite a later next', () async {
    await controller.play('r1', 'a', const TrackQuery());
    final gate = Completer<void>();
    audio.seekGate = gate;
    final seeking = controller.seek('r2', 5000);
    await pumpEventQueue();
    await controller.next('r3');
    expect(controller.snapshot.currentTrackId, 'b');
    gate.complete();
    await seeking;
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.playing);
    expect(controller.snapshot.positionMs, 0);
  });

  // Round-2 review 6: paused/blocked commits start a history entry
  // and respect interruption state.
  test('paused commit then resume records history for the new entry', () async {
    final recorded = <int>[];
    controller = PlaybackController(
      trackResolver: resolver,
      audioGateway: audio,
      snapshotRepository: store,
      notificationPermission: notifications,
      history: PlayHistoryTracker(record: (_, listenedMs) async => recorded.add(listenedMs)),
    );
    await controller.play('r1', 'a', const TrackQuery());
    for (var second = 1; second <= 5; second += 1) {
      audio.emit(event(PlaybackAudioEventType.position, 'r1', 1, 'a', positionMs: second * 1000));
    }
    expect(recorded, hasLength(1));
    audio.deferLoads = true;
    final switching = controller.next('r2');
    await pumpEventQueue();
    await controller.pauseExplicit('r3');
    audio.completeLoad('r2');
    await switching;
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.paused);
    audio.deferLoads = false;
    await controller.playExplicit('r4');
    final version = controller.snapshot.queueVersion;
    for (var second = 1; second <= 5; second += 1) {
      audio.emit(
        event(PlaybackAudioEventType.position, 'r4', version, 'b', positionMs: second * 1000),
      );
    }
    expect(recorded, hasLength(2));
  });

  test('deviceLost during loading with pause-after-load commits blocked', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.deferLoads = true;
    final switching = controller.next('r2');
    await pumpEventQueue();
    audio.emit(event(PlaybackAudioEventType.deviceLost, 'r1', 1, 'a'));
    await pumpEventQueue();
    await controller.pauseExplicit('r3');
    audio.completeLoad('r2');
    final result = await switching;
    expect(result.currentTrackId, 'b');
    expect(result.status, PlaybackStatus.deviceLost);
  });

  test('focusLost with explicit pause does not auto-resume on regain', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.deferLoads = true;
    final switching = controller.next('r2');
    await pumpEventQueue();
    audio.emit(event(PlaybackAudioEventType.focusLost, 'r1', 1, 'a'));
    await pumpEventQueue();
    await controller.pauseExplicit('r3');
    audio.completeLoad('r2');
    await switching;
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.paused);
    final plays = audio.playCalls;
    audio.emit(event(PlaybackAudioEventType.focusRegained, 'r2', 2, 'b'));
    await pumpEventQueue();
    expect(audio.playCalls, plays);
    expect(controller.snapshot.status, PlaybackStatus.paused);
  });

  // Round-2 review 7: delete-empty awaiting pause must not overwrite
  // a newer play that committed meanwhile.
  test('delete-empty pause completion does not overwrite newer play', () async {
    await controller.playTracks('r1', [track('a')], 'a');
    final gate = Completer<void>();
    audio.pauseGate = gate;
    final removing = controller.removeQueueEntry('r2', controller.currentEntryId!);
    await pumpEventQueue();
    await controller.playTracks('r3', [track('b')], 'b');
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.playing);
    gate.complete();
    final result = await removing;
    expect(result.removed, isTrue);
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.playing);
    expect(controller.currentEntryId, isNotNull);
  });

  test('in-flight pause then removing current keeps successor silent', () async {
    await controller.play('r1', 'a', const TrackQuery());
    final gate = Completer<void>();
    audio.pauseGate = gate;
    final pausing = controller.pauseExplicit('r2');
    await pumpEventQueue();
    final a = controller.queueSnapshot.source.first;
    final result = await controller.removeQueueEntry('r3', a.entryId);
    expect(result.removedCurrent, isTrue);
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.paused);
    gate.complete();
    await pausing;
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.paused);
  });

  // Round-3 M2: edits during the gateway-play window survive commit.
  test('edits during gateway play window are mirrored into candidate', () async {
    await controller.playTracks('r1', [track('a'), track('b'), track('x')], 'a');
    audio.deferLoads = true;
    final switching = controller.next('r2');
    await pumpEventQueue();
    final gate = Completer<void>();
    audio.playGate = gate;
    audio.completeLoad('r2');
    await pumpEventQueue();
    final x = controller.queueSnapshot.source.last;
    await controller.removeQueueEntry('r3', x.entryId);
    await controller.queueNext('y');
    await controller.setMode('r4', PlaybackMode.one);
    gate.complete();
    audio.playGate = null;
    audio.deferLoads = false;
    await switching;
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.playing);
    expect(controller.snapshot.mode, PlaybackMode.one);
    expect(controller.queueSnapshot.source.map((e) => e.track.id), ['a', 'b']);
    expect(controller.queueSnapshot.manual.map((e) => e.track.id), ['y']);
    await controller.next('r5');
    expect(controller.snapshot.currentTrackId, 'y');
  });

  // Round-3 M3: toggle/next during remove-current load.
  test('toggle during remove-current load pauses successor', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.deferLoads = true;
    final a = controller.queueSnapshot.source.first;
    final removing = controller.removeQueueEntry('r2', a.entryId);
    await pumpEventQueue();
    await controller.togglePlayPause('r3');
    audio.completeLoad('r2');
    final result = await removing;
    expect(result.removedCurrent, isTrue);
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.paused);
  });

  test('next during remove-current load derives from pending candidate', () async {
    await controller.playTracks('r1', [track('a'), track('b'), track('x')], 'a');
    audio.deferLoads = true;
    final a = controller.queueSnapshot.source.first;
    final removing = controller.removeQueueEntry('r2', a.entryId);
    await pumpEventQueue();
    final nexting = controller.next('r3');
    await pumpEventQueue();
    audio.completeLoad('r3');
    await nexting;
    audio.completeLoad('r2');
    await removing;
    expect(controller.snapshot.currentTrackId, 'x');
    expect(controller.snapshot.status, PlaybackStatus.playing);
    expect(controller.queueSnapshot.source.map((e) => e.track.id), ['b', 'x']);
  });

  // Round-3 M4: double toggle desired + queued transport epoch.
  test('double toggle while pause in flight ends playing', () async {
    await controller.play('r1', 'a', const TrackQuery());
    final gate = Completer<void>();
    audio.pauseGate = gate;
    final first = controller.togglePlayPause('r2');
    await pumpEventQueue();
    final second = controller.togglePlayPause('r3');
    gate.complete();
    audio.pauseGate = null;
    await first;
    await second;
    expect(controller.snapshot.status, PlaybackStatus.playing);
  });

  test('queued pause does not land after next', () async {
    await controller.play('r1', 'a', const TrackQuery());
    final gate = Completer<void>();
    audio.pauseGate = gate;
    final first = controller.pauseExplicit('r2');
    await pumpEventQueue();
    final queued = controller.pauseExplicit('r3');
    await controller.next('r4');
    expect(controller.snapshot.currentTrackId, 'b');
    gate.complete();
    audio.pauseGate = null;
    await first;
    await queued;
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.playing);
  });

  // Round-3 M5: pause/play arms in play window and autoplay=false.
  test('pause armed during gateway play window commits paused', () async {
    await controller.play('r1', 'a', const TrackQuery());
    final gate = Completer<void>();
    audio.playGate = gate;
    final switching = controller.next('r2');
    await pumpEventQueue();
    await controller.pauseExplicit('r3');
    gate.complete();
    audio.playGate = null;
    await switching;
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.paused);
  });

  test('playExplicit during autoplay=false load starts successor', () async {
    await controller.play('r1', 'a', const TrackQuery());
    await controller.togglePlayPause('r2');
    audio.deferLoads = true;
    final a = controller.queueSnapshot.source.first;
    final removing = controller.removeQueueEntry('r3', a.entryId);
    await pumpEventQueue();
    await controller.playExplicit('r4');
    audio.completeLoad('r3');
    await removing;
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.playing);
  });

  test('pause armed during natural load carries through skipErrors', () async {
    await controller.play('r1', 'a', const TrackQuery());
    await controller.appendQueue('x');
    audio.deferLoads = true;
    audio.emit(event(PlaybackAudioEventType.completed, 'r1', 2, 'a'));
    await pumpEventQueue();
    await controller.pauseExplicit('r2');
    final failedRequest = audio.loadCalls.last.requestId;
    audio.completeLoad(failedRequest, fail: true);
    await pumpEventQueue();
    final skipRequest = audio.loadCalls.last.requestId;
    expect(skipRequest, isNot(failedRequest));
    audio.completeLoad(skipRequest);
    await pumpEventQueue();
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.paused);
  });

  // Round-3 M6: seek during loading abandoned on failure.
  test('seek during loading failure restores outgoing position', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.emit(event(PlaybackAudioEventType.position, 'r1', 1, 'a', positionMs: 3000));
    audio.deferLoads = true;
    final switching = controller.play('r2', 'b', const TrackQuery());
    await pumpEventQueue();
    await controller.seek('r3', 8000);
    expect(controller.snapshot.positionMs, 8000);
    audio.completeLoad('r2', fail: true);
    await switching;
    expect(controller.snapshot.currentTrackId, 'a');
    expect(controller.snapshot.positionMs, 3000);
  });

  // Round-3 M7: delete-empty optimistic clear.
  test('delete-empty clears highlight before pause completes', () async {
    await controller.playTracks('r1', [track('a')], 'a');
    final gate = Completer<void>();
    audio.pauseGate = gate;
    final removing = controller.removeQueueEntry('r2', controller.currentEntryId!);
    await pumpEventQueue();
    expect(controller.snapshot.currentTrackId, isNull);
    await controller.next('r3');
    await controller.pauseExplicit('r4');
    expect(controller.snapshot.currentTrackId, isNull);
    gate.complete();
    audio.pauseGate = null;
    await removing;
    expect(controller.snapshot.currentTrackId, isNull);
    expect(controller.snapshot.status, PlaybackStatus.paused);
  });

  // Round-3 M8/M9: focus regain must not undo explicit/autoplay=false.
  test('explicit pause after focus loss is not undone by regain', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.emit(event(PlaybackAudioEventType.focusLost, 'r1', 1, 'a'));
    await pumpEventQueue();
    expect(controller.snapshot.status, PlaybackStatus.paused);
    await controller.pauseExplicit('r2');
    final plays = audio.playCalls;
    audio.emit(event(PlaybackAudioEventType.focusRegained, 'r1', 1, 'a'));
    await pumpEventQueue();
    expect(audio.playCalls, plays);
    expect(controller.snapshot.status, PlaybackStatus.paused);
  });

  test('autoplay=false blocked successor does not resume on regain', () async {
    await controller.play('r1', 'a', const TrackQuery());
    await controller.togglePlayPause('r2');
    audio.deferLoads = true;
    final a = controller.queueSnapshot.source.first;
    final removing = controller.removeQueueEntry('r3', a.entryId);
    await pumpEventQueue();
    audio.emit(event(PlaybackAudioEventType.focusLost, 'r2', 1, 'a'));
    await pumpEventQueue();
    audio.completeLoad('r3');
    await removing;
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.paused);
    final plays = audio.playCalls;
    audio.emit(event(PlaybackAudioEventType.focusRegained, 'r3', 2, 'b'));
    await pumpEventQueue();
    expect(audio.playCalls, plays);
    expect(controller.snapshot.status, PlaybackStatus.paused);
  });

  // Round-4: previous restart derived from a remove-current candidate
  // must not resurrect the deleted outgoing track.
  test('previous during remove-current load restarts successor not deleted', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.deferLoads = true;
    final a = controller.queueSnapshot.source.first;
    final removing = controller.removeQueueEntry('r2', a.entryId);
    await pumpEventQueue();
    final previousing = controller.previous('r3');
    await pumpEventQueue();
    audio.completeLoad('r3');
    await previousing;
    audio.completeLoad('r2');
    await removing;
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.playing);
    expect(controller.queueSnapshot.source.map((e) => e.track.id), ['b']);
  });

  test('previous past restart threshold during remove-current load keeps successor', () async {
    await controller.playTracks('r1', [track('x'), track('a'), track('b')], 'a');
    audio.emit(event(PlaybackAudioEventType.position, 'r1', 1, 'a', positionMs: 4000));
    audio.deferLoads = true;
    final a = controller.queueSnapshot.source[1];
    final removing = controller.removeQueueEntry('r2', a.entryId);
    await pumpEventQueue();
    final previousing = controller.previous('r3');
    await pumpEventQueue();
    audio.completeLoad('r3');
    await previousing;
    audio.completeLoad('r2');
    await removing;
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.playing);
    expect(controller.queueSnapshot.source.map((e) => e.track.id), ['x', 'b']);
  });

  // Round-4: toggle during remove-current load flips effective state.
  test('toggle during autoplay=false remove-current load plays successor', () async {
    await controller.play('r1', 'a', const TrackQuery());
    await controller.togglePlayPause('r2');
    audio.deferLoads = true;
    final a = controller.queueSnapshot.source.first;
    final removing = controller.removeQueueEntry('r3', a.entryId);
    await pumpEventQueue();
    await controller.togglePlayPause('r4');
    audio.completeLoad('r3');
    await removing;
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.playing);
  });

  test('double toggle during remove-current load ends playing successor', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.deferLoads = true;
    final a = controller.queueSnapshot.source.first;
    final removing = controller.removeQueueEntry('r2', a.entryId);
    await pumpEventQueue();
    await controller.togglePlayPause('r3');
    await controller.togglePlayPause('r4');
    audio.completeLoad('r2');
    await removing;
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.playing);
  });

  // Round-4: resume-on-focus-gain residue / explicitPlay blocked.
  test('focusLost flag then natural load pauseExplicit is not resumed on regain', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.emit(event(PlaybackAudioEventType.focusLost, 'r1', 1, 'a'));
    await pumpEventQueue();
    expect(controller.snapshot.status, PlaybackStatus.paused);
    audio.deferLoads = true;
    audio.emit(event(PlaybackAudioEventType.completed, 'r1', 1, 'a'));
    await pumpEventQueue();
    await controller.pauseExplicit('r2');
    final loadRequest = audio.loadCalls.last.requestId;
    audio.completeLoad(loadRequest);
    await pumpEventQueue();
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.paused);
    final plays = audio.playCalls;
    audio.emit(event(PlaybackAudioEventType.focusRegained, loadRequest, 2, 'b'));
    await pumpEventQueue();
    expect(audio.playCalls, plays);
    expect(controller.snapshot.status, PlaybackStatus.paused);
  });

  test('explicitPlay play-failure blocked commit resumes on focus regain', () async {
    await controller.play('r1', 'a', const TrackQuery());
    await controller.togglePlayPause('r2');
    audio.deferLoads = true;
    final a = controller.queueSnapshot.source.first;
    final removing = controller.removeQueueEntry('r3', a.entryId);
    await pumpEventQueue();
    await controller.playExplicit('r4');
    final gate = Completer<void>();
    audio.playGate = gate;
    audio.completeLoad('r3');
    await pumpEventQueue();
    audio.emit(event(PlaybackAudioEventType.focusLost, 'r3', 2, 'b'));
    await pumpEventQueue();
    audio.failPlay = true;
    gate.complete();
    audio.playGate = null;
    await removing;
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.paused);
    audio.failPlay = false;
    final plays = audio.playCalls;
    audio.emit(event(PlaybackAudioEventType.focusRegained, 'r3', 2, 'b'));
    await pumpEventQueue();
    expect(audio.playCalls, plays + 1);
    expect(controller.snapshot.status, PlaybackStatus.playing);
  });

  // Round-4: optimistic seek supersede restore + play-window seek.
  test('seek during loading then toggle restores outgoing position', () async {
    await controller.play('r1', 'a', const TrackQuery());
    audio.emit(event(PlaybackAudioEventType.position, 'r1', 1, 'a', positionMs: 3000));
    audio.deferLoads = true;
    final switching = controller.next('r2');
    await pumpEventQueue();
    await controller.seek('r3', 8000);
    expect(controller.snapshot.positionMs, 8000);
    await controller.togglePlayPause('r4');
    expect(controller.snapshot.currentTrackId, 'a');
    expect(controller.snapshot.status, PlaybackStatus.paused);
    expect(controller.snapshot.positionMs, 3000);
    await pumpEventQueue();
    expect(store.stored?.snapshot.positionMs, 3000);
    audio.completeLoad('r2');
    await switching;
    expect(controller.snapshot.currentTrackId, 'a');
    expect(controller.snapshot.positionMs, 3000);
  });

  test('seek during gateway play window is applied before playing commit', () async {
    await controller.play('r1', 'a', const TrackQuery());
    final gate = Completer<void>();
    audio.playGate = gate;
    final switching = controller.next('r2');
    await pumpEventQueue();
    await controller.seek('r3', 8000);
    expect(controller.snapshot.positionMs, 8000);
    gate.complete();
    audio.playGate = null;
    await switching;
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.playing);
    expect(controller.snapshot.positionMs, 8000);
    expect(audio.seekCalls, contains(8000));
  });

  test('seek during pause-after-play window applies before paused commit', () async {
    await controller.play('r1', 'a', const TrackQuery());
    final playGate = Completer<void>();
    audio.playGate = playGate;
    final switching = controller.next('r2');
    await pumpEventQueue();
    await controller.pauseExplicit('r3');
    final pauseGate = Completer<void>();
    audio.pauseGate = pauseGate;
    playGate.complete();
    audio.playGate = null;
    await pumpEventQueue();
    await controller.seek('r4', 6000);
    pauseGate.complete();
    audio.pauseGate = null;
    await switching;
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.paused);
    expect(controller.snapshot.positionMs, 6000);
    expect(audio.seekCalls, contains(6000));
  });

  test('natural end emits skipped_single and skipped_multiple burst notices', () async {
    resolver.queueTracks = [track('a'), track('x'), track('b')];
    await controller.play('r1', 'a', const TrackQuery());
    audio.failingTracks.add('x');

    audio.emit(event(PlaybackAudioEventType.completed, 'r1', 1, 'a'));
    await pumpEventQueue();
    await pumpEventQueue();

    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.playing);
    expect(controller.snapshot.notice, 'skipped_single');
    expect(controller.snapshot.noticeCount, 1);
    expect(controller.snapshot.noticeTrackTitle, 'Track x');

    // Now test skipping two consecutive tracks (one already failed, one newly failing).
    resolver.queueTracks = [track('a'), track('x'), track('y'), track('b')];
    await controller.play('r2', 'a', const TrackQuery());
    audio.failingTracks.addAll(['x', 'y']);

    audio.emit(event(PlaybackAudioEventType.completed, 'r2', 2, 'a'));
    await pumpEventQueue();
    await pumpEventQueue();

    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.notice, 'skipped_multiple');
    expect(controller.snapshot.noticeCount, 2);
  });

  test('natural end in sequence with only failed tail stops cleanly with notice', () async {
    resolver.queueTracks = [track('a'), track('x'), track('y')];
    await controller.play('r1', 'a', const TrackQuery());
    audio.failingTracks.addAll(['x', 'y']);

    audio.emit(event(PlaybackAudioEventType.completed, 'r1', 1, 'a'));
    await pumpEventQueue();
    await pumpEventQueue();

    expect(controller.snapshot.status, PlaybackStatus.error);
    expect(controller.snapshot.error, 'queue_all_unplayable');
    expect(controller.snapshot.notice, 'queue_all_unplayable');
  });

  test('repeat one failure stops on current track even when skipErrors is on', () async {
    controller.skipErrors = true;
    resolver.queueTracks = [track('a'), track('b')];
    await controller.play('r1', 'a', const TrackQuery());
    await controller.setMode('r2', PlaybackMode.one);
    final req = controller.snapshot.requestId;
    final ver = controller.snapshot.queueVersion;

    audio.emit(event(PlaybackAudioEventType.failure, req, ver, 'a'));
    await pumpEventQueue();
    await pumpEventQueue();

    expect(controller.snapshot.currentTrackId, 'a');
    expect(controller.snapshot.status, PlaybackStatus.error);
    expect(controller.snapshot.notice, 'loop_one_failed_stopped');
    expect(audio.loadCalls.map((call) => call.track.id), ['a']);
  });

  test('system media controls auto-skip in requested direction when skipErrors is on', () async {
    resolver.queueTracks = [track('a'), track('x'), track('b')];
    await controller.play('r1', 'a', const TrackQuery());
    audio.failingTracks.add('x');

    final forward = await controller.nextFromSystem('sys-next');
    expect(forward.currentTrackId, 'b');
    expect(forward.status, PlaybackStatus.playing);
    expect(forward.notice, 'skipped_single');
    expect(forward.noticeTrackTitle, 'Track x');

    final back = await controller.previousFromSystem('sys-prev');
    expect(back.currentTrackId, 'a');
    expect(back.status, PlaybackStatus.playing);
    expect(back.notice, 'skipped_single');
    expect(back.noticeTrackTitle, 'Track x');
  });

  test('system media controls stop truthfully when skipErrors is off', () async {
    controller.skipErrors = false;
    resolver.queueTracks = [track('a'), track('x'), track('b')];
    await controller.play('r1', 'a', const TrackQuery());
    audio.failingTracks.add('x');

    final result = await controller.nextFromSystem('sys-next');
    expect(result.currentTrackId, 'x');
    expect(result.status, PlaybackStatus.error);
    expect(result.notice, 'manual_track_unplayable_stopped');
  });

  test('failure classification separates unsupported format and temporary IO', () {
    const kgm = Track(
      id: 'k1',
      title: 'Encrypted',
      artistName: 'Artist',
      uri: 'file:///music/song.kgm',
      availability: 'available',
    );
    final kgmRecord = classifyPlaybackFailure(StateError('Source error (2000)'), track: kgm);
    expect(kgmRecord.reason, TrackFailureReason.unsupportedFormat);
    expect(kgmRecord.scope, TrackFailureScope.persistent);

    const mp3 = Track(
      id: 'm1',
      title: 'Song',
      artistName: 'Artist',
      uri: 'file:///music/song.mp3',
      availability: 'available',
    );
    final ioRecord = classifyPlaybackFailure(StateError('playback_start_timeout'), track: mp3);
    expect(ioRecord.reason, TrackFailureReason.ioTemporary);
    expect(ioRecord.scope, TrackFailureScope.session);

    final formatRecord = classifyPlaybackFailure(
      StateError('UnrecognizedInputFormatException (3001)'),
      track: mp3,
    );
    expect(formatRecord.reason, TrackFailureReason.unsupportedFormat);
    expect(formatRecord.scope, TrackFailureScope.persistent);
  });

  test('reconcileFailedTracks clears session failures and changed persistent files', () async {
    final engine = PlaybackController(
      trackResolver: resolver,
      audioGateway: audio,
      snapshotRepository: store,
      notificationPermission: notifications,
      failedTrackRecords: const {
        'temp': TrackFailureRecord(
          reason: TrackFailureReason.ioTemporary,
          scope: TrackFailureScope.session,
          recordedAtMs: 1,
        ),
        'same': TrackFailureRecord(
          reason: TrackFailureReason.unsupportedFormat,
          scope: TrackFailureScope.persistent,
          recordedAtMs: 1,
          sizeBytes: 100,
          mtimeMs: 10,
        ),
        'changed': TrackFailureRecord(
          reason: TrackFailureReason.unsupportedFormat,
          scope: TrackFailureScope.persistent,
          recordedAtMs: 1,
          sizeBytes: 100,
          mtimeMs: 10,
        ),
      },
    );
    addTearDown(engine.dispose);

    engine.reconcileFailedTracks(const {
      'same': TrackFileFingerprint(availability: 'available', sizeBytes: 100, mtimeMs: 10),
      'changed': TrackFileFingerprint(availability: 'available', sizeBytes: 200, mtimeMs: 10),
    });

    expect(engine.isFailed('temp'), isFalse);
    expect(engine.isFailed('same'), isTrue);
    expect(engine.isFailed('changed'), isFalse);
  });
}
