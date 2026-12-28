import 'package:minusic/features/library/data/library_models.dart';

enum PlaybackAudioEventType {
  playing,
  paused,
  position,
  duration,
  completed,
  deviceLost,
  focusLost,
  focusRegained,
  duckStart,
  duckEnd,
  failure,
}

class PlaybackAudioEvent {
  const PlaybackAudioEvent({
    required this.type,
    required this.requestId,
    required this.queueVersion,
    required this.trackId,
    this.positionMs = 0,
    this.durationMs = 0,
    this.error,
  });

  final PlaybackAudioEventType type;
  final String requestId;
  final int queueVersion;
  final String trackId;
  final int positionMs;
  final int durationMs;
  final Object? error;
}

abstract interface class PlaybackAudioGateway {
  Stream<PlaybackAudioEvent> get events;

  Future<int> load({
    required Track track,
    required String requestId,
    required int queueVersion,
    int initialPositionMs = 0,
    bool playAfterLoad = false,
  });

  Future<void> play(String requestId, int queueVersion);
  Future<void> pause(String requestId, int queueVersion, {bool immediate = false});
  Future<void> seek(String requestId, int queueVersion, int positionMs);
  Future<void> retag(String requestId, int queueVersion);
  Future<void> discard(String requestId);
  Future<void> dispose();
}
