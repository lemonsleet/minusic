import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/domain/playback_models.dart';

abstract interface class PlaybackEngine {
  /// Starts playback of [trackId] with the given list as the queue source.
  Future<PlaybackSnapshot> play(String requestId, String trackId, TrackQuery sourceQuery);

  /// Starts [trackId] from an explicit ordered list (a playlist, a search
  /// result). The list becomes the queue source in the given order.
  Future<PlaybackSnapshot> playTracks(
    String requestId,
    List<Track> tracks,
    String trackId, {
    List<String>? entryIds,
    String? selectedEntryId,
  });

  PlaybackSnapshot get snapshot;
  Track? get currentTrack;
  Stream<PlaybackSnapshot> watchSnapshot();
  Future<PlaybackSnapshot> togglePlayPause(String requestId);
  Future<PlaybackSnapshot> next(String requestId);
  Future<PlaybackSnapshot> previous(String requestId);
  Future<PlaybackSnapshot> seek(String requestId, int positionMs);
  Future<PlaybackSnapshot> setMode(String requestId, PlaybackMode mode);
  Future<PlaybackSnapshot> retryCurrent(String requestId);

  /// Basic queue actions (REQ-011): play next and append. Each returns the
  /// manual entry id so the surface can undo exactly that last edit.
  Future<QueueEditResult> queueNext(String trackId);
  Future<QueueEditResult> appendQueue(String trackId);

  /// Undo of the most recent queue edit only.
  Future<QueueEditResult?> undoQueueEdit(String entryId);
}
