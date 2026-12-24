import 'package:flutter/widgets.dart';
import 'package:just_audio_background/just_audio_background.dart';

Future<void> runWithPlaybackBackground({
  required Widget app,
  Future<void> Function()? initializeBackground,
  void Function(Widget app)? runApplication,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  await (initializeBackground ??
      () => JustAudioBackground.init(
        androidNotificationChannelId: 'com.lemonsleet.minusic.audio',
        androidNotificationChannelName: '音乐播放',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: true,
        androidNotificationIcon: 'mipmap/ic_launcher',
      ))();
  (runApplication ?? runApp)(app);
}
