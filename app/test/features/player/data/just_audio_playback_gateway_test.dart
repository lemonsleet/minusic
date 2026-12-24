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

class FakePlayer implements PlaybackPlayer {
  final _events = StreamController<PlaybackPlayerEvent>.broadcast();
  final completer = Completer<int>();
  var pauseCalls = 0;
  var playCalls = 0;
  var disposed = false;
  var failLoad = false;
  var deferLoad = false;
  Completer<void>? pauseCompleter;

  @override
  Stream<PlaybackPlayerEvent> get events => _events.stream;

  @override
  Future<int> setTrack(Track track, int initialPositionMs) {
    if (failLoad) return Future.error(Exception('decode'));
    if (deferLoad) return completer.future;
    return Future.value(track.durationMs ?? 0);
  }

  @override
  Future<void> pause() async {
    pauseCalls += 1;
    final delay = pauseCompleter;
    if (delay != null) await delay.future;
  }

  @override
  Future<void> play() async {
    playCalls += 1;
  }

  @override
  Future<void> seek(int positionMs) async {}

  @override
  Future<void> dispose() async {
    disposed = true;
    await _events.close();
  }
}

class FakePlayerFactory implements PlaybackPlayerFactory {
  final players = <FakePlayer>[];
  var failNext = false;
  var deferNext = false;

  @override
  PlaybackPlayer create() {
    final player = FakePlayer()
      ..failLoad = failNext
      ..deferLoad = deferNext;
    failNext = false;
    deferNext = false;
    players.add(player);
    return player;
  }
}

class FakeSession implements AudioSessionDriver {
  final _events = StreamController<PlaybackAudioEventType>.broadcast();
  final activeCalls = <bool>[];

  @override
  Stream<PlaybackAudioEventType> get events => _events.stream;

  @override
  @override
  Future<void> setActive(bool active) async {
    activeCalls.add(active);
  }

  @override
  Future<void> dispose() async {
    await _events.close();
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

  test('failed candidate leaves the active player untouched', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    final active = factory.players.single;
    factory.failNext = true;

    await expectLater(
      gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2),
      throwsException,
    );

    expect(active.pauseCalls, 0);
    expect(active.disposed, isFalse);
    await gateway.play('r1', 1);
    expect(active.playCalls, 1);
  });

  test('successful candidate pauses and disposes the previous player', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    final previous = factory.players.single;

    await gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2);

    expect(previous.pauseCalls, 1);
    expect(previous.disposed, isTrue);
    await gateway.play('r2', 2);
    expect(factory.players.last.playCalls, 1);
  });

  test('discard disposes a pending candidate without replacing active audio', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    final active = factory.players.single;
    factory.deferNext = true;
    final pending = gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2);
    final candidate = factory.players.last;

    await gateway.discard('r2');
    candidate.completer.complete(10000);
    await expectLater(pending, throwsStateError);

    expect(candidate.disposed, isTrue);
    expect(active.disposed, isFalse);
  });

  test('a newer load during old-player pause cannot corrupt the active player', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    final original = factory.players.single;
    original.pauseCompleter = Completer<void>();
    final older = gateway.load(track: track('b'), requestId: 'r2', queueVersion: 2);
    await pumpEventQueue();
    factory.failNext = true;
    final newer = gateway.load(track: track('c'), requestId: 'r3', queueVersion: 3);
    original.pauseCompleter!.complete();

    await expectLater(older, throwsStateError);
    await expectLater(newer, throwsException);
    await gateway.play('r3', 3);

    expect(original.disposed, isFalse);
    expect(original.playCalls, 2);
    expect(factory.players.last.disposed, isTrue);
  });

  test('dispose releases audio focus', () async {
    await gateway.load(track: track('a'), requestId: 'r1', queueVersion: 1);
    await gateway.play('r1', 1);

    await gateway.dispose();

    expect(session.activeCalls, [true, false]);
  });
}
