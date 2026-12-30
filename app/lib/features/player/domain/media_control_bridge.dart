import 'package:minusic/features/player/domain/playback_engine.dart';
import 'package:minusic/features/player/domain/playback_models.dart';

/// One-way sink for system media controls (notification, lock screen, headset).
///
/// Button events flow `bridge -> controller -> [publish] -> bridge`. A bridge
/// implementation must never call back into the engine from [publish], so a
/// button action cannot re-trigger itself via the resulting snapshot update.
abstract interface class MediaControlBridge {
  /// Binds the engine whose transport methods handle incoming button events.
  void attach(PlaybackEngine engine);

  /// Unbinds the engine (called on controller dispose).
  void detach();

  /// Publishes the authoritative playback and queue state to the media session.
  void publish(PlaybackSnapshot snapshot, QueueSnapshot queue);
}
