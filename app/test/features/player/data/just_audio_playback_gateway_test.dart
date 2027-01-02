import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/data/just_audio_playback_gateway.dart';
import 'package:minusic/features/player/domain/playback_audio_gateway.dart';

Track track(String id) => Track(
  id: id,
  title: 'Track $id',
  artistName: 'Artist',
  uri: 'content://audio/$id',
  availability: 'available',
  durationMs: 10000,
);

class LoadCall {
  const LoadCall(this.trackId, this.positionMs);

  final String trackId;
  final int positionMs;

  @override
  bool operator ==(Object other) =>
      other is LoadCall && other.trackId == trackId && other.positionMs == positionMs;

  @override
  int get hashCode => Object.hash(trackId, positionMs);
}

class FakePlayer implements PlaybackPlayer {
  final _events = StreamController<PlaybackPlayerEvent>.broadcast(sync: true);
  final setTrackCalls = <LoadCall>[];
  final failingTracks = <String>{};
  // Fail only the next setTrack for these ids (consumed on use), so a
  // restore can fail after the same track loaded fine before.
  final failNextTracks = <String>{};
  Completer<void>? loadGate;
  final loadGates = <String, Completer<void>>{};
  // Gates consumed one per setTrack call for an id, so only a later
  // restore of an already-loaded track can be made to hang.
  final loadGateQueues = <String, List<Completer<void>>>{};
  var pauseCalls = 0;
  var playCalls = 0;
  var playing = false;
  final volumeCalls = <double>[];
  var disposed = false;
  Future<void> Function(double volume)? onSetVolume;
  Completer<void>? playGate;
  Completer<void>? pauseGate;
  Object? playError;
  // Models the platform start landing late, after play() already threw
  // its start timeout: completing this gate flips [playing] on unless a
  // pause was issued after the failure (just_audio pause semantics).
  Completer<void>? lateStartGate;
  var _pausedSincePlayError = false;
  final seekCalls = <int>[];

  @override
  Stream<PlaybackPlayerEvent> get events => _events.stream;

  void emitPosition(int positionMs) => _events.add(
    PlaybackPlayerEvent(type: PlaybackAudioEventType.position, positionMs: positionMs),
  );

  void emitFailure() => _events.add(
    PlaybackPlayerEvent(type: PlaybackAudioEventType.failure, error: StateError('decode')),
  );

  @override
  Future<int> setTrack(Track track, int initialPositionMs) async {
    setTrackCalls.add(LoadCall(track.id, initialPositionMs));
    final queue = loadGateQueues[track.id];
    final gate = (queue != null && queue.isNotEmpty)
        ? queue.removeAt(0)
        : loadGates[track.id] ?? loadGate;
    if (gate != null) await gate.future;
    if (failNextTracks.remove(track.id)) throw Exception('decode');
    if (failingTracks.contains(track.id)) throw Exception('decode');
    return track.durationMs ?? 0;
  }

  @override
  Future<void> pause() async {
    pauseCalls += 1;
    final gate = pauseGate;
    if (gate != null) await gate.future;
    playing = false;
    _pausedSincePlayError = true;
  }

  @override
  Future<void> play() async {
    playCalls += 1;
    _pausedSincePlayError = false;
    final gate = playGate;
    if (gate != null) await gate.future;
    final error = playError;
    if (error != null) {
      final lateStart = lateStartGate;
      if (lateStart != null) {
        unawaited(
          lateStart.future.then((_) {
            if (!_pausedSincePlayError) playing = true;
          }),
        );
      }
      throw error;
    }
    playing = true;
  }

  @override
  Future<void> seek(int positionMs) async => seekCalls.add(positionMs);

  @override
  Future<void> setVolume(double volume) async {
    volumeCalls.add(volume);
    final hook = onSetVolume;
    if (hook != null) await hook(volume);
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await _events.close();
  }
}

class FakePlayerFactory implements PlaybackPlayerFactory {
  final players = <FakePlayer>[];
  final failingOnCreate = <String>{};
  void Function(FakePlayer player)? onCreate;

  @override
  PlaybackPlayer create() {
    final player = FakePlayer()..failingTracks.addAll(failingOnCreate);
    onCreate?.call(player);
    players.add(player);
    return player;
  }
}

class FakeSession implements AudioSessionDriver {
  final _events = StreamController<PlaybackAudioEventType>.broadcast();
  final activeCalls = <bool>[];
  Completer<void>? activeGate;

  void emit(PlaybackAudioEventType type) => _events.add(type);

  @override
  Stream<PlaybackAudioEventType> get events => _events.stream;

  @override
  Future<void> setActive(bool active) async {
    activeCalls.add(active);
    final gate = activeGate;
    if (gate != null) await gate.future;
  }

  @override
  Future<void> dispose() async {
    await _events.close();
  }
}

class FakePlaylistDeck extends FakePlayer implements PlaylistDeck {
  final staged = <String?>[];
  FutureOr<void> Function(Track? next)? onStage;

  @override
  Future<void> stage(Track? next) async {
    staged.add(next?.id);
    await onStage?.call(next);
  }

  void advance() => _events.add(
    const PlaybackPlayerEvent(
      type: PlaybackAudioEventType.completed,
      advanced: true,
      durationMs: 10000,
    ),
  );

  void fail() => _events.add(
    PlaybackPlayerEvent(
      type: PlaybackAudioEventType.failure,
      error: Exception('boundary source decode'),
    ),
  );
}

class DeckFactory implements PlaybackPlayerFactory {
  final players = <FakePlaylistDeck>[];
  @override
  FakePlaylistDeck create() {
    final p = FakePlaylistDeck();
    players.add(p);
    return p;
  }
}

