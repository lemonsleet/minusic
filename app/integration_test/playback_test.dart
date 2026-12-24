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
import 'package:minusic/features/player/data/playback_snapshot_repository.dart';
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

  testWidgets(
    'real audio plays, seeks, pauses and restores paused',
    (tester) async {
      final fixture = await createFixture();
      addTearDown(fixture.database.close);
      final tracks = await fixture.library.loadTracks(const TrackQuery(limit: 100000));
      expect(tracks, isNotEmpty);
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

      await controller.seek('device-seek-1', 1000);
      expect(controller.snapshot.positionMs, 1000);
      await controller.togglePlayPause('device-pause-1');
      expect(controller.snapshot.status, PlaybackStatus.paused);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await controller.dispose();

    final restored = await fixture.controller();
    addTearDown(restored.dispose);
    debugPrint('TASK3_RESTORED');
      expect(restored.snapshot.currentTrackId, tracks.first.id);
      expect(restored.snapshot.status, PlaybackStatus.paused);
      expect(restored.snapshot.positionMs, greaterThanOrEqualTo(1000));
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );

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

      debugPrint('TASK3_BACKGROUND_READY');
      await Future<void>.delayed(const Duration(seconds: 12));
      expect(controller.snapshot.status, PlaybackStatus.playing);
      debugPrint('TASK3_WAIT_MEDIA_PAUSE');
      await Future<void>.delayed(const Duration(seconds: 8));
      expect(controller.snapshot.status, PlaybackStatus.paused);
      debugPrint('TASK3_WAIT_MEDIA_PLAY');
      await Future<void>.delayed(const Duration(seconds: 8));
      expect(controller.snapshot.status, PlaybackStatus.playing);
    },
    timeout: const Timeout(Duration(minutes: 10)),
    skip: !const bool.fromEnvironment('DEVICE_MEDIA_STEPS'),
  );
}
