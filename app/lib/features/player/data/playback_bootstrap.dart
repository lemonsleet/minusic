import 'package:flutter/widgets.dart';
import 'package:just_audio_background/just_audio_background.dart';

/// The only background-audio bootstrap. The app and the device integration
/// test must both call this so a device run exercises the same media session
/// the shipped app uses.
Future<void> initializePlaybackBackground() => JustAudioBackground.init(
  androidNotificationChannelId: 'com.lemonsleet.minusic.audio',
  androidNotificationChannelName: '音乐播放',
  androidNotificationOngoing: true,
  androidStopForegroundOnPause: true,
  androidNotificationIcon: 'mipmap/ic_launcher',
);

Future<void> runWithPlaybackBackground({
  required Widget app,
  Future<void> Function()? initializeBackground,
  void Function(Widget app)? runApplication,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  await (initializeBackground ?? initializePlaybackBackground)();
  (runApplication ?? runApp)(app);
}
