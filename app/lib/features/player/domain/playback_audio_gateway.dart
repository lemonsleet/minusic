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

/// The player may still hold a wrong source, so the gateway forgot the
/// expected track: a later play must fail/reload instead of playing it.
/// Emitted as a failure event and thrown (via the subclass below) from
/// load/discard when putting the previous source back also failed.
class PlaybackSourceInvalidatedException implements Exception {
  const PlaybackSourceInvalidatedException([this.cause]);

  final Object? cause;

  @override
  String toString() => 'PlaybackSourceInvalidatedException: $cause';
}

/// Double failure: the requested load/start failed AND restoring the
/// previous source failed, so nothing was restored paused. Callers must
/// report a plain decode failure (and reload on retry), never the
/// restored-paused toast.
class PlaybackRestoreFailedException extends PlaybackSourceInvalidatedException {
  const PlaybackRestoreFailedException({required this.originalError, required Object restoreError})
    : super(restoreError);

  final Object originalError;

  @override
  String toString() => 'PlaybackRestoreFailedException: original=$originalError restore=$cause';
}

/// Outcome of discarding a superseded load: [restored] put the previous
/// source back, [cleared] had no previous source and stopped/cleared,
/// [superseded] was a no-op because a newer load owns the player. A
/// restore that itself fails throws [PlaybackRestoreFailedException]
/// instead of returning, so it cannot be mistaken for [superseded].
enum PlaybackDiscardResult { restored, cleared, superseded }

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
  Future<PlaybackDiscardResult> discard(String requestId);
  Future<void> dispose();
}

/// Optional capability. Previewing the queue must never advance its cursor.
abstract interface class SongTransitionGateway {
  void previewNext(Track? next);
  bool get handoffPending;
}
