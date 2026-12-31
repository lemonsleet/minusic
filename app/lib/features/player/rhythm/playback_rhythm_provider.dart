import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:holographic_ring/holographic_ring.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/ui/player_providers.dart';

/// App-level singleton [RhythmController] driving the player glass ring.
///
/// All platform/IO/decode errors are swallowed inside [RhythmController], so
/// widget tests and unsupported platforms silently fall back to the plain ring.
final rhythmControllerProvider = Provider<RhythmController>((ref) {
  final controller = RhythmController();
  String? lastTrackId;
  String? lastTrackUri;

  void sync(PlayerUiState next) {
    final t = next.track;
    final playing = next.snapshot.status == PlaybackStatus.playing;
    if (t != null && (t.id != lastTrackId || t.uri != lastTrackUri)) {
      lastTrackId = t.id;
      lastTrackUri = t.uri;
      unawaited(
        controller.loadOfflineTrack(
          trackKey: t.id,
          uri: t.uri,
          durationMs: t.durationMs ?? next.snapshot.durationMs,
        ),
      );
    }
    controller.updatePosition(Duration(milliseconds: next.snapshot.positionMs), isPlaying: playing);
  }

  sync(ref.read(playerUiControllerProvider));
  ref.listen(playerUiControllerProvider, (previous, next) => sync(next));
  ref.onDispose(controller.dispose);
  return controller;
});
