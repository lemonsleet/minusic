import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/library/data/library_channel_gateway.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/library_repository.dart';
import 'package:minusic/features/player/data/just_audio_playback_gateway.dart';
import 'package:minusic/features/player/data/library_playback_track_resolver.dart';
import 'package:minusic/features/player/data/notification_permission_repository.dart';
import 'package:minusic/features/player/data/playback_bootstrap.dart';
import 'package:minusic/features/player/data/playback_snapshot_repository.dart';
import 'package:minusic/features/player/domain/playback_audio_gateway.dart';
import 'package:minusic/features/player/domain/playback_controller.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:permission_handler/permission_handler.dart';

class PlaybackFixture {
  PlaybackFixture(this.database, this.library, this.snapshots);

  final AppDatabase database;
  final DriftLibraryRepository library;
  final DriftPlaybackSnapshotRepository snapshots;

  Future<PlaybackController> controller() async {
    final controller = PlaybackController(
      trackResolver: LibraryPlaybackTrackResolver(library),
      audioGateway: await JustAudioPlaybackGateway.create(),
      snapshotRepository: snapshots,
      notificationPermission: NotificationPermissionRepository(
        gateway: await PermissionHandlerNotificationGateway.create(),
        store: DriftNotificationRequestStore(database),
      ),
    );
    await controller.restore();
    return controller;
  }
}