void main() {
  late FakePlayerFactory factory;
  late FakeSession session;
  late JustAudioPlaybackGateway gateway;

  setUp(() {
    factory = FakePlayerFactory();
    session = FakeSession();
    gateway = JustAudioPlaybackGateway(factory: factory, session: session);
  });

  tearDown(() async {
    await gateway.dispose();
  });

  Future<void> waitUntil(bool Function() condition) async {
    for (var i = 0; i < 200 && !condition(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(condition(), isTrue);
  }

  group('song transitions', () {
    late DeckFactory decks;
    late FakePlaylistDeck first;
    setUp(() async {
      await gateway.dispose();
      session = FakeSession();
      decks = DeckFactory();
      gateway = JustAudioPlaybackGateway(factory: decks, session: session);
      await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
      await gateway.play('r1', 1);
      first = decks.players.single;
    });
    Future<void> next(String id) async {
      await gateway.load(track: track(id), requestId: 'r2', queueVersion: 2);
      await gateway.play('r2', 2);
    }

    Future<FakePlaylistDeck> warm() async {
      gateway.updateTransition(mode: SongTransition.crossfade, seconds: 1.5);
      gateway.previewNext(track('b'));
      first.emitPosition(5000);
      await Future<void>.delayed(Duration.zero);
      return decks.players[1];
    }

    test('off loads only on demand', () async {
      gateway.updateTransition(mode: SongTransition.off, seconds: 3);
      gateway.previewNext(track('b'));
      first.emitPosition(9000);
      await Future<void>.delayed(Duration.zero);
      expect(first.staged, isEmpty);
      expect(decks.players, hasLength(1));
      expect(gateway.handoffPending, isFalse);
      await next('b');
      expect(first.setTrackCalls.last.trackId, 'b');
    });
    test('gapless replaces a queued item and adopts the native advance once', () async {
      final events = <PlaybackAudioEvent>[];
      final sub = gateway.events.listen(events.add);
      gateway.previewNext(track('b'));
      await Future<void>.delayed(Duration.zero);
      gateway.previewNext(track('c'));
      await Future<void>.delayed(Duration.zero);
      expect(first.staged, ['b', 'c']);
      first.advance();
      first.advance();
      expect(gateway.handoffPending, isTrue);
      await next('c');
      first.emitPosition(100);
      await Future<void>.delayed(Duration.zero);
      expect(events.where((e) => e.type == PlaybackAudioEventType.completed).single.trackId, 'a');
      expect(events.last.trackId, 'c');
      expect(events.last.requestId, 'r2');
      expect(first.setTrackCalls, const [LoadCall('a', 0)]);
      expect(first.seekCalls, isEmpty);
      expect(first.staged.last, isNull);
      await sub.cancel();
    });
    test('boundary failure prevents adopting a broken staged source', () async {
      gateway.previewNext(track('b'));
      await Future<void>.delayed(Duration.zero);
      first.advance();
      expect(gateway.handoffPending, isTrue);
      first.fail();

      first.failingTracks.add('b');
      await expectLater(
        gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2),
        throwsException,
      );
      expect(first.setTrackCalls, const [LoadCall('a', 0), LoadCall('b', 0), LoadCall('a', 0)]);
    });
    test('boundary failure reloads next source explicitly instead of silent adopt', () async {
      gateway.previewNext(track('b'));
      await Future<void>.delayed(Duration.zero);
      first.advance();
      first.fail();

      await next('b');
      expect(first.setTrackCalls, const [LoadCall('a', 0), LoadCall('b', 0)]);
      expect(first.playing, isTrue);
      expect(gateway.handoffPending, isFalse);
    });
    test('failure during boundary stage cleanup reloads without leaking bad event', () async {
      final events = <PlaybackAudioEvent>[];
      final sub = gateway.events.listen(events.add);
      gateway.previewNext(track('b'));
      await Future<void>.delayed(Duration.zero);
      first.advance();

      var failedDuringStage = false;
      first.onStage = (nextTrack) {
        if (nextTrack == null && !failedDuringStage) {
          failedDuringStage = true;
          first.fail();
        }
      };

      await next('b');

      expect(failedDuringStage, isTrue);
      expect(first.setTrackCalls, const [LoadCall('a', 0), LoadCall('b', 0)]);
      expect(first.playing, isTrue);
      expect(gateway.handoffPending, isFalse);
      expect(events.where((e) => e.type == PlaybackAudioEventType.failure), isEmpty);
      await sub.cancel();
    });
    test('gapless adopt caches duration emitted during stage cleanup', () async {
      gateway.previewNext(track('b'));
      await Future<void>.delayed(Duration.zero);
      first._events.add(
        const PlaybackPlayerEvent(
          type: PlaybackAudioEventType.completed,
          advanced: true,
          durationMs: 0,
        ),
      );
      first.onStage = (nextTrack) {
        if (nextTrack == null) {
          first._events.add(
            const PlaybackPlayerEvent(type: PlaybackAudioEventType.duration, durationMs: 23456),
          );
        }
      };

      final duration = await gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2);

      expect(duration, 23456);
      expect(first.setTrackCalls, const [LoadCall('a', 0)]);
    });

    test('mix begins at the configured boundary and seek retires the tail', () async {
      final second = await warm();
      expect(second.playing, isFalse);
      expect(second.volumeCalls.last, 0);
      first.emitPosition(8400);
      expect(gateway.handoffPending, isFalse);
      first.emitPosition(8500);
      expect(gateway.handoffPending, isTrue);
      await next('b');
      await waitUntil(() => second.volumeCalls.last > 0);
      expect(first.playing && second.playing, isTrue);
      expect(first.volumeCalls.last + second.volumeCalls.last, closeTo(1, .01));
      await gateway.seek('r2', 2, 2000);
      await waitUntil(() => first.disposed);
      expect(second.volumeCalls.last, 1);
      expect(second.seekCalls, [2000]);
    });
    test('device loss stops both sides of an overlap', () async {
      final second = await warm();
      first.emitPosition(9000);
      await next('b');
      session.emit(PlaybackAudioEventType.deviceLost);
      await waitUntil(() => first.disposed && !second.playing);
      expect(first.playing, isFalse);
    });
    test('short remaining window ends with a single full volume deck', () async {
      final second = await warm();
      first.emitPosition(9800);
      await next('b');
      await waitUntil(() => first.disposed);
      expect(second.volumeCalls.last, 1);
      expect(second.playing, isTrue);
    });
    test('changing modes cancels speculative loading', () async {
      final second = await warm();
      gateway.updateTransition(mode: SongTransition.off, seconds: 3);
      await waitUntil(() => second.disposed);
      first.emitPosition(9100);
      expect(gateway.handoffPending, isFalse);
      expect(first.playing, isTrue);
    });
  });

  test('a failed load restores the previous source at its position, paused', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await gateway.play('r1', 1);
    final player = factory.players.single;
    player.emitPosition(4000);
    player.failingTracks.add('b');

    await expectLater(
      gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2),
      throwsException,
    );

    expect(player.setTrackCalls, const [LoadCall('a', 0), LoadCall('b', 0), LoadCall('a', 4000)]);
    // Confirmed behaviour: restored previous stays paused, no resume.
    expect(player.playCalls, 1);
    expect(player.pauseCalls, 1);
    expect(session.activeCalls.last, isFalse);
  });

  test('a failed load keeps a paused previous track paused', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    final player = factory.players.single;
    player.emitPosition(2500);
    player.failingTracks.add('b');

    await expectLater(
      gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2),
      throwsException,
    );

    expect(player.setTrackCalls, const [LoadCall('a', 0), LoadCall('b', 0), LoadCall('a', 2500)]);
    expect(player.playCalls, 0);
  });

  test('progress of a restored track keeps its original request id', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await gateway.play('r1', 1);
    final player = factory.players.single;
    player.failingTracks.add('b');
    await expectLater(
      gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2),
      throwsException,
    );
    final events = <PlaybackAudioEvent>[];
    final subscription = gateway.events.listen(events.add);

    player.emitPosition(4200);
    await Future<void>.delayed(Duration.zero);
    await subscription.cancel();

    expect(events.single.trackId, 'a');
    // The failed request must not pollute the restored track's tags, or
    // its progress/completion events would be dropped as stale.
    expect(events.single.requestId, 'r1');
    expect(events.single.queueVersion, 1);
  });

  test('a failed first load has nothing to restore', () async {
    factory.failingOnCreate.add('a');
    await expectLater(
      gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1),
      throwsException,
    );

    expect(factory.players.single.setTrackCalls.map((call) => call.trackId), ['a']);
  });

  test('crossfade fades in on play and out before pausing', () async {
    gateway.updateCrossfade(enabled: true, seconds: 0.5);
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await gateway.play('r1', 1);
    final player = factory.players.single;
    expect(player.volumeCalls.first, 0);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    expect(player.volumeCalls.last, 1);

    await gateway.pause('r1', 1);
    expect(player.pauseCalls, 0);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    expect(player.pauseCalls, 1);
    expect(player.volumeCalls, contains(0));
    expect(player.volumeCalls.last, 1);
  });

  test('successful loads reuse one player', () async {
    for (final (index, id) in ['a', 'b', 'c'].indexed) {
      await gateway.load(track: track(id), requestId: 'r$index', queueVersion: index + 1);
    }

    expect(factory.players.length, 1);
    expect(factory.players.single.setTrackCalls.map((call) => call.trackId), ['a', 'b', 'c']);
  });

  test('a stale load never restores its old source over a newer load', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    final player = factory.players.single;
    final olderGate = Completer<void>();
    player.loadGate = olderGate;
    final older = gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2);
    // Loads are serialized; let the older one reach the player first.
    await Future<void>.delayed(Duration.zero);
    final newerGate = Completer<void>();
    player.loadGate = newerGate;
    final newer = gateway.load(track: track('c'), requestId: 'r3', queueVersion: 3);
    player.failingTracks.add('b');
    olderGate.complete();

    await expectLater(older, throwsStateError);
    newerGate.complete();
    await newer;

    expect(player.setTrackCalls.map((call) => call.trackId), ['a', 'b', 'c']);
    expect(factory.players.length, 1);
  });

  test('discard of the only loaded track pauses and clears it', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await gateway.play('r1', 1);

    await gateway.discard('r1');

    expect(factory.players.single.disposed, isFalse);
    expect(factory.players.single.pauseCalls, 1);
    await expectLater(gateway.play('r1', 1), throwsStateError);
  });

  test('discard restores the previous source and keeps it paused', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await gateway.play('r1', 1);
    final player = factory.players.single;
    player.emitPosition(4000);
    await gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2);

    await gateway.discard('r2');

    expect(player.setTrackCalls, const [LoadCall('a', 0), LoadCall('b', 0), LoadCall('a', 4000)]);
    expect(player.playCalls, 1);
    expect(player.pauseCalls, 1);
    final events = <PlaybackAudioEvent>[];
    final subscription = gateway.events.listen(events.add);
    player.emitPosition(4500);
    await Future<void>.delayed(Duration.zero);
    await subscription.cancel();
    expect(events.single.requestId, 'r1');
    expect(events.single.trackId, 'a');
  });

  test('discard is a no-op once a newer load owns the player', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2);

    await gateway.discard('r1');

    expect(factory.players.single.setTrackCalls.map((call) => call.trackId), ['a', 'b']);
  });

  test('play with nothing loaded fails explicitly', () async {
    await expectLater(gateway.play('r1', 1), throwsStateError);
  });

  test('a play superseded while activating the session fails explicitly', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    final gate = Completer<void>();
    session.activeGate = gate;
    final playing = gateway.play('r1', 1);
    final pausing = gateway.pause('r1', 1, immediate: true);
    gate.complete();

    await expectLater(playing, throwsStateError);
    await pausing;
    expect(factory.players.single.playCalls, 0);
  });

  test('device loss pauses immediately and fails a pending play', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await gateway.play('r1', 1);
    final player = factory.players.single;
    expect(player.pauseCalls, 0);

    session.emit(PlaybackAudioEventType.deviceLost);
    await Future<void>.delayed(Duration.zero);

    expect(player.pauseCalls, 1);
    expect(session.activeCalls.last, isFalse);
  });

  test('duck lowers volume without pausing and restores it after', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await gateway.play('r1', 1);
    final player = factory.players.single;

    session.emit(PlaybackAudioEventType.duckStart);
    await Future<void>.delayed(Duration.zero);
    expect(player.volumeCalls.last, 0.2);
    expect(player.pauseCalls, 0);

    session.emit(PlaybackAudioEventType.duckEnd);
    await Future<void>.delayed(Duration.zero);
    expect(player.volumeCalls.last, 1);
    expect(player.pauseCalls, 0);
  });

  test('dispose releases audio focus', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await gateway.play('r1', 1);

    await gateway.dispose();

    expect(session.activeCalls, [true, false]);
  });

  test('disabling crossfade during pause fade pauses player immediately', () async {
    gateway.updateCrossfade(enabled: true, seconds: 0.5);
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await gateway.play('r1', 1);
    final player = factory.players.single;
    await Future<void>.delayed(const Duration(milliseconds: 120));

    await gateway.pause('r1', 1);
    expect(player.pauseCalls, 0);

    gateway.updateCrossfade(enabled: false, seconds: 0.5);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(player.pauseCalls, 1);
    expect(player.volumeCalls.last, 1);
  });

  test('immediate pause skips crossfade envelope', () async {
    gateway.updateCrossfade(enabled: true, seconds: 0.5);
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await gateway.play('r1', 1);
    final player = factory.players.single;

    await gateway.pause('r1', 1, immediate: true);

    expect(player.pauseCalls, 1);
    expect(player.volumeCalls.last, 1);
  });

  test('reverse pause while play volume is pending never restarts playback', () async {
    gateway.updateCrossfade(enabled: true, seconds: 0.5);
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    final player = factory.players.single;
    final volumeGate = Completer<void>();
    final volumeStarted = Completer<void>();
    player.onSetVolume = (volume) async {
      if (volume == 0 && !volumeStarted.isCompleted) {
        volumeStarted.complete();
        await volumeGate.future;
      }
    };

    final playing = gateway.play('r1', 1);
    await volumeStarted.future;
    final pausing = gateway.pause('r1', 1);
    volumeGate.complete();
    // The superseded play is an explicit stale failure, not a silent success.
    await expectLater(playing, throwsStateError);
    await pausing;
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(player.playCalls, 0);
    expect(player.pauseCalls, 1);
    expect(player.volumeCalls.last, 1);
  });

  test('dispose during fade cancels timer', () async {
    gateway.updateCrossfade(enabled: true, seconds: 0.5);
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await gateway.play('r1', 1);
    final player = factory.players.single;
    await Future<void>.delayed(const Duration(milliseconds: 120));

    await gateway.pause('r1', 1);
    expect(player.pauseCalls, 0);

    await gateway.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 700));

    expect(player.disposed, isTrue);
    expect(player.pauseCalls, 0);
  });

  // Regression (review P0-1): just_audio's play() future completes when
  // playback finishes or pauses, not when it starts. The start wait must
  // resolve on playing=true while that future is still pending.
  test('waitForPlaybackStart resolves on playing=true, not play future', () async {
    final playing = StreamController<bool>.broadcast();
    final playFuture = Completer<void>(); // never completes during the track
    var started = false;
    final waiting = waitForPlaybackStart(
      playingStream: playing.stream,
      playFuture: playFuture.future,
      isPlaying: () => started,
      timeout: const Duration(seconds: 5),
    );
    playing.add(false);
    started = true;
    playing.add(true);
    await waiting.timeout(const Duration(seconds: 1));
    await playing.close();
  });

  test('waitForPlaybackStart with already-playing flag fails on early error event', () async {
    final playing = StreamController<bool>.broadcast();
    final errors = StreamController<Object?>.broadcast();
    addTearDown(playing.close);
    addTearDown(errors.close);

    final waiting = waitForPlaybackStart(
      playingStream: playing.stream,
      playFuture: Completer<void>().future,
      isPlaying: () => true,
      timeout: const Duration(seconds: 1),
      errorStream: errors.stream,
    );
    final expectation = expectLater(waiting, throwsStateError);
    errors.add(StateError('decode_failed_mid_start'));
    await expectation;
  });

  test('waitForPlaybackStart with already-playing flag completes after quiet window', () async {
    final playing = StreamController<bool>.broadcast();
    addTearDown(playing.close);

    await waitForPlaybackStart(
      playingStream: playing.stream,
      playFuture: Completer<void>().future,
      isPlaying: () => true,
      timeout: const Duration(seconds: 1),
    ).timeout(const Duration(seconds: 1));
  });

  test('waitForPlaybackStart fails when play ends before starting', () async {
    final playing = StreamController<bool>.broadcast();
    await expectLater(
      waitForPlaybackStart(
        playingStream: playing.stream,
        playFuture: Future<void>.value(),
        isPlaying: () => false,
        timeout: const Duration(seconds: 5),
      ),
      throwsStateError,
    );
    await playing.close();
  });

  test('waitForPlaybackStart propagates play errors and times out', () async {
    final playing = StreamController<bool>.broadcast();
    await expectLater(
      waitForPlaybackStart(
        playingStream: playing.stream,
        playFuture: Future<void>.error(StateError('platform_refused')),
        isPlaying: () => false,
        timeout: const Duration(seconds: 5),
      ),
      throwsStateError,
    );
    await expectLater(
      waitForPlaybackStart(
        playingStream: playing.stream,
        playFuture: Completer<void>().future,
        isPlaying: () => false,
        timeout: const Duration(milliseconds: 50),
      ),
      throwsStateError,
    );
    await playing.close();
  });

  // Regression (review P1-2): device loss during a pending start must
  // fail the play explicitly on the non-crossfade path too.
  test('device loss during pending play start fails the play', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    final player = factory.players.single;
    final gate = Completer<void>();
    player.playGate = gate;
    final playing = gateway.play('r1', 1);
    // Let play() reach the pending player start.
    await Future<void>.delayed(Duration.zero);
    expect(player.playCalls, 1);
    session.emit(PlaybackAudioEventType.deviceLost);
    gate.complete();
    await expectLater(playing, throwsStateError);
    expect(player.pauseCalls, greaterThanOrEqualTo(1));
  });

  // Regression (review B1): a play start timeout while still current
  // must clean up (_playing, fade-in volume, session, best-effort pause)
  // and the pause must stop the platform start landing late, instead of
  // audio starting under a state that already reported failure.
  test('play start timeout cleans up and a late start does not flip state back', () async {
    gateway.updateCrossfade(enabled: true, seconds: 0.5);
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    final player = factory.players.single;
    final lateStart = Completer<void>();
    player.playError = StateError('playback_start_timeout');
    player.lateStartGate = lateStart;

    await expectLater(gateway.play('r1', 1), throwsStateError);

    expect(player.playCalls, 1);
    expect(player.pauseCalls, 1);
    expect(player.volumeCalls.first, 0);
    expect(player.volumeCalls.last, 1);
    expect(session.activeCalls, [true, false]);
    expect(player.playing, isFalse);

    // The underlying start lands after the timeout; nothing flips back.
    lateStart.complete();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(player.playing, isFalse);
    expect(player.playCalls, 1);
    expect(player.pauseCalls, 1);
    expect(player.volumeCalls.last, 1);
    expect(session.activeCalls, [true, false]);
  });

  // Regression (review B2): the load timeout lives in the gateway, and a
  // source landing after it must not overwrite the restored previous
  // source under the previous request's tags.
  test('load timeout restores previous and recovers its late landing', () async {
    final timedGateway = JustAudioPlaybackGateway(
      factory: factory,
      session: session,
      loadTimeout: const Duration(milliseconds: 30),
    );
    addTearDown(timedGateway.dispose);
    await timedGateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await timedGateway.play('r1', 1);
    final player = factory.players.single;
    player.emitPosition(4000);
    final gate = Completer<void>();
    player.loadGates['b'] = gate;

    await expectLater(
      timedGateway.load(track: track('b'), requestId: 'r2', queueVersion: 2),
      throwsA(isA<TimeoutException>()),
    );

    // Timed out, previous source restored at its position and resumed.
    expect(player.setTrackCalls, const [LoadCall('a', 0), LoadCall('b', 0), LoadCall('a', 4000)]);
    // Confirmed behaviour: restored previous stays paused, no resume.
    expect(player.playCalls, 1);
    expect(player.pauseCalls, 1);
    expect(session.activeCalls.last, isFalse);

    // b lands late, overwriting the restored source; recovery puts the
    // expected source back, still paused (no auto-resume after failure).
    gate.complete();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(player.setTrackCalls, const [
      LoadCall('a', 0),
      LoadCall('b', 0),
      LoadCall('a', 4000),
      LoadCall('a', 4000),
    ]);
    expect(player.playCalls, 1);
    expect(player.pauseCalls, greaterThanOrEqualTo(1));
    expect(player.volumeCalls.last, 1);
  });

  test('load timeout with no previous pauses when the source lands late', () async {
    final timedGateway = JustAudioPlaybackGateway(
      factory: factory,
      session: session,
      loadTimeout: const Duration(milliseconds: 30),
    );
    addTearDown(timedGateway.dispose);
    final gate = Completer<void>();
    // The player only exists once the first load creates it, so install
    // the gate through the factory hook.
    factory.onCreate = (player) => player.loadGates['a'] = gate;

    // No previous/current source: the plain timeout is wrapped in
    // the invalidation type so callers never report restored-paused.
    await expectLater(
      timedGateway.load(track: track('a'), requestId: 'r1', queueVersion: 1),
      throwsA(
        isA<PlaybackSourceInvalidatedException>().having(
          (e) => e.cause,
          'cause',
          isA<TimeoutException>(),
        ),
      ),
    );
    final player = factory.players.single;
    expect(player.setTrackCalls, const [LoadCall('a', 0)]);
    expect(player.pauseCalls, 0);

    gate.complete();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    // Nothing is expected to be loaded, so the late source is paused
    // and the session released rather than left audible.
    expect(player.pauseCalls, 1);
    expect(player.volumeCalls.last, 1);
    expect(session.activeCalls.last, isFalse);
    await expectLater(timedGateway.play('r1', 1), throwsStateError);
  });

  test('timed-out load landing after a newer load restores the newer source', () async {
    final timedGateway = JustAudioPlaybackGateway(
      factory: factory,
      session: session,
      loadTimeout: const Duration(milliseconds: 30),
    );
    addTearDown(timedGateway.dispose);
    await timedGateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await timedGateway.play('r1', 1);
    final player = factory.players.single;
    final gate = Completer<void>();
    player.loadGates['b'] = gate;

    final older = timedGateway.load(track: track('b'), requestId: 'r2', queueVersion: 2);
    final newer = timedGateway.load(track: track('c'), requestId: 'r3', queueVersion: 3);
    // b times out but is already superseded, so it fails stale and the
    // newer load owns the player.
    await expectLater(older, throwsStateError);
    await newer;
    expect(player.setTrackCalls.map((call) => call.trackId), ['a', 'b', 'c']);

    // b lands late over c; recovery restores c, not the pre-b source.
    gate.complete();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(player.setTrackCalls.map((call) => call.trackId), ['a', 'b', 'c', 'c']);
    expect(player.pauseCalls, 0);
  });

  // Regression (review B2): discard's restore must go through the load
  // timeout too; a hung restore used to hang the whole load chain.
  test('discard restore timeout frees the load chain and late landing is recovered', () async {
    final timedGateway = JustAudioPlaybackGateway(
      factory: factory,
      session: session,
      loadTimeout: const Duration(milliseconds: 30),
    );
    addTearDown(timedGateway.dispose);
    await timedGateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await timedGateway.play('r1', 1);
    final player = factory.players.single;
    player.emitPosition(4000);
    await timedGateway.load(track: track('b'), requestId: 'r2', queueVersion: 2);
    final gate = Completer<void>();
    player.loadGateQueues['a'] = [gate];

    await expectLater(
      timedGateway.discard('r2'),
      throwsA(
        isA<PlaybackRestoreFailedException>().having(
          (e) => e.cause,
          'cause',
          isA<TimeoutException>(),
        ),
      ),
    );

    // Source invalidated explicitly: play fails instead of playing b.
    expect(player.pauseCalls, 1);
    expect(session.activeCalls.last, isFalse);
    await expectLater(timedGateway.play('r1', 1), throwsStateError);

    // The chain is free: a later load proceeds despite the hung restore.
    await timedGateway.load(track: track('c'), requestId: 'r3', queueVersion: 3);
    expect(player.setTrackCalls.map((call) => call.trackId), ['a', 'b', 'a', 'c']);

    // The hung restore lands late over c; recovery puts c back.
    gate.complete();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(player.setTrackCalls.map((call) => call.trackId), ['a', 'b', 'a', 'c', 'c']);
  });

  // Regression (review B2): when putting the expected source back after
  // a late landing fails, the wrong source must be invalidated even
  // while playing, so a later play cannot play it under expected tags.
  test('late-source recovery restore failure invalidates after restored-paused failure', () async {
    final timedGateway = JustAudioPlaybackGateway(
      factory: factory,
      session: session,
      loadTimeout: const Duration(milliseconds: 30),
    );
    addTearDown(timedGateway.dispose);
    await timedGateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await timedGateway.play('r1', 1);
    final player = factory.players.single;
    player.emitPosition(4000);
    final gate = Completer<void>();
    player.loadGates['b'] = gate;
    await expectLater(
      timedGateway.load(track: track('b'), requestId: 'r2', queueVersion: 2),
      throwsA(isA<TimeoutException>()),
    );
    expect(player.playCalls, 1);

    player.failNextTracks.add('a');
    gate.complete();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(player.setTrackCalls.map((call) => call.trackId), ['a', 'b', 'a', 'a']);
    // One pause from the failure restore, one from invalidation.
    expect(player.pauseCalls, 2);
    expect(player.volumeCalls.last, 1);
    expect(session.activeCalls.last, isFalse);
    await expectLater(timedGateway.play('r1', 1), throwsStateError);
    expect(player.playCalls, 1);
  });

  // Same, paused: cleanup must not be skipped just because _playing
  // was already false.
  test('late-source recovery restore failure invalidates source while paused', () async {
    final timedGateway = JustAudioPlaybackGateway(
      factory: factory,
      session: session,
      loadTimeout: const Duration(milliseconds: 30),
    );
    addTearDown(timedGateway.dispose);
    await timedGateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    final player = factory.players.single;
    final gate = Completer<void>();
    player.loadGates['b'] = gate;
    await expectLater(
      timedGateway.load(track: track('b'), requestId: 'r2', queueVersion: 2),
      throwsA(isA<TimeoutException>()),
    );
    expect(player.playCalls, 0);

    player.failNextTracks.add('a');
    gate.complete();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(player.setTrackCalls.map((call) => call.trackId), ['a', 'b', 'a', 'a']);
    // One pause from the failure restore, one from invalidation.
    expect(player.pauseCalls, 2);
    expect(session.activeCalls.last, isFalse);
    await expectLater(timedGateway.play('r1', 1), throwsStateError);
    expect(player.playCalls, 0);
  });

  // Regression (final review 2): load + restore double failure must
  // invalidate, notify, and throw a distinct type, never look restored.
  test('load and restore double failure invalidates and notifies', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await gateway.play('r1', 1);
    final player = factory.players.single;
    final events = <PlaybackAudioEvent>[];
    final subscription = gateway.events.listen(events.add);
    addTearDown(subscription.cancel);
    player.failingTracks.add('b');
    player.failNextTracks.add('a');

    await expectLater(
      gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2),
      throwsA(isA<PlaybackRestoreFailedException>()),
    );

    expect(player.playing, isFalse);
    expect(session.activeCalls.last, isFalse);
    expect(events.where((e) => e.type == PlaybackAudioEventType.failure).single.trackId, 'a');
    expect(
      events.where((e) => e.type == PlaybackAudioEventType.failure).single.error,
      isA<PlaybackSourceInvalidatedException>(),
    );
    await expectLater(gateway.play('r1', 1), throwsStateError);
  });

  test('discard restore double failure invalidates and throws distinct type', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await gateway.play('r1', 1);
    final player = factory.players.single;
    await gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2);
    player.failNextTracks.add('a');

    await expectLater(gateway.discard('r2'), throwsA(isA<PlaybackRestoreFailedException>()));
    expect(player.playing, isFalse);
    await expectLater(gateway.play('r1', 1), throwsStateError);
  });

  test('discard distinguishes restored, cleared and superseded', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    expect(await gateway.discard('r1'), PlaybackDiscardResult.cleared);
    await gateway.load(track: track('a'), requestId: 'r2', queueVersion: 2);
    await gateway.load(track: track('b'), requestId: 'r3', queueVersion: 3);
    expect(await gateway.discard('r2'), PlaybackDiscardResult.superseded);
    expect(await gateway.discard('r3'), PlaybackDiscardResult.restored);
  });

  // Regression (final review 2): a restore that times out and lands
  // late must not auto-resume the previous track.
  test('load restore timeout late landing does not auto-resume', () async {
    final timedGateway = JustAudioPlaybackGateway(
      factory: factory,
      session: session,
      loadTimeout: const Duration(milliseconds: 30),
    );
    addTearDown(timedGateway.dispose);
    await timedGateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await timedGateway.play('r1', 1);
    final player = factory.players.single;
    player.failingTracks.add('b');
    final gate = Completer<void>();
    player.loadGateQueues['a'] = [gate];

    await expectLater(
      timedGateway.load(track: track('b'), requestId: 'r2', queueVersion: 2),
      throwsA(
        isA<PlaybackRestoreFailedException>().having(
          (e) => e.cause,
          'cause',
          isA<TimeoutException>(),
        ),
      ),
    );
    expect(player.playing, isFalse);
    gate.complete();
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(player.playCalls, 1);
    expect(player.playing, isFalse);
    await expectLater(timedGateway.play('r1', 1), throwsStateError);
  });

  // Regression (final review 1): play/pause during a gated recovery
  // restore must not veto invalidation when the restore then fails.
  for (final intervenePlay in [true, false]) {
    test(
      'recovery restore failure invalidates despite ${intervenePlay ? 'play' : 'pause'} intervening',
      () async {
        final timedGateway = JustAudioPlaybackGateway(
          factory: factory,
          session: session,
          loadTimeout: const Duration(milliseconds: 30),
        );
        addTearDown(timedGateway.dispose);
        await timedGateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
        await timedGateway.play('r1', 1);
        final player = factory.players.single;
        final bGate = Completer<void>();
        player.loadGates['b'] = bGate;
        await expectLater(
          timedGateway.load(track: track('b'), requestId: 'r2', queueVersion: 2),
          throwsA(isA<TimeoutException>()),
        );
        final recoveryGate = Completer<void>();
        player.loadGateQueues['a'] = [recoveryGate];
        player.failNextTracks.add('a');
        bGate.complete();
        await waitUntil(() => player.setTrackCalls.length == 4);
        if (intervenePlay) {
          // Starts the wrong (late-landed b) source under a's tags.
          await timedGateway.play('r1', 1);
          expect(player.playing, isTrue);
        } else {
          await timedGateway.pause('r1', 1, immediate: true);
        }
        recoveryGate.complete();
        await waitUntil(() => !player.playing && session.activeCalls.last == false);
        await expectLater(timedGateway.play('r1', 1), throwsStateError);
      },
    );
  }

  test('load queued during recovery proceeds after restore failure', () async {
    final timedGateway = JustAudioPlaybackGateway(
      factory: factory,
      session: session,
      loadTimeout: const Duration(milliseconds: 30),
    );
    addTearDown(timedGateway.dispose);
    await timedGateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await timedGateway.play('r1', 1);
    final player = factory.players.single;
    final bGate = Completer<void>();
    player.loadGates['b'] = bGate;
    await expectLater(
      timedGateway.load(track: track('b'), requestId: 'r2', queueVersion: 2),
      throwsA(isA<TimeoutException>()),
    );
    final recoveryGate = Completer<void>();
    player.loadGateQueues['a'] = [recoveryGate];
    player.failNextTracks.add('a');
    bGate.complete();
    await waitUntil(() => player.setTrackCalls.length == 4);
    final queued = timedGateway.load(track: track('c'), requestId: 'r3', queueVersion: 3);
    recoveryGate.complete();
    await queued;
    await timedGateway.play('r3', 3);
    expect(player.playing, isTrue);
    expect(player.setTrackCalls.map((c) => c.trackId), ['a', 'b', 'a', 'a', 'c']);
  });

  test('failed load queued behind discard does not revive discarded source', () async {
    final timedGateway = JustAudioPlaybackGateway(
      factory: factory,
      session: session,
      loadTimeout: const Duration(milliseconds: 30),
    );
    addTearDown(timedGateway.dispose);
    await timedGateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await timedGateway.play('r1', 1);
    final player = factory.players.single;
    await timedGateway.load(track: track('b'), requestId: 'r2', queueVersion: 2);
    final gate = Completer<void>();
    player.loadGateQueues['a'] = [gate];
    player.failNextTracks.add('a');
    player.failingTracks.add('c');
    final discarding = timedGateway.discard('r2');
    await waitUntil(() => player.setTrackCalls.length == 3);
    final queued = timedGateway.load(track: track('c'), requestId: 'r3', queueVersion: 3);
    gate.complete();
    await expectLater(discarding, throwsA(isA<PlaybackRestoreFailedException>()));
    // Queued load failing after invalidation surfaces the
    // invalidation type wrapping the plain decode error, never a
    // plain error the caller would report as restored-paused.
    await expectLater(queued, throwsA(isA<PlaybackSourceInvalidatedException>()));
    expect(player.setTrackCalls.map((c) => c.trackId), ['a', 'b', 'a', 'c']);
    expect(player.playing, isFalse);
    await expectLater(timedGateway.play('r1', 1), throwsStateError);
  });

  // Regression (final review 4): truly playing when recovery runs.
  test('recovery restore failure invalidates while truly playing newer track', () async {
    final timedGateway = JustAudioPlaybackGateway(
      factory: factory,
      session: session,
      loadTimeout: const Duration(milliseconds: 30),
    );
    addTearDown(timedGateway.dispose);
    await timedGateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await timedGateway.play('r1', 1);
    final player = factory.players.single;
    final bGate = Completer<void>();
    player.loadGates['b'] = bGate;
    await expectLater(
      timedGateway.load(track: track('b'), requestId: 'r2', queueVersion: 2),
      throwsA(isA<TimeoutException>()),
    );
    await timedGateway.load(track: track('c'), requestId: 'r3', queueVersion: 3);
    await timedGateway.play('r3', 3);
    expect(player.playing, isTrue);
    player.failNextTracks.add('c');
    bGate.complete();
    await waitUntil(() => !player.playing);
    expect(player.setTrackCalls.map((c) => c.trackId), ['a', 'b', 'a', 'c', 'c']);
    await expectLater(timedGateway.play('r3', 3), throwsStateError);
  });

  test('recovery succeeds then resume play fails keeps source valid for retry', () async {
    final timedGateway = JustAudioPlaybackGateway(
      factory: factory,
      session: session,
      loadTimeout: const Duration(milliseconds: 30),
    );
    addTearDown(timedGateway.dispose);
    await timedGateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await timedGateway.play('r1', 1);
    final player = factory.players.single;
    final bGate = Completer<void>();
    player.loadGates['b'] = bGate;
    await expectLater(
      timedGateway.load(track: track('b'), requestId: 'r2', queueVersion: 2),
      throwsA(isA<TimeoutException>()),
    );
    await timedGateway.load(track: track('c'), requestId: 'r3', queueVersion: 3);
    await timedGateway.play('r3', 3);
    final playsBefore = player.playCalls;
    player.playError = StateError('playback_did_not_start');
    bGate.complete();
    await waitUntil(() => player.playCalls > playsBefore && !player.playing);
    expect(player.setTrackCalls.map((c) => c.trackId), ['a', 'b', 'a', 'c', 'c']);
    expect(session.activeCalls.last, isFalse);
    // Source was restored successfully, so retry plays it directly
    // with no extra setTrack and no invalidation.
    player.playError = null;
    await timedGateway.play('r3', 3);
    expect(player.playing, isTrue);
    expect(player.setTrackCalls.map((c) => c.trackId), ['a', 'b', 'a', 'c', 'c']);
  });

  test('recovery restore failure invalidates despite device loss intervening', () async {
    final timedGateway = JustAudioPlaybackGateway(
      factory: factory,
      session: session,
      loadTimeout: const Duration(milliseconds: 30),
    );
    addTearDown(timedGateway.dispose);
    await timedGateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await timedGateway.play('r1', 1);
    final player = factory.players.single;
    final bGate = Completer<void>();
    player.loadGates['b'] = bGate;
    await expectLater(
      timedGateway.load(track: track('b'), requestId: 'r2', queueVersion: 2),
      throwsA(isA<TimeoutException>()),
    );
    final recoveryGate = Completer<void>();
    player.loadGateQueues['a'] = [recoveryGate];
    player.failNextTracks.add('a');
    bGate.complete();
    await waitUntil(() => player.setTrackCalls.length == 4);
    session.emit(PlaybackAudioEventType.deviceLost);
    await Future<void>.delayed(Duration.zero);
    recoveryGate.complete();
    await waitUntil(() => !player.playing && session.activeCalls.last == false);
    await expectLater(timedGateway.play('r1', 1), throwsStateError);
  });

  test('discard restore failure stops concurrent play of discarded source', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await gateway.play('r1', 1);
    final player = factory.players.single;
    await gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2);
    final gate = Completer<void>();
    player.loadGateQueues['a'] = [gate];
    player.failNextTracks.add('a');
    final discarding = gateway.discard('r2');
    await waitUntil(() => player.setTrackCalls.length == 3);
    await gateway.play('r2', 2);
    expect(player.playing, isTrue);
    gate.complete();
    await expectLater(discarding, throwsA(isA<PlaybackRestoreFailedException>()));
    expect(player.playing, isFalse);
    await expectLater(gateway.play('r1', 1), throwsStateError);
  });

  // Regression (concurrency review 1): discard ownership is the
  // committed source identity, not the mutable event tag. A queued
  // discard must not be falsely superseded by play/pause retagging.
  for (final intervenePlay in [true, false]) {
    test(
      'queued discard is not falsely superseded by ${intervenePlay ? 'play' : 'pause'} retag',
      () async {
        await gateway.load(track: track('a'), requestId: 'r0', queueVersion: 1);
        await gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2);
        final player = factory.players.single;
        final cGate = Completer<void>();
        player.loadGates['c'] = cGate;
        player.failingTracks.add('c');
        player.failNextTracks.add('b');
        final loading = gateway.load(track: track('c'), requestId: 'r3', queueVersion: 3);
        await waitUntil(() => player.setTrackCalls.length == 3);
        final discarding = gateway.discard('r2');
        if (intervenePlay) {
          await gateway.play('r1', 1);
          expect(player.playing, isTrue);
        } else {
          await gateway.pause('r1', 1, immediate: true);
        }
        cGate.complete();
        // c fails and restoring b fails too: source invalidated, so
        // the queued discard finds no owner and the wrong source
        // (b) must not be playable afterwards.
        await expectLater(loading, throwsA(isA<PlaybackRestoreFailedException>()));
        expect(await discarding, PlaybackDiscardResult.superseded);
        expect(player.playing, isFalse);
        await expectLater(gateway.play('r1', 1), throwsStateError);
      },
    );
  }

  test('discard after pause/seek/retag retag still restores previous', () async {
    await gateway.load(track: track('a'), requestId: 'r0', queueVersion: 1);
    await gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2);
    await gateway.pause('r1', 1, immediate: true);
    await gateway.seek('r1', 1, 1000);
    await gateway.retag('r1', 1);
    expect(await gateway.discard('r2'), PlaybackDiscardResult.restored);
    final player = factory.players.single;
    expect(player.setTrackCalls.last.trackId, 'a');
    expect(player.playing, isFalse);
  });

  // Regression (concurrency review 4): a gated play landing after
  // invalidation (discard double failure) or after a late pause must
  // be stopped at settle time, not left playing the wrong source.
  test('gated play landing after discard double failure is stopped', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2);
    final player = factory.players.single;
    final restoreGate = Completer<void>();
    player.loadGateQueues['a'] = [restoreGate];
    player.failNextTracks.add('a');
    final discarding = gateway.discard('r2');
    await waitUntil(() => player.setTrackCalls.length == 3);
    final playGate = Completer<void>();
    player.playGate = playGate;
    final playing = gateway.play('r2', 2);
    await waitUntil(() => player.playCalls == 1);
    restoreGate.complete();
    await expectLater(discarding, throwsA(isA<PlaybackRestoreFailedException>()));
    expect(player.playing, isFalse);
    // The platform start lands only now, after invalidation's pause.
    playGate.complete();
    await expectLater(playing, throwsStateError);
    expect(player.playing, isFalse);
  });

  test('gated play landing after a late pause is stopped', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    final player = factory.players.single;
    final playGate = Completer<void>();
    player.playGate = playGate;
    final playing = gateway.play('r1', 1);
    await waitUntil(() => player.playCalls == 1);
    // The pause fully completes while the platform start is still
    // gated, so it cannot be what stops the late landing: only the
    // settle-time cleanup pause after playGate releases can.
    await gateway.pause('r1', 1, immediate: true);
    final pauseCallsAfterPause = player.pauseCalls;
    expect(player.playing, isFalse);
    playGate.complete();
    await expectLater(playing, throwsStateError);
    expect(player.playing, isFalse);
    expect(player.pauseCalls, greaterThan(pauseCallsAfterPause));
  });

  // Regression (concurrency review 1, restored path): a discard
  // queued behind the gated load it discards must not be falsely
  // superseded by play/pause retagging while it waited; once the
  // load commits, the discard restores the previous source.
  for (final intervenePlay in [true, false]) {
    test(
      'queued discard restores previous despite ${intervenePlay ? 'play' : 'pause'} retag',
      () async {
        await gateway.load(track: track('a'), requestId: 'r0', queueVersion: 1);
        final player = factory.players.single;
        final bGate = Completer<void>();
        player.loadGates['b'] = bGate;
        final restoreGate = Completer<void>();
        player.loadGateQueues['a'] = [restoreGate];
        final loading = gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2);
        await waitUntil(() => player.setTrackCalls.length == 2);
        final discarding = gateway.discard('r2');
        if (intervenePlay) {
          await gateway.play('r1', 1);
          expect(player.playing, isTrue);
        } else {
          await gateway.pause('r1', 1, immediate: true);
        }
        bGate.complete();
        await loading;
        // b committed, then the queued discard restores a, gated so
        // the restored path is observed in flight.
        await waitUntil(() => player.setTrackCalls.length == 3);
        expect(player.setTrackCalls.map((c) => c.trackId), ['a', 'b', 'a']);
        restoreGate.complete();
        expect(await discarding, PlaybackDiscardResult.restored);
        expect(player.setTrackCalls.last.trackId, 'a');
        // An explicit play pressed while the discard was queued
        // resumes the restored source; a pause leaves it paused.
        expect(player.playing, intervenePlay);
      },
    );
  }

  // Regression (concurrency review 6, discard side): explicit-play
  // count is captured at discard enqueue; a play pressed while the
  // discard is queued behind a gated load resumes the restored
  // source instead of leaving it paused.
  test('explicit play while discard queued resumes restored source', () async {
    await gateway.load(track: track('a'), requestId: 'r0', queueVersion: 1);
    final player = factory.players.single;
    final bGate = Completer<void>();
    player.loadGates['b'] = bGate;
    final loading = gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2);
    await waitUntil(() => player.setTrackCalls.length == 2);
    final discarding = gateway.discard('r2');
    await gateway.play('r1', 1);
    expect(player.playing, isTrue);
    bGate.complete();
    await loading;
    expect(await discarding, PlaybackDiscardResult.restored);
    expect(player.setTrackCalls.map((c) => c.trackId), ['a', 'b', 'a']);
    expect(player.playing, isTrue);
  });

  // Regression (concurrency review 6): explicit-play count is
  // captured at enqueue; a play pressed while a load is queued
  // resumes the restored source after that load fails.
  test('explicit play while load queued resumes restored source', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    final player = factory.players.single;
    final xGate = Completer<void>();
    player.loadGates['x'] = xGate;
    final loadingX = gateway.load(track: track('x'), requestId: 'rx', queueVersion: 2);
    await waitUntil(() => player.setTrackCalls.length == 2);
    player.failingTracks.add('b');
    final loadingB = gateway.load(track: track('b'), requestId: 'r2', queueVersion: 3);
    // Explicit play while b is still queued behind gated x.
    await gateway.play('r1', 1);
    expect(player.playing, isTrue);
    xGate.complete();
    // x is stale by the time it lands (b queued behind it); b then
    // fails and a is restored.
    await expectLater(loadingX, throwsStateError);
    await expectLater(loadingB, throwsException);
    // The explicit play pressed while b was queued resumes the
    // restored a instead of leaving it paused.
    expect(player.setTrackCalls.map((c) => c.trackId), ['a', 'x', 'b', 'a']);
    expect(player.playing, isTrue);
  });

  test('manual-style load restores previous source paused on failure', () async {
    final player = FakePlayer();
    final gateway = JustAudioPlaybackGateway(
      factory: _SinglePlayerFactory(player),
      session: FakeSession(),
    );
    addTearDown(gateway.dispose);

    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1, playAfterLoad: true);
    expect(player.playing, isTrue);
    player.pauseCalls = 0;
    player.playCalls = 0;

    player.failingTracks.add('b');
    await expectLater(
      gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2),
      throwsA(anything),
    );
    expect(player.setTrackCalls.map((call) => call.trackId), ['a', 'b', 'a']);
    expect(player.playing, isFalse);
  });

  test('async failure during setTrack window is tagged with incoming track id', () async {
    final player = FakePlayer();
    final gateway = JustAudioPlaybackGateway(
      factory: _SinglePlayerFactory(player),
      session: FakeSession(),
    );
    addTearDown(gateway.dispose);

    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    final gate = Completer<void>();
    player.loadGates['b'] = gate;
    final seen = <PlaybackAudioEvent>[];
    final sub = gateway.events.listen(seen.add);
    addTearDown(sub.cancel);

    final loading = gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2);
    await Future<void>.delayed(Duration.zero);
    player.emitFailure();
    gate.complete();
    await loading;

    final failures = seen.where((e) => e.type == PlaybackAudioEventType.failure).toList();
    expect(failures, isNotEmpty);
    expect(failures.last.trackId, 'b');
  });
}

class _SinglePlayerFactory implements PlaybackPlayerFactory {
  _SinglePlayerFactory(this.player);
  final PlaybackPlayer player;
  @override
  PlaybackPlayer create() => player;
}
