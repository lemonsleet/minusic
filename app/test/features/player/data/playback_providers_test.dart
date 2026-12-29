import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/collections/data/history_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_audio_gateway.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';

const _track = Track(
  id: 'a',
  title: 'A',
  artistName: 'Artist',
  uri: 'content://audio/a',
  availability: 'available',
  durationMs: 10000,
);

class _Gateway implements PlaybackAudioGateway {
  var playCalls = 0;
  @override
  Stream<PlaybackAudioEvent> get events => const Stream.empty();
  @override
  Future<int> load({
    required Track track,
    required String requestId,
    required int queueVersion,
    int initialPositionMs = 0,
    bool playAfterLoad = false,
  }) async => 10000;
  @override
  Future<void> play(String requestId, int queueVersion) async => playCalls++;
  @override
  Future<void> pause(String requestId, int queueVersion, {bool immediate = false}) async {}
  @override
  Future<void> seek(String requestId, int queueVersion, int positionMs) async {}
  @override
  Future<void> retag(String requestId, int queueVersion) async {}
  @override
  Future<PlaybackDiscardResult> discard(String requestId) async => PlaybackDiscardResult.restored;
  @override
  Future<void> dispose() async {}
}

class _Resolver implements PlaybackTrackResolver {
  @override
  Future<Track?> findById(String trackId) async => _track;
  @override
  Future<List<Track>> loadQueue(TrackQuery query) async => [_track];
}

class _Permission implements PlaybackNotificationPermission {
  @override
  Future<bool> ensureForPlayback() async => true;
}

class _Snapshots implements PlaybackSnapshotRepository {
  @override
  Future<PersistedPlayback?> read() async {
    const entry = QueueEntry(entryId: 'e1', track: _track);
    return PersistedPlayback(
      snapshot: const PlaybackSnapshot(currentTrackId: 'a', durationMs: 10000),
      queue: QueueSnapshot(
        source: [entry],
        originalSource: [entry],
        manual: const [],
        current: entry,
        sourceCursor: 0,
        manualSerial: 0,
        mode: PlaybackMode.sequence,
        version: 1,
      ),
      updatedAt: 1,
    );
  }

  @override
  Future<void> save(PlaybackSnapshot snapshot, QueueSnapshot queue) async {}
}

class _History implements HistoryRepository {
  @override
  Stream<List<HistoryEntry>> watchRecent({int limit = 500}) => const Stream.empty();
  @override
  Future<void> recordPlay(String trackId, int listenedMs) async {}
  @override
  Future<int> clearAll() async => 0;
  @override
  Future<int> countTracks() async => 0;
}

void main() {
  test('autoplay waits for first settings emission after restore', () async {
    final gateway = _Gateway();
    final settings = StreamController<AppSettings>();
    addTearDown(settings.close);
    final container = ProviderContainer(
      overrides: [
        playbackAudioGatewayProvider.overrideWith((ref) async => gateway),
        playbackTrackResolverProvider.overrideWithValue(_Resolver()),
        notificationPermissionRepositoryProvider.overrideWith((ref) async => _Permission()),
        playbackSnapshotRepositoryProvider.overrideWithValue(_Snapshots()),
        historyRepositoryProvider.overrideWithValue(_History()),
        appSettingsProvider.overrideWith((ref) => settings.stream),
      ],
    );
    addTearDown(container.dispose);

    final engineFuture = container.read(playbackEngineProvider.future);
    // Restore completes while settings value is still null; the old code
    // read .value here and silently skipped autoplay.
    await pumpEventQueue();
    expect(gateway.playCalls, 0);
    settings.add(const AppSettings(autoPlayOnLaunch: true));
    final engine = await engineFuture;
    expect(engine.currentTrack?.id, 'a');
    expect(gateway.playCalls, 1);
    expect(engine.snapshot.status, PlaybackStatus.playing);
    // One-shot: later settings emissions must not re-trigger autoplay.
    settings.add(const AppSettings(autoPlayOnLaunch: true));
    await pumpEventQueue();
    expect(gateway.playCalls, 1);
  });

  test('autoplay off in first emission does not play', () async {
    final gateway = _Gateway();
    final container = ProviderContainer(
      overrides: [
        playbackAudioGatewayProvider.overrideWith((ref) async => gateway),
        playbackTrackResolverProvider.overrideWithValue(_Resolver()),
        notificationPermissionRepositoryProvider.overrideWith((ref) async => _Permission()),
        playbackSnapshotRepositoryProvider.overrideWithValue(_Snapshots()),
        historyRepositoryProvider.overrideWithValue(_History()),
        appSettingsProvider.overrideWith(
          (ref) => Stream.value(const AppSettings(autoPlayOnLaunch: false)),
        ),
      ],
    );
    addTearDown(container.dispose);
    final engine = await container.read(playbackEngineProvider.future);
    expect(engine.snapshot.status, PlaybackStatus.paused);
    expect(gateway.playCalls, 0);
  });
}
