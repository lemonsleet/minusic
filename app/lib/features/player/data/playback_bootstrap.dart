import 'package:audio_service/audio_service.dart';
import 'package:flutter/widgets.dart';
import 'package:minusic/features/player/data/media_control_bridge.dart';

AudioServiceMediaControlBridge? _mediaControlBridge;

/// The system media handler registered by [initializePlaybackBackground].
/// `playbackEngineProvider` injects it into `PlaybackController` so
/// notification / headset buttons drive the real transport.
AudioServiceMediaControlBridge? get playbackMediaControlBridge => _mediaControlBridge;

/// The only background-audio bootstrap. The app and the device integration
/// test must both call this so a device run exercises the same media session
/// the shipped app uses. One `AudioService.init` only: `just_audio_background`
/// is intentionally not initialised here (its init would register a second
/// handler and intercept just_audio's platform channel).
Future<void> initializePlaybackBackground() async {
  final bridge = AudioServiceMediaControlBridge();
  _mediaControlBridge = await AudioService.init<AudioServiceMediaControlBridge>(
    builder: () => bridge,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.lemonsleet.minusic.audio',
      androidNotificationChannelName: '音乐播放',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      androidNotificationIcon: 'mipmap/ic_launcher',
    ),
  );
}

Future<void> runWithPlaybackBackground({
  required Widget app,
  Future<void> Function()? initializeBackground,
  void Function(Widget app)? runApplication,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  await (initializeBackground ?? initializePlaybackBackground)();
  (runApplication ?? runApp)(app);
}
