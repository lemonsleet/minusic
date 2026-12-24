import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/domain/playback_models.dart';

abstract interface class PlaybackEngine {
  PlaybackSnapshot get snapshot;
  Track? get currentTrack;
  Stream<PlaybackSnapshot> watchSnapshot();
  Future<PlaybackSnapshot> togglePlayPause(String requestId);
  Future<PlaybackSnapshot> next(String requestId);
  Future<PlaybackSnapshot> previous(String requestId);
  Future<PlaybackSnapshot> seek(String requestId, int positionMs);
  Future<PlaybackSnapshot> setMode(String requestId, PlaybackMode mode);
  Future<PlaybackSnapshot> retryCurrent(String requestId);
}
