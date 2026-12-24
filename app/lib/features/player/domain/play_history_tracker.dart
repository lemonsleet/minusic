import 'dart:async';

/// Listening threshold from docs/arch/DATA.md: 30 seconds or half the
/// duration, whichever comes first. Unknown durations use the 30 second gate.
class ListenThreshold {
  const ListenThreshold({this.fullListenMs = 30000});

  final int fullListenMs;

  int? forDuration(int? durationMs) {
    if (durationMs == null || durationMs <= 0) return fullListenMs;
    final half = durationMs ~/ 2;
    return half < fullListenMs ? half : fullListenMs;
  }
}

/// Decides when a track counts as played (docs/arch/DATA.md play_history rule):
/// 30 seconds of actual listening or half the duration, whichever comes first.
/// Seeking is excluded because only deltas that advance while playing are
/// accumulated, so jumping forward never inflates the count.
class PlayHistoryTracker {
  PlayHistoryTracker({
    required Future<void> Function(String trackId, int listenedMs) record,
    this.threshold = const ListenThreshold(),
    this.maxCountedDeltaMs = 2000,
  }) : _record = record;

  final Future<void> Function(String trackId, int listenedMs) _record;
  final ListenThreshold threshold;
  final int maxCountedDeltaMs;

  String? _trackId;
  int? _positionMs;
  int _accumulatedMs = 0;
  var _recorded = false;
  DateTime? _lastAt;
  var _lastPlaying = false;
  var _seekDiscontinuity = false;

  /// Starts tracking a new playback entry. The same track played again is a new
  /// entry and can therefore enter the history again.
  void beginTrack({required String? entryId, required String? trackId}) {
    _trackId = trackId;
    _positionMs = null;
    _accumulatedMs = 0;
    _recorded = false;
    _lastAt = null;
    _lastPlaying = false;
    _seekDiscontinuity = false;
  }

  int get accumulatedMs => _accumulatedMs;

  bool onPosition({
    required int positionMs,
    required bool playing,
    required int? durationMs,
    DateTime? at,
  }) {
    final trackId = _trackId;
    final previous = _positionMs;
    final previousAt = _lastAt;
    final wasPlaying = _lastPlaying;
    final now = at ?? DateTime.now();
    _positionMs = positionMs;
    _lastAt = now;
    _lastPlaying = playing;
    if (previous != null && positionMs < previous) _seekDiscontinuity = true;
    if (trackId == null || _recorded || !playing) return false;
    if (previous == null) {
      // A fresh playback starts near zero; count that first small step so the
      // 30 second gate is about listening time, not event timing. A resumed
      // session starts far into the track and only sets the baseline.
      if (positionMs > 0 && positionMs <= maxCountedDeltaMs) _accumulatedMs += positionMs;
    } else if (wasPlaying && positionMs >= previous) {
      final delta = positionMs - previous;
      if (delta > 0 && delta <= maxCountedDeltaMs) {
        _accumulatedMs += delta;
        _seekDiscontinuity = false;
      }
      if (delta > maxCountedDeltaMs && previousAt != null) {
        final wallMs = now.difference(previousAt).inMilliseconds;
        // A large media-position jump is a seek unless it agrees with the
        // monotonic time that actually elapsed. This also admits legitimately
        // sparse position events without counting a seek as listening.
        if (wallMs > 0 && (delta - wallMs).abs() <= maxCountedDeltaMs) {
          _accumulatedMs += wallMs;
          _seekDiscontinuity = false;
        } else {
          _seekDiscontinuity = true;
        }
      }
    }
    final needed = threshold.forDuration(durationMs);
    if (needed == null || _accumulatedMs < needed) return false;
    _recorded = true;
    unawaited(_record(trackId, _accumulatedMs));
    return true;
  }

  /// A track that reached its natural end counts even when position events were
  /// too sparse to cross the threshold.
  bool onCompleted({int? durationMs, DateTime? at}) {
    final trackId = _trackId;
    if (trackId == null || _recorded) return false;
    final previousAt = _lastAt;
    if (_lastPlaying && !_seekDiscontinuity && previousAt != null) {
      final wallMs = (at ?? DateTime.now()).difference(previousAt).inMilliseconds;
      if (wallMs > 0) _accumulatedMs += wallMs;
    }
    final needed = threshold.forDuration(durationMs);
    if (needed != null && _accumulatedMs < needed) return false;
    _recorded = true;
    unawaited(_record(trackId, _accumulatedMs));
    return true;
  }
}