Future<PlaybackFixture> createFixture() async {
  var permission = await Permission.audio.status;
  if (!permission.isGranted && !permission.isLimited) {
    permission = await Permission.audio.request();
  }
  expect(permission.isGranted || permission.isLimited, isTrue, reason: '请先授予音频权限');
  final database = AppDatabase();
  final library = DriftLibraryRepository(
    database: database,
    gateway: MethodChannelLibraryGateway(),
  );
  if (!await library.hasTracks()) {
    final scan = await library
        .scanAll('playback-scan-${DateTime.now().microsecondsSinceEpoch}')
        .last;
    expect(scan.isComplete, isTrue);
  }
  return PlaybackFixture(database, library, DriftPlaybackSnapshotRepository(database));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // Same bootstrap as lib/main.dart: background plugin active, one player only.
  setUpAll(initializePlaybackBackground);

  testWidgets(
    'real audio plays, seeks, pauses and restores paused',
    (tester) async {
      final fixture = await createFixture();
      addTearDown(fixture.database.close);
      final tracks = await fixture.library.loadTracks(const TrackQuery(limit: 100000));
      expect(tracks, isNotEmpty);
      expect(tracks.length, greaterThanOrEqualTo(2), reason: '切歌验收至少需要两首曲目');
      final controller = await fixture.controller();
      addTearDown(controller.dispose);
      debugPrint('TASK3_FIXTURE_READY');

      debugPrint('TASK3_PLAY_START');
      final started = await controller.play(
        'device-play-1',
        tracks.first.id,
        const TrackQuery(limit: 100000),
      );
      expect(started.status, PlaybackStatus.playing);
      expect(started.notificationDenied, isFalse, reason: '请先授予通知权限以验收媒体控制');
      debugPrint('TASK3_PLAYED');
      await Future<void>.delayed(const Duration(seconds: 2));
      expect(controller.snapshot.positionMs, greaterThan(0));

      // The background plugin allows one player per engine: this second load
      // is the path the shipped app takes on every track change.
      debugPrint('TASK3_SWITCH_START');
      final switched = await controller.play(
        'device-play-2',
        tracks[1].id,
        const TrackQuery(limit: 100000),
      );
      expect(switched.currentTrackId, tracks[1].id);
      expect(switched.status, PlaybackStatus.playing);
      await Future<void>.delayed(const Duration(seconds: 2));
      expect(controller.snapshot.positionMs, greaterThan(0));
      debugPrint('TASK3_SWITCHED');

      await controller.seek('device-seek-1', 1000);
      expect(controller.snapshot.positionMs, 1000);
      await controller.togglePlayPause('device-pause-1');
      expect(controller.snapshot.status, PlaybackStatus.paused);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await controller.dispose();

      final restored = await fixture.controller();
      addTearDown(restored.dispose);
      debugPrint('TASK3_RESTORED');
      expect(restored.snapshot.currentTrackId, tracks[1].id);
      expect(restored.snapshot.status, PlaybackStatus.paused);
      expect(restored.snapshot.positionMs, greaterThanOrEqualTo(1000));
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );

  testWidgets('a bad source restores the previous audio', (tester) async {
    final fixture = await createFixture();
    addTearDown(fixture.database.close);
    final tracks = await fixture.library.loadTracks(const TrackQuery(limit: 100000));
    final good = tracks.first;
    final gateway = await JustAudioPlaybackGateway.create();
    addTearDown(gateway.dispose);
    await gateway.load(track: good, requestId: 'g1', queueVersion: 1);
    await gateway.play('g1', 1);
    await Future<void>.delayed(const Duration(seconds: 2));

    const bad = Track(
      id: 'task3-bad-source',
      title: 'bad source',
      artistName: 'unknown',
      uri: 'content://audio/task3-missing-file',
      availability: 'available',
    );
    debugPrint('TASK3_BAD_SOURCE_START');
    await expectLater(
      gateway.load(track: bad, requestId: 'g2', queueVersion: 2),
      throwsA(anything),
    );

    final positions = <int>[];
    final subscription = gateway.events.listen((event) {
      if (event.type == PlaybackAudioEventType.position && event.trackId == good.id) {
        positions.add(event.positionMs);
      }
    });
    await Future<void>.delayed(const Duration(seconds: 3));
    await subscription.cancel();
    debugPrint(
      'TASK3_BAD_SOURCE_POSITIONS=${positions.length}:${positions.isEmpty ? -1 : positions.last}',
    );
    expect(positions.length, greaterThan(3), reason: '恢复后应持续产生进度事件');
    expect(positions.last, greaterThan(0));
  }, timeout: const Timeout(Duration(minutes: 10)));

  testWidgets(
    'Home background and system media controls preserve playback state',
    (tester) async {
      final fixture = await createFixture();
      addTearDown(fixture.database.close);
      final tracks = await fixture.library.loadTracks(const TrackQuery(limit: 100000));
      final controller = await fixture.controller();
      addTearDown(controller.dispose);
      await controller.play(
        'device-background-1',
        tracks.first.id,
        const TrackQuery(limit: 100000),
      );
      expect(controller.snapshot.notificationDenied, isFalse);

      // Host steps (adb): press HOME after TASK3_BACKGROUND_READY, send media PAUSE
      // after TASK3_WAIT_MEDIA_PAUSE, then media PLAY after TASK3_WAIT_MEDIA_PLAY.
      // Each step is awaited by state rather than by a fixed delay, so slow hosts do
      // not turn a missed key press into a false failure.
      debugPrint('TASK3_BACKGROUND_READY');
      await expectRemainsPlaying(controller, const Duration(seconds: 30));
      debugPrint('TASK3_WAIT_MEDIA_PAUSE');
      await waitForStatus(controller, PlaybackStatus.paused);
      debugPrint('TASK3_WAIT_MEDIA_PLAY');
      await waitForStatus(controller, PlaybackStatus.playing);
    },
    timeout: const Timeout(Duration(minutes: 10)),
    skip: !const bool.fromEnvironment('DEVICE_MEDIA_STEPS'),
  );

  testWidgets('formats in the device library decode and advance', (tester) async {
    final fixture = await createFixture();
    addTearDown(fixture.database.close);
    final all = await fixture.library.loadTracks(const TrackQuery(limit: 100000));
    final controller = await fixture.controller();
    addTearDown(controller.dispose);
    const samples = [
      'S-FMT-AAC',
      'S-FMT-ALAC',
      'S-FMT-M4A',
      'S-FMT-OGG',
      'S-FMT-OPUS',
      'S-FMT-WAV',
      'S-U59',
      'S-TAG-MULTI',
    ];
    final results = <String>[];
    for (final name in samples) {
      final match = all.where((track) => track.title == name).toList();
      expect(match, isNotEmpty, reason: '曲库缺少格式样本 $name');
      final track = match.first;
      final started = await controller.play('fmt-$name', track.id, const TrackQuery(limit: 100000));
      expect(started.currentTrackId, track.id, reason: '$name 未成为当前曲');
      expect(started.status, PlaybackStatus.playing, reason: '$name 加载失败: ${started.error}');
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      final now = controller.snapshot;
      results.add('$name=${now.status.name}:${now.positionMs}');
      expect(now.status, PlaybackStatus.playing, reason: '$name 播放中断: ${now.error}');
      expect(now.positionMs, greaterThan(0), reason: '$name 进度未前进');
    }
    debugPrint('TASK3_FORMATS ${results.join(' ')}');
  }, timeout: const Timeout(Duration(minutes: 10)));

  testWidgets('output disconnect pauses and explicit resume works', (tester) async {
    final fixture = await createFixture();
    addTearDown(fixture.database.close);
    final tracks = await fixture.library.loadTracks(const TrackQuery(limit: 100000));
    final controller = await fixture.controller();
    addTearDown(controller.dispose);
    await controller.play('disconnect-1', tracks.first.id, const TrackQuery(limit: 100000));
    expect(controller.snapshot.status, PlaybackStatus.playing);
    // Host step (adb): broadcast android.media.AUDIO_BECOMING_NOISY, the
    // same intent Android sends when the output device is disconnected.
    debugPrint('TASK3_DISCONNECT_READY');
    await waitForStatus(
      controller,
      PlaybackStatus.deviceLost,
      timeout: const Duration(seconds: 60),
    );
    debugPrint('TASK3_DISCONNECT_PAUSED');
    await controller.togglePlayPause('disconnect-2');
    expect(controller.snapshot.status, PlaybackStatus.playing);
    debugPrint('TASK3_DISCONNECT_RESUMED');
  }, timeout: const Timeout(Duration(minutes: 10)));
}

Future<void> waitForStatus(
  PlaybackController controller,
  PlaybackStatus status, {
  Duration timeout = const Duration(seconds: 90),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (controller.snapshot.status != status) {
    if (DateTime.now().isAfter(deadline)) {
      fail('Timed out waiting for $status; status=${controller.snapshot.status}');
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
}

Future<void> expectRemainsPlaying(PlaybackController controller, Duration window) async {
  final end = DateTime.now().add(window);
  while (DateTime.now().isBefore(end)) {
    expect(
      controller.snapshot.status,
      PlaybackStatus.playing,
      reason: 'playback stopped while the app was being sent to the background',
    );
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
}
