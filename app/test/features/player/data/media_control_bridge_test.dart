import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/data/media_control_bridge.dart';
import 'package:minusic/features/player/domain/playback_controller.dart';
import 'package:minusic/features/player/domain/playback_models.dart';

import '../domain/playback_controller_test.dart'
    show FakeAudioGateway, FakeNotificationPermission, FakeSnapshotRepository, FakeTrackResolver;

void main() {
  late FakeAudioGateway audio;
  late PlaybackController controller;
  late AudioServiceMediaControlBridge bridge;

  setUp(() {
    audio = FakeAudioGateway();
    bridge = AudioServiceMediaControlBridge();
    controller = PlaybackController(
      trackResolver: FakeTrackResolver(),
      audioGateway: audio,
      snapshotRepository: FakeSnapshotRepository(),
      notificationPermission: FakeNotificationPermission(true),
      mediaControlBridge: bridge,
    );
  });

  tearDown(() async {
    await controller.dispose();
  });

  test('publishes previous, play/pause and next with the live queue', () async {
    expect(bridge.playbackState.value.controls, isEmpty);

    await controller.play('r1', 'a', const TrackQuery());

    final state = bridge.playbackState.value;
    expect(state.controls, [
      MediaControl.skipToPrevious,
      MediaControl.pause,
      MediaControl.skipToNext,
    ]);
    expect(state.androidCompactActionIndices, [0, 1, 2]);
    expect(
      state.systemActions,
      containsAll([
        MediaAction.play,
        MediaAction.pause,
        MediaAction.playPause,
        MediaAction.skipToPrevious,
        MediaAction.skipToNext,
        MediaAction.seek,
      ]),
    );
    expect(state.processingState, AudioProcessingState.ready);
    expect(state.playing, isTrue);
    expect(bridge.queue.value.map((item) => item.id), ['a', 'b']);
    expect(state.queueIndex, 0);
    expect(bridge.mediaItem.value?.id, 'a');
    expect(bridge.mediaItem.value?.title, 'Track a');

    await controller.pauseExplicit('r2');
    expect(bridge.playbackState.value.controls, [
      MediaControl.skipToPrevious,
      MediaControl.play,
      MediaControl.skipToNext,
    ]);

    await controller.setMode('r3', PlaybackMode.list);
    expect(bridge.playbackState.value.repeatMode, AudioServiceRepeatMode.all);
  });

  test('notification next and previous change the real controller queue', () async {
    await controller.play('r1', 'a', const TrackQuery());

    await bridge.skipToNext();
    expect(controller.snapshot.currentTrackId, 'b');
    expect(controller.snapshot.status, PlaybackStatus.playing);
    expect(bridge.mediaItem.value?.id, 'b');
    expect(bridge.playbackState.value.queueIndex, 1);

    await bridge.skipToPrevious();
    expect(controller.snapshot.currentTrackId, 'a');
    expect(controller.snapshot.status, PlaybackStatus.playing);
    expect(bridge.mediaItem.value?.id, 'a');
  });

  test('headset buttons and notification play/pause reach transport and seek', () async {
    await controller.play('r1', 'a', const TrackQuery());

    await bridge.pause();
    expect(controller.snapshot.status, PlaybackStatus.paused);
    await bridge.play();
    expect(controller.snapshot.status, PlaybackStatus.playing);
    await bridge.click(MediaButton.media);
    expect(controller.snapshot.status, PlaybackStatus.paused);

    await bridge.seek(const Duration(milliseconds: 1234));
    expect(controller.snapshot.positionMs, 1234);
    expect(bridge.playbackState.value.updatePosition, const Duration(milliseconds: 1234));

    await bridge.click(MediaButton.next);
    expect(controller.snapshot.currentTrackId, 'b');
    await bridge.click(MediaButton.previous);
    expect(controller.snapshot.currentTrackId, 'a');
  });

  test('controller dispose detaches system media controls', () async {
    await controller.play('r1', 'a', const TrackQuery());
    final loadCount = audio.loadCalls.length;
    final playCount = audio.playCalls;

    await controller.dispose();
    await bridge.skipToNext();
    await bridge.play();
    await bridge.click(MediaButton.media);

    expect(audio.loadCalls, hasLength(loadCount));
    expect(audio.playCalls, playCount);
    expect(controller.snapshot.currentTrackId, 'a');
  });

  test('errorMessageFormatter formats media session errors cleanly', () async {
    bridge.errorMessageFormatter = (error) => error == 'unsupported_format' ? '格式暂不支持' : '音频暂时无法播放';
    bridge.publish(
      const PlaybackSnapshot(
        currentTrackId: 'a',
        status: PlaybackStatus.error,
        error: 'unsupported_format',
      ),
      controller.queueSnapshot,
    );
    expect(bridge.playbackState.value.processingState, AudioProcessingState.error);
    expect(bridge.playbackState.value.errorMessage, '格式暂不支持');
  });
}
