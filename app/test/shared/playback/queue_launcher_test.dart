import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_engine.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/ui/player_providers.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';

Track track(String id, {String availability = 'offline'}) =>
    Track(id: id, title: id, artistName: '歌手', uri: 'content://$id', availability: availability);

class _Engine implements PlaybackEngine {
  final calls = <List<String>>[];
  PlaybackSnapshot result = const PlaybackSnapshot();
  @override
  PlaybackSnapshot get snapshot => const PlaybackSnapshot();
  @override
  Future<PlaybackSnapshot> playTracks(
    String requestId,
    List<Track> tracks,
    String trackId, {
    List<String>? entryIds,
    String? selectedEntryId,
  }) async {
    calls.add(tracks.map((e) => e.id).toList());
    expect(trackId, 'b');
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('launch waits for an engine that is still preparing and keeps visible order', () async {
    final ready = Completer<PlaybackEngine>();
    final container = ProviderContainer(
      overrides: [playbackEngineProvider.overrideWith((ref) => ready.future)],
    );
    addTearDown(container.dispose);
    final engine = _Engine();
    final future = launchPlaybackFromTracks(
      container,
      tracks: [track('b'), track('a'), track('c')],
      trackId: 'b',
    );
    await Future<void>.delayed(Duration.zero);
    expect(container.read(undoControllerProvider)?.message, contains('正在准备播放器'));
    expect(engine.calls, isEmpty);
    ready.complete(engine);
    await future;
    expect(engine.calls, [
      ['b', 'a', 'c'],
    ]);
  });

  test('restored-paused failure toasts localized text, never the raw code', () async {
    final engine = _Engine()
      ..result = const PlaybackSnapshot(
        currentTrackId: 'a',
        status: PlaybackStatus.paused,
        error: 'playback_failed_restored_paused',
      );
    final container = ProviderContainer(
      overrides: [playbackEngineProvider.overrideWith((ref) async => engine)],
    );
    addTearDown(container.dispose);
    await launchPlaybackFromTracks(container, tracks: [track('b')], trackId: 'b');
    final message = container.read(undoControllerProvider)?.message;
    expect(message, '起播失败，已恢复上一首并暂停');
    expect(container.read(undoControllerProvider)?.tone, UndoTone.warning);
  });

  test('revoked tracks are blocked consistently before touching the engine', () async {
    final engine = _Engine();
    final container = ProviderContainer(
      overrides: [playbackEngineProvider.overrideWith((ref) async => engine)],
    );
    addTearDown(container.dispose);
    await launchPlaybackFromTracks(
      container,
      tracks: [track('r', availability: 'revoked')],
      trackId: 'r',
    );
    expect(engine.calls, isEmpty);
    expect(container.read(undoControllerProvider)?.message, '授权已撤销');
  });

  test('removed tracks are blocked without interrupting playback', () async {
    final engine = _Engine();
    final container = ProviderContainer(
      overrides: [playbackEngineProvider.overrideWith((ref) async => engine)],
    );
    addTearDown(container.dispose);
    await launchPlaybackFromTracks(
      container,
      tracks: [track('rem', availability: 'removed')],
      trackId: 'rem',
    );
    expect(engine.calls, isEmpty);
    expect(container.read(undoControllerProvider)?.message, '来源已移除');
  });

  test('classified error codes map to localized messages', () async {
    final engine = _Engine()
      ..result = const PlaybackSnapshot(
        currentTrackId: 'b',
        status: PlaybackStatus.error,
        error: 'unsupported_format',
      );
    final container = ProviderContainer(
      overrides: [playbackEngineProvider.overrideWith((ref) async => engine)],
    );
    addTearDown(container.dispose);
    await launchPlaybackFromTracks(
      container,
      tracks: [track('b', availability: 'available')],
      trackId: 'b',
    );
    expect(container.read(undoControllerProvider)?.message, '格式暂不支持');
  });

  testWidgets('async playback feedback is safe after the source widget unmounts', (tester) async {
    final ready = Completer<PlaybackEngine>();
    late BuildContext source;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [playbackEngineProvider.overrideWith((ref) => ready.future)],
        child: Consumer(
          builder: (context, ref, child) {
            source = context;
            return const SizedBox();
          },
        ),
      ),
    );
    final engine = _Engine();
    final future = launchPlaybackFromTracks(source, tracks: [track('b')], trackId: 'b');
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    ready.complete(engine);
    await future;
    expect(tester.takeException(), isNull);
    expect(engine.calls, [
      ['b'],
    ]);
  });

  test('double failure decode_failed toasts generic text, not restored-paused', () async {
    final engine = _Engine()
      ..result = const PlaybackSnapshot(
        currentTrackId: 'a',
        status: PlaybackStatus.error,
        error: 'decode_failed',
      );
    final container = ProviderContainer(
      overrides: [playbackEngineProvider.overrideWith((ref) async => engine)],
    );
    addTearDown(container.dispose);
    await launchPlaybackFromTracks(container, tracks: [track('b')], trackId: 'b');
    expect(container.read(undoControllerProvider)?.message, '音频暂时无法播放');
  });
  test('launch reason maps to playback origin for the player top bar', () async {
    final engine = _Engine();
    final container = ProviderContainer(
      overrides: [playbackEngineProvider.overrideWith((ref) async => engine)],
    );
    addTearDown(container.dispose);
    const cases = {
      'favorites': PlaybackOrigin.favorites,
      'recent': PlaybackOrigin.recent,
      'playlist': PlaybackOrigin.playlist,
      'search': PlaybackOrigin.search,
      'album-detail': PlaybackOrigin.album,
      'album-search': PlaybackOrigin.album,
      'artist': PlaybackOrigin.artist,
      'artist-detail': PlaybackOrigin.artist,
      'list': PlaybackOrigin.library,
      'tracks': PlaybackOrigin.library,
    };
    for (final entry in cases.entries) {
      await launchPlaybackFromTracks(
        container,
        tracks: [track('b')],
        trackId: 'b',
        reason: entry.key,
      );
      expect(container.read(playbackOriginProvider), entry.value, reason: entry.key);
    }
  });
}
