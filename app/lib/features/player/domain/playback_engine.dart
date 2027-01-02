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

  /// Live in-memory queue snapshot (never the persisted copy).
  QueueSnapshot get queueSnapshot;

  /// Live current queue entry id, distinct for duplicate tracks.
  String? get currentEntryId;
  Stream<PlaybackSnapshot> watchSnapshot();
  Future<PlaybackSnapshot> togglePlayPause(String requestId);

  /// Idempotent explicit play: already playing/loading is a no-op and
  /// never pauses. Paused/error resumes or reloads the current entry.
  Future<PlaybackSnapshot> playExplicit(String requestId);

  /// Idempotent explicit pause: already paused is a no-op and never
  /// starts playback. During loading it commits the incoming track
  /// paused instead of cancelling the track change.
  Future<PlaybackSnapshot> pauseExplicit(String requestId);

  /// Jump in place to a queue entry by id, preserving manual/source
  /// distinction and shuffle order of the remaining queue.
  Future<PlaybackSnapshot> jumpToEntry(String requestId, String entryId);

  /// Remove a queue entry in place by id. Removing a non-current entry
  /// never reloads the current track; removing the current entry moves
  /// to the next display entry (or the new last) preserving play state.
  Future<QueueRemoveResult> removeQueueEntry(String requestId, String entryId);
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

/// A deliberate swipe bypasses the previous button's restart threshold.
abstract interface class SwipeNavigation {
  Future<PlaybackSnapshot> skipBack(String requestId);
}

/// External/blind media controls (headset, lock screen, notification).
/// When `skipErrors` is enabled these keep music flowing past unplayable tracks.
abstract interface class SystemMediaNavigation {
  Future<PlaybackSnapshot> nextFromSystem(String requestId);
  Future<PlaybackSnapshot> previousFromSystem(String requestId);
}
