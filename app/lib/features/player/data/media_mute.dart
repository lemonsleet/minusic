import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';

const mediaMuteChannel = MethodChannel('minusic/media_mute');

Future<void> _observe(bool enabled) async {
  try {
    await mediaMuteChannel.invokeMethod<void>('observe', enabled);
  } on MissingPluginException {
    // No Android activity attached.
  } on PlatformException {
    // Observation is optional on vendor ROMs.
  }
}

final mediaMuteProvider = Provider<void>((ref) {
  final enabled = ref.watch(appSettingsProvider.select((s) => s.value?.pauseWhenMuted == true));
  final active =
      enabled &&
      ref.watch(playbackSnapshotProvider.select((s) => s.value?.status == PlaybackStatus.playing));
  mediaMuteChannel.setMethodCallHandler((call) async {
    if (call.method == 'attached') return _observe(active);
    if (call.method == 'muted' && active && ref.mounted) {
      final engine = ref.read(playbackEngineProvider).value;
      if (engine?.snapshot.status == PlaybackStatus.playing) {
        await engine!.pauseExplicit('media-muted');
      }
    }
  });
  unawaited(_observe(active));
  ref.onDispose(() {
    mediaMuteChannel.setMethodCallHandler(null);
    if (active) unawaited(_observe(false));
  });
});
