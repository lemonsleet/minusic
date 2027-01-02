import 'dart:async';

import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/domain/playback_audio_gateway.dart';
import 'package:minusic/features/player/domain/playback_engine.dart';
import 'package:minusic/features/player/domain/play_history_tracker.dart';
import 'package:minusic/features/player/domain/media_control_bridge.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/domain/queue_engine.dart';

/// One transport intent (play / next / previous / toggle / retry).
///
/// Intents and the committed request are separate generations on purpose:
/// [_activeRequestId] only moves when a load has really started playing
/// (or a pause/resume of the current track commits), so a failed or stale
/// intent never pollutes it and the still-current track keeps receiving
/// its position/completed events. Seek and mode changes are not intents
/// at all, so they cannot cancel an in-flight load or track change.
/// What discarding a failed/superseded load actually did to the
/// previous source. Only [_DiscardOutcome.restored] may be reported
/// as restored-paused; restoreFailed is a double failure and
/// superseded/cleared mean nothing was restored either.
enum _DiscardOutcome { restored, cleared, superseded, restoreFailed }

class _Intent {
  const _Intent(this.serial, this.requestId, this.order, {required this.explicit});

  final int serial;
  final String requestId;

  /// Position in the shared intent/interruption order, used to tell whether
  /// a device/focus loss happened after this intent began.
  final int order;
  final bool explicit;
}

class PlaybackController implements PlaybackEngine, SwipeNavigation {
  PlaybackController({
    required this._trackResolver,
    required this._audioGateway,
    required this._snapshotRepository,
    required this._notificationPermission,
    Set<String> failedTracks = const {},
    this.onFailedTracksChanged,
    this.history,
    this.mediaControlBridge,
  }) {
    _failed.addAll(failedTracks);
    mediaControlBridge?.attach(this);
    _eventSubscription = _audioGateway.events.listen(_onAudioEvent);
  }

  final _failed = <String>{};
  final void Function(Set<String>)? onFailedTracksChanged;
  bool isFailed(String id) => _failed.contains(id);
  void _mark(String id, bool failed) {
    if (failed ? _failed.add(id) : _failed.remove(id)) {
      onFailedTracksChanged?.call(Set.unmodifiable(_failed));
    }
  }

  final PlaybackTrackResolver _trackResolver;
  final PlaybackAudioGateway _audioGateway;
  final PlaybackSnapshotRepository _snapshotRepository;
  final PlaybackNotificationPermission _notificationPermission;

  /// Optional recent-play tracker (docs/arch/DATA.md play_history rules).
  final PlayHistoryTracker? history;

  /// Optional system media-session sink (notification / headset buttons).
  final MediaControlBridge? mediaControlBridge;
  final _snapshots = StreamController<PlaybackSnapshot>.broadcast(sync: true);

  late final StreamSubscription<PlaybackAudioEvent> _eventSubscription;
  QueueEngine _queue = QueueEngine();
  PlaybackSnapshot _snapshot = const PlaybackSnapshot();
  String _activeRequestId = '';
  var _intentSerial = 0;
  var _orderSerial = 0;
  var _lastExplicitOrder = 0;
  var _deviceLostOrder = 0;
  var _focusLostOrder = 0;
  int? _loadingIntentSerial;
  // The loading intent's request/track, so a source-invalidation
  // event arriving mid-load (its request tag may predate retags, and
  // the snapshot still shows the outgoing track) can be matched to
  // this load instead of being dropped or flashing an error early.
  String? _loadingRequestId;
  String? _loadingTrackId;
  String? _loadingEntryId;
  // Intent serial whose incoming entry was removed from the queue
  // while loading: that load is superseded and must not commit or
  // resurrect the removed entry / stale highlight on completion.
  int? _loadingEntryRemovedSerial;
  // Track whose source was invalidated while the latest load is in
  // flight. Only marked here; the load result emits the unified
  // outcome (success commits, failure reports decode_failed).
  String? _invalidatedWhileLoadingTrackId;
  String? _failureWhileLoadingTrackId;
  int? _pendingSeekMs;
  // Snapshot position is an optimistic seek target aimed at the
  // incoming track; superseding the load must restore the outgoing
  // position instead of persisting the target on the outgoing track.
  var _optimisticSeekActive = false;
  int? _pauseAfterLoadSerial;
  // Serial whose pause-after-load arm was already consumed in the
  // gateway-play window; toggle still flips against it.
  int? _pauseConsumedSerial;
  int? _playAfterLoadSerial;
  // Candidate queue of the latest in-flight load. Queue edits made
  // while it loads are mirrored into it, and next/previous derive
  // from it, so a deleted entry can never resurrect through the
  // still-uncommitted candidate and edits are never lost on commit.
  QueueEngine? _pendingCandidate;
  int? _pendingCandidateSerial;
  var _pendingRemoveCurrent = false;
  var _pendingAutoplay = true;
  // Position of the outgoing track when the load began, restored if
  // a seek aimed at the incoming track must be abandoned.
  var _outgoingPositionMs = 0;
  // Transport epoch: a non-transport explicit intent (next/play/...)
  // invalidates transport actions still queued behind an in-flight
  // one, so a queued pause cannot land on the new track.
  var _transportEpoch = 0;
  var _completedWhileLoading = false;
  var _statusBeforeLoading = PlaybackStatus.paused;
  var _seekSerial = 0;
  var _seekingFromPlaying = false;
  var _modeSerial = 0;
  var _internalRequestSerial = 0;
  var _needsAudioLoad = false;
  var _resumeOnFocusGain = false;
  var _disposed = false;
  var _lastPersistedPositionMs = 0;
  Future<void> _writeQueue = Future.value();
  Future<void> _queueEditChain = Future.value();
  Future<void> _transportChain = Future.value();
  // Last transport desire tapped (true=play, false=pause) while it is
  // queued/in flight, so a queue removal in between picks the
  // successor autoplay state the user actually asked for.
  bool? _transportDesiredPlaying;
  var _transportDesiredSerial = 0;
  Object? _persistenceError;
  final _naturalAttempted = <String>{};
  final _manualSkipAttempted = <String>{};
  var _noticeSerial = 0;
  var _durationWhileLoadingMs = 0;

  /// Retained for settings binding; natural-end failures always skip.
  var skipErrors = true;

  @override
  PlaybackSnapshot get snapshot => _snapshot;

  @override
  Track? get currentTrack => _queue.current?.track;

  @override
  QueueSnapshot get queueSnapshot => _queue.snapshot;

  @override
  String? get currentEntryId => _queue.current?.entryId;

  Object? get persistenceError => _persistenceError;
  @override
  Stream<PlaybackSnapshot> watchSnapshot() => _snapshots.stream;

  Future<void> restore() async {
    final intentSerialAtStart = _intentSerial;
    final stored = await _snapshotRepository.read();
    if (stored == null || _disposed || _intentSerial != intentSerialAtStart) return;
    _queue = QueueEngine.fromSnapshot(stored.queue);
    final current = _queue.current;
    var positionMs = stored.snapshot.positionMs;
    final knownDurationMs = stored.snapshot.durationMs > 0
        ? stored.snapshot.durationMs
        : (current?.track.durationMs ?? 0);
    // A position saved at (or past) the end restarts from the beginning
    // instead of restoring into an already-finished track.
    if (positionMs < 0 || (knownDurationMs > 0 && positionMs >= knownDurationMs)) {
      positionMs = 0;
    }
    _activeRequestId = '';
    _needsAudioLoad = current != null;
    _snapshot = stored.snapshot.copyWith(
      status: PlaybackStatus.paused,
      requestId: '',
      currentTrackId: current?.track.id,
      currentEntryId: current?.entryId,
      positionMs: positionMs,
      error: null,
    );
    _emit(_snapshot);
    if (current == null || isFailed(current.track.id)) return;
    // Preload the restored source (paused) so the system media session and
    // notification show its MediaItem before the first resume, instead of
    // an empty session until the user presses play.
    try {
      final durationMs = await _audioGateway.load(
        track: current.track,
        requestId: '',
        queueVersion: _queue.snapshot.version,
        initialPositionMs: positionMs,
      );
      if (_disposed || _intentSerial != intentSerialAtStart) {
        await _discardAndRetag('');
        return;
      }
      var restoredPositionMs = positionMs;
      if (durationMs > 0 && restoredPositionMs >= durationMs) {
        restoredPositionMs = 0;
        await _audioGateway.seek('', _queue.snapshot.version, 0);
      }
      _needsAudioLoad = false;
      _emit(
        _snapshot.copyWith(
          status: PlaybackStatus.paused,
          positionMs: restoredPositionMs,
          durationMs: durationMs > 0 ? durationMs : _snapshot.durationMs,
        ),
      );
    } catch (_) {
      if (_disposed || _intentSerial != intentSerialAtStart) return;
      _mark(current.track.id, true);
      // Keep _needsAudioLoad so the first resume retries the load and
      // surfaces the failure then; restore itself stays paused.
      _needsAudioLoad = true;
      _emit(_snapshot.copyWith(status: PlaybackStatus.paused, error: 'decode_failed'));
    }
  }

  @override
  Future<PlaybackSnapshot> play(String requestId, String trackId, TrackQuery sourceQuery) async {
    final intent = _beginIntent(requestId);
    _naturalAttempted.clear();
    final notificationGranted = await _notificationPermission.ensureForPlayback();
    final tracks = await _trackResolver.loadQueue(sourceQuery);
    if (!_isLatest(intent)) return _snapshot;
    _emit(_snapshot.copyWith(notificationDenied: !notificationGranted), persist: false);
    final candidate = QueueEngine.fromSnapshot(_queue.snapshot);
    try {
      candidate.replaceSource(tracks, trackId);
    } on ArgumentError {
      return _failSource(intent);
    }
    return _loadCandidate(intent, candidate, candidate.current!, 0);
  }

  @override
  Future<PlaybackSnapshot> playTracks(
    String requestId,
    List<Track> tracks,
    String trackId, {
    List<String>? entryIds,
    String? selectedEntryId,
  }) async {
    final intent = _beginIntent(requestId);
    _naturalAttempted.clear();
    final notificationGranted = await _notificationPermission.ensureForPlayback();
    if (!_isLatest(intent)) return _snapshot;
    _emit(_snapshot.copyWith(notificationDenied: !notificationGranted), persist: false);
    final candidate = QueueEngine.fromSnapshot(_queue.snapshot);
    try {
      candidate.replaceSource(
        tracks,
        trackId,
        entryIds: entryIds,
        selectedEntryId: selectedEntryId,
      );
    } on ArgumentError {
      return _failSource(intent);
    }
    return _loadCandidate(intent, candidate, candidate.current!, 0);
  }

  @override
  Future<PlaybackSnapshot> togglePlayPause(String requestId) => _serializeTransport(
    () => _togglePlayPauseNow(requestId),
    desiredPlaying:
        !(_transportDesiredPlaying ??
            (_snapshot.status == PlaybackStatus.playing ||
                _snapshot.status == PlaybackStatus.loading)),
  );

  Future<PlaybackSnapshot> _togglePlayPauseNow(String requestId) async {
    if (_snapshot.status == PlaybackStatus.loading &&
        _pendingCandidateSerial != null &&
        _pendingCandidateSerial == _intentSerial &&
        _pendingRemoveCurrent) {
      // The outgoing entry was deleted; toggling flips the
      // successor's effective playing state, never cancels the load
      // and resurrects the deleted track paused. An autoplay=false
      // successor toggles to playing, and a second toggle flips back.
      final serial = _intentSerial;
      final effectivePlaying =
          (_pendingAutoplay || _playAfterLoadSerial == serial) &&
          _pauseAfterLoadSerial != serial &&
          _pauseConsumedSerial != serial;
      if (effectivePlaying) {
        _pauseAfterLoadSerial = serial;
        _playAfterLoadSerial = null;
      } else {
        _pauseAfterLoadSerial = null;
        _pauseConsumedSerial = null;
        _playAfterLoadSerial = serial;
      }
      return _snapshot;
    }
    final current = _queue.current;
    if (current == null) return _snapshot;
    final intent = _beginIntent(requestId, fromTransport: true);
    _naturalAttempted.clear();
    if (_snapshot.status == PlaybackStatus.playing || _snapshot.status == PlaybackStatus.loading) {
      // Toggling while a load is in flight cancels that load (it becomes a
      // stale intent and is discarded on completion) and pauses the track
      // that is still current.
      return _pauseCurrent(intent);
    }
    final granted = await _notificationPermission.ensureForPlayback();
    if (!_isLatest(intent)) return _snapshot;
    _emit(_snapshot.copyWith(notificationDenied: !granted), persist: false);
    if (_needsAudioLoad) {
      // _needsAudioLoad is only cleared once playback really starts, so a
      // failed resume can simply be retried.
      return _loadCandidate(
        intent,
        QueueEngine.fromSnapshot(_queue.snapshot),
        current,
        _snapshot.positionMs,
      );
    }
    if (_blockedByInterruption(intent)) {
      _emit(_snapshot.copyWith(status: _interruptionStatus()));
      return _snapshot;
    }
    final previousActive = _activeRequestId;
    _activeRequestId = requestId;
    try {
      await _audioGateway.play(requestId, _snapshot.queueVersion);
    } catch (_) {
      await _rollbackActive(requestId, previousActive);
      if (!_isLatest(intent)) return _snapshot;
      _emit(
        _snapshot.copyWith(
          requestId: _activeRequestId,
          status: _blockedByInterruption(intent) ? _interruptionStatus() : PlaybackStatus.paused,
          error: _blockedByInterruption(intent) ? null : 'decode_failed',
        ),
      );
      return _snapshot;
    }
    if (!_isLatest(intent)) return _snapshot;
    _emit(_snapshot.copyWith(requestId: requestId, status: PlaybackStatus.playing, error: null));
    return _snapshot;
  }

  @override
  Future<PlaybackSnapshot> playExplicit(String requestId) =>
      _serializeTransport(() => _playExplicitNow(requestId), desiredPlaying: true);

  Future<PlaybackSnapshot> _playExplicitNow(String requestId) async {
    if (_snapshot.status == PlaybackStatus.playing) return _snapshot;
    if (_snapshot.status == PlaybackStatus.loading &&
        _loadingIntentSerial != null &&
        _loadingIntentSerial == _intentSerial) {
      // The in-flight load will start playing; just cancel any pending
      // pause-after-load. Never toggle it off. An autoplay=false load
      // (paused removal successor) needs an explicit play-after-load
      // arm, or it would still commit muted.
      _pauseAfterLoadSerial = null;
      _pauseConsumedSerial = null;
      // Always arm: besides starting an autoplay=false load, the arm
      // is the signal that overrides a pause-after-load already
      // consumed in the gateway-play window.
      _playAfterLoadSerial = _loadingIntentSerial;
      return _snapshot;
    }
    if (_queue.current == null) return _snapshot;
    // Paused / seeking / error / deviceLost: reuse the toggle resume
    // path, which is safe here because status is not playing/loading.
    return _togglePlayPauseNow(requestId);
  }

  @override
  Future<PlaybackSnapshot> pauseExplicit(String requestId) =>
      _serializeTransport(() => _pauseExplicitNow(requestId), desiredPlaying: false);

  Future<PlaybackSnapshot> _pauseExplicitNow(String requestId) async {
    switch (_snapshot.status) {
      case PlaybackStatus.paused:
      case PlaybackStatus.idle:
      case PlaybackStatus.error:
      case PlaybackStatus.deviceLost:
        // An explicit pause after a focus-loss pause must not be
        // undone by focus regain auto-resume.
        _resumeOnFocusGain = false;
        return _snapshot;
      case PlaybackStatus.loading:
        // Commit the incoming track paused; do not cancel the change.
        // An explicit pause must not be undone by focus regain, even
        // when the resume flag was set before this load began.
        _resumeOnFocusGain = false;
        if (_loadingIntentSerial != null && _loadingIntentSerial == _intentSerial) {
          _pauseAfterLoadSerial = _loadingIntentSerial;
          _playAfterLoadSerial = null;
          return _snapshot;
        }
        return _snapshot;
      case PlaybackStatus.playing:
      case PlaybackStatus.seeking:
        _seekSerial += 1; // invalidate any in-flight seek emit
        final intent = _beginIntent(requestId, fromTransport: true);
        _naturalAttempted.clear();
        return _pauseCurrent(intent);
    }
  }

  @override
  Future<PlaybackSnapshot> jumpToEntry(String requestId, String entryId) =>
      _serializeQueueEdit(() async {
        final derivedFromPending =
            _pendingCandidateSerial == _intentSerial && _pendingCandidate != null;
        final capturedRemoveCurrent = derivedFromPending && _pendingRemoveCurrent;
        final capturedAutoplay = _pendingAutoplay;
        final base = derivedFromPending ? _pendingCandidate! : _queue;
        if (base.current?.entryId == entryId && identical(base, _queue)) {
          final intent = _beginIntent(requestId);
          _naturalAttempted.clear();
          return _restart(intent);
        }
        final candidate = QueueEngine.fromSnapshot(base.snapshot);
        final navigation = candidate.jumpTo(entryId);
        if (navigation == null) return _snapshot;
        final intent = _beginIntent(requestId);
        _naturalAttempted.clear();
        // A restart derived from the pending candidate is still the
        // uncommitted successor load: keep its captured autoplay /
        // remove-current semantics instead of restarting the live
        // (possibly deleted) current entry.
        return _loadCandidate(
          intent,
          candidate,
          navigation.entry,
          0,
          autoplay: navigation.restart && derivedFromPending ? capturedAutoplay : true,
          removeCurrent: capturedRemoveCurrent,
        );
      });

  @override
  Future<QueueRemoveResult> removeQueueEntry(String requestId, String entryId) =>
      _serializeQueueEdit(() async {
        final wasPlaying =
            _snapshot.status == PlaybackStatus.playing ||
            (_snapshot.status == PlaybackStatus.seeking && _seekingFromPlaying);
        final wasLoading =
            _snapshot.status == PlaybackStatus.loading &&
            _loadingIntentSerial != null &&
            _loadingIntentSerial == _intentSerial;
        // A pause armed for the in-flight load (drag-out / pause
        // during loading) must also silence the successor: removing
        // the current entry must not turn it back into autoplay.
        final pauseAfterLoadArmed = wasLoading && _pauseAfterLoadSerial == _loadingIntentSerial;
        final intentSerialAtStart = _intentSerial;
        final candidate = QueueEngine.fromSnapshot(_queue.snapshot);
        final result = candidate.removeEntry(entryId, failed: _failed);
        if (!result.removed) {
          return QueueRemoveResult(removed: false, removedCurrent: false, snapshot: _snapshot);
        }
        // Any queue removal invalidates an in-flight seek emit.
        _seekSerial += 1;
        if (!result.removedCurrent) {
          // Removing the incoming entry supersedes its load: mark it
          // so completion discards instead of resurrecting the entry
          // and writing back the stale highlight.
          if (wasLoading && _loadingEntryId == entryId) {
            _loadingEntryRemovedSerial = _loadingIntentSerial;
          }
          // In-place only: never reload the current track, so paused
          // stays silent and history/manual/shuffle are untouched.
          _queue = candidate;
          // Mirror into the pending candidate so its commit cannot
          // resurrect the removed entry.
          final pending = _pendingCandidate;
          if (pending != null && pending.current?.entryId != entryId) {
            pending.removeEntry(entryId);
          }
          await _audioGateway.retag(_activeRequestId, candidate.snapshot.version);
          // A newer intent that committed during the retag owns the
          // snapshot; do not emit the pre-removal highlight over it.
          if (_intentSerial == intentSerialAtStart) {
            _emit(
              _snapshot.copyWith(
                queueVersion: candidate.snapshot.version,
                currentEntryId: candidate.current?.entryId,
              ),
            );
          }
          return QueueRemoveResult(removed: true, removedCurrent: false, snapshot: _snapshot);
        }
        final successor = result.successor;
        if (successor == null) {
          final intent = _beginIntent(requestId, keepTransportDesired: true);
          _queue = candidate;
          // Optimistically clear the deleted highlight before the
          // pause await, so next/previous/pause in between cannot
          // re-emit the deleted track from the stale snapshot.
          _emit(
            _snapshot.copyWith(
              requestId: intent.requestId,
              currentTrackId: null,
              currentEntryId: null,
              status: PlaybackStatus.paused,
              positionMs: 0,
              durationMs: 0,
              queueVersion: candidate.snapshot.version,
              error: null,
            ),
            persist: false,
          );
          Object? pauseError;
          try {
            await _audioGateway.pause(intent.requestId, candidate.snapshot.version);
          } catch (error) {
            pauseError = error;
          }
          // A newer play that committed while pausing owns the
          // snapshot; never overwrite it with paused/current=null.
          if (!_isLatest(intent)) {
            return QueueRemoveResult(removed: true, removedCurrent: true, snapshot: _snapshot);
          }
          _needsAudioLoad = false;
          _activeRequestId = intent.requestId;
          _emit(
            _snapshot.copyWith(
              requestId: intent.requestId,
              currentTrackId: null,
              currentEntryId: null,
              status: PlaybackStatus.paused,
              positionMs: 0,
              durationMs: 0,
              queueVersion: candidate.snapshot.version,
              error: pauseError == null ? null : 'decode_failed',
            ),
          );
          return QueueRemoveResult(removed: true, removedCurrent: true, snapshot: _snapshot);
        }
        final intent = _beginIntent(requestId, keepTransportDesired: true);
        _naturalAttempted.clear();
        final snapshot = await _loadCandidate(
          intent,
          candidate,
          successor,
          0,
          autoplay: pauseAfterLoadArmed
              ? false
              : (_transportDesiredPlaying ?? (wasPlaying || wasLoading)),
          removeCurrent: true,
        );
        return QueueRemoveResult(removed: true, removedCurrent: true, snapshot: snapshot);
      });

  @override
  Future<PlaybackSnapshot> next(
    String requestId, {
    bool naturalEnd = false,
    bool pauseAfterLoad = false,
  }) async {
    final derivedFromPending =
        _pendingCandidateSerial == _intentSerial && _pendingCandidate != null;
    final capturedRemoveCurrent = derivedFromPending && _pendingRemoveCurrent;
    final capturedAutoplay = _pendingAutoplay;
    final intent = _beginIntent(requestId, explicit: !naturalEnd);
    if (pauseAfterLoad) _pauseAfterLoadSerial = intent.serial;
    if (naturalEnd) {
      final current = _pendingCandidate?.current ?? _queue.current;
      if (current != null) _naturalAttempted.add(current.entryId);
    } else {
      _naturalAttempted.clear();
      _manualSkipAttempted.clear();
    }
    // Derive from the pending candidate while a load is uncommitted:
    // the live queue still contains entries the candidate deleted.
    final candidate = QueueEngine.fromSnapshot(
      (derivedFromPending ? _pendingCandidate! : _queue).snapshot,
    );
    if (!naturalEnd && candidate.current != null) {
      _manualSkipAttempted.add(candidate.current!.track.id);
    }
    QueueNavigation? navigation;
    if (naturalEnd) {
      navigation = candidate.advancePlayable(_failed, naturalEnd: true);
    } else {
      // A manual track change tries the adjacent entry itself so an
      // unplayable neighbor can be shown instead of silently jumping
      // over it from the persisted failed set. Only entries already
      // tried in this manual-skip burst are skipped.
      for (
        var i = 0;
        i < candidate.snapshot.source.length + candidate.snapshot.manual.length + 1;
        i++
      ) {
        final nav = candidate.next();
        if (nav == null || !_manualSkipAttempted.contains(nav.entry.track.id)) {
          navigation = nav;
          break;
        }
      }
    }
    if (navigation == null) {
      // Empty queue (e.g. delete-empty pause still in flight): align
      // with the empty snapshot instead of pausing a deleted track.
      if (candidate.current == null) return _snapshot;
      return _pauseCurrent(intent, clearError: true);
    }
    if (naturalEnd &&
        !derivedFromPending &&
        navigation.entry.entryId == _queue.current?.entryId &&
        _naturalAttempted.length == 1 &&
        _queue.previewPlayable(_failed)?.entryId == navigation.entry.entryId &&
        !pauseAfterLoad) {
      if (_audioGateway case SongTransitionGateway(handoffPending: true)) {
        return _loadCandidate(intent, candidate, navigation.entry, 0, naturalEnd: true);
      }
      if (navigation.restart) return _restart(intent);
    }
    if (navigation.restart) {
      // A restart derived from the pending candidate must load that
      // candidate entry, never restart the live current entry (which
      // the candidate may have deleted).
      if (derivedFromPending) {
        return _loadCandidate(
          intent,
          candidate,
          navigation.entry,
          0,
          naturalEnd: naturalEnd,
          autoplay: capturedAutoplay,
          removeCurrent: capturedRemoveCurrent,
        );
      }
      return _restart(intent);
    }
    if (naturalEnd && _naturalAttempted.contains(navigation.entry.entryId)) {
      return _pauseCurrent(intent, clearError: true);
    }
    if (naturalEnd) _naturalAttempted.add(navigation.entry.entryId);
    return _loadCandidate(
      intent,
      candidate,
      navigation.entry,
      0,
      naturalEnd: naturalEnd,
      manualSkipDirection: !naturalEnd ? 1 : 0,
      removeCurrent: capturedRemoveCurrent,
    );
  }

  @override
  Future<PlaybackSnapshot> previous(String requestId) => _previous(requestId, _snapshot.positionMs);

  @override
  Future<PlaybackSnapshot> skipBack(String requestId) => _previous(requestId, 0);

  Future<PlaybackSnapshot> _previous(String requestId, int positionMs) async {
    final derivedFromPending =
        _pendingCandidateSerial == _intentSerial && _pendingCandidate != null;
    final capturedRemoveCurrent = derivedFromPending && _pendingRemoveCurrent;
    final capturedAutoplay = _pendingAutoplay;
    final intent = _beginIntent(requestId);
    _naturalAttempted.clear();
    _manualSkipAttempted.clear();
    // Derive from the pending candidate while a load is uncommitted:
    // the live queue still contains entries the candidate deleted.
    final candidate = QueueEngine.fromSnapshot(
      (derivedFromPending ? _pendingCandidate! : _queue).snapshot,
    );
    if (candidate.current != null) {
      _manualSkipAttempted.add(candidate.current!.track.id);
    }
    QueueNavigation? navigation;
    for (
      var i = 0;
      i < candidate.snapshot.source.length + candidate.snapshot.manual.length + 1;
      i++
    ) {
      final nav = candidate.previous(i == 0 ? positionMs : 0);
      if (nav == null || nav.restart || !_manualSkipAttempted.contains(nav.entry.track.id)) {
        navigation = nav;
        break;
      }
    }
    if (navigation == null) return _snapshot;
    if (navigation.restart) {
      // Restarting the pending candidate entry (first entry, or
      // position past the restart threshold) goes through the
      // candidate load with its captured semantics; _restart would
      // seek+play the live current entry, resurrecting a deleted
      // outgoing track.
      if (derivedFromPending) {
        return _loadCandidate(
          intent,
          candidate,
          navigation.entry,
          0,
          autoplay: capturedAutoplay,
          removeCurrent: capturedRemoveCurrent,
        );
      }
      return _restart(intent);
    }
    return _loadCandidate(
      intent,
      candidate,
      navigation.entry,
      0,
      manualSkipDirection: -1,
      removeCurrent: capturedRemoveCurrent,
    );
  }

  @override
  Future<PlaybackSnapshot> seek(String requestId, int positionMs) async {
    // Seek is decoupled from the load/track-change generation: it neither
    // cancels an in-flight load nor retags the current track's events.
    if (_queue.current == null) return _snapshot;
    final serial = ++_seekSerial;
    final targetMs = positionMs < 0 ? 0 : positionMs;
    if (_loadingIntentSerial != null && _loadingIntentSerial == _intentSerial) {
      // Apply to the incoming track once it has loaded, before it starts.
      _pendingSeekMs = targetMs;
      _optimisticSeekActive = true;
      _emit(_snapshot.copyWith(positionMs: targetMs), persist: false);
      return _snapshot;
    }
    if (_needsAudioLoad) {
      _emit(_snapshot.copyWith(positionMs: targetMs));
      return _snapshot;
    }
    final previousStatus = _snapshot.status;
    _seekingFromPlaying = previousStatus == PlaybackStatus.playing;
    final previousPositionMs = _snapshot.positionMs;
    _emit(_snapshot.copyWith(status: PlaybackStatus.seeking), persist: false);
    try {
      await _audioGateway.seek(_activeRequestId, _snapshot.queueVersion, targetMs);
    } catch (_) {
      if (serial == _seekSerial && !_disposed) {
        _emit(_snapshot.copyWith(status: previousStatus, positionMs: previousPositionMs));
      }
      return _snapshot;
    }
    if (serial != _seekSerial || _disposed) return _snapshot;
    _emit(
      _snapshot.copyWith(
        status: switch (previousStatus) {
          PlaybackStatus.playing => PlaybackStatus.playing,
          PlaybackStatus.deviceLost => PlaybackStatus.deviceLost,
          _ => PlaybackStatus.paused,
        },
        positionMs: targetMs,
      ),
    );
    return _snapshot;
  }

  @override
  Future<PlaybackSnapshot> setMode(String requestId, PlaybackMode mode) async {
    // Mode changes are decoupled from the load/track-change generation for
    // the same reason as seek; a load in flight rebases the new mode into
    // its candidate queue when it commits.
    final serial = ++_modeSerial;
    final intentSerialAtStart = _intentSerial;
    _queue.setMode(mode);
    _pendingCandidate?.setMode(mode);
    await _audioGateway.retag(_activeRequestId, _queue.snapshot.version);
    if (serial != _modeSerial || _disposed || _intentSerial != intentSerialAtStart) {
      return _snapshot;
    }
    _emit(
      _snapshot.copyWith(
        requestId: _activeRequestId,
        mode: mode,
        queueVersion: _queue.snapshot.version,
      ),
    );
    return _snapshot;
  }

  @override
  Future<PlaybackSnapshot> retryCurrent(String requestId) async {
    final entry = _queue.current;
    if (entry == null) return _snapshot;
    final intent = _beginIntent(requestId);
    return _loadCandidate(
      intent,
      QueueEngine.fromSnapshot(_queue.snapshot),
      entry,
      _snapshot.positionMs,
    );
  }

  @override
  Future<QueueEditResult> queueNext(String trackId) =>
      _serializeQueueEdit(() => _editQueue(trackId, playNext: true));

  @override
  Future<QueueEditResult> appendQueue(String trackId) =>
      _serializeQueueEdit(() => _editQueue(trackId, playNext: false));

  @override
  Future<QueueEditResult?> undoQueueEdit(String entryId) => _serializeQueueEdit(() async {
    // QueueEngine enforces the contract: only the most recent queue edit
    // can be undone; anything else returns null and changes nothing.
    final intentSerialAtStart = _intentSerial;
    final result = _queue.removeManual(entryId);
    if (result == null) return null;
    _pendingCandidate?.removeManualEntry(entryId);
    if (_loadingIntentSerial != null &&
        _loadingIntentSerial == _intentSerial &&
        _loadingEntryId == entryId) {
      _loadingEntryRemovedSerial = _loadingIntentSerial;
    }
    await _audioGateway.retag(_activeRequestId, result.queueVersion);
    if (_intentSerial == intentSerialAtStart && _queue.snapshot.version == result.queueVersion) {
      _emit(_snapshot.copyWith(queueVersion: result.queueVersion));
    }
    return result;
  });

  /// Transport intents (toggle / explicit play / explicit pause) run
  /// strictly in call order, last writer wins: a play tapped while a
  /// pause is still in flight (snapshot still says playing) is queued
  /// behind it and then actually plays, instead of being swallowed
  /// by the idempotence check, and vice versa.
  Future<T> _serializeTransport<T>(Future<T> Function() action, {required bool desiredPlaying}) {
    final serial = ++_transportDesiredSerial;
    final epoch = _transportEpoch;
    _transportDesiredPlaying = desiredPlaying;
    final result = _transportChain.then((_) async {
      try {
        // A non-transport explicit intent (next/play/remove...) since
        // this was queued supersedes it: skip instead of landing a
        // stale pause/play on the new track.
        if (epoch != _transportEpoch) return _snapshot as T;
        return await action();
      } finally {
        if (_transportDesiredSerial == serial) {
          _transportDesiredPlaying = null;
        }
      }
    });
    _transportChain = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  /// Queue edits run strictly in call order, so rapid "play next" taps
  /// cannot be reordered by a slow track lookup finishing after a fast one.
  Future<T> _serializeQueueEdit<T>(Future<T> Function() edit) {
    final result = _queueEditChain.then((_) => edit());
    _queueEditChain = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<QueueEditResult> _editQueue(String trackId, {required bool playNext}) async {
    final track = await _trackResolver.findById(trackId);
    if (track == null) throw StateError('source_offline');
    final intentSerialAtStart = _intentSerial;
    final result = playNext ? _queue.playNext(track) : _queue.appendQueue(track);
    // Mirror into the pending candidate so committing it cannot lose
    // this edit (and a failed load keeps it in the live queue).
    _pendingCandidate?.insertManualEntry(result.entryId, track, playNext: playNext);
    await _audioGateway.retag(_activeRequestId, result.queueVersion);
    // Do not write back a stale queueVersion over a newer intent/edit
    // that committed during the retag.
    if (_intentSerial == intentSerialAtStart && _queue.snapshot.version == result.queueVersion) {
      _emit(_snapshot.copyWith(queueVersion: result.queueVersion));
    }
    return result;
  }

  Future<PlaybackSnapshot> _pauseCurrent(_Intent intent, {bool clearError = false}) async {
    final previousActive = _activeRequestId;
    _activeRequestId = intent.requestId;
    try {
      await _audioGateway.pause(intent.requestId, _snapshot.queueVersion);
    } catch (_) {
      await _rollbackActive(intent.requestId, previousActive);
      if (_isLatest(intent)) {
        _emit(_snapshot.copyWith(requestId: _activeRequestId, error: 'decode_failed'));
      }
      return _snapshot;
    }
    if (!_isLatest(intent)) return _snapshot;
    _resumeOnFocusGain = false;
    _emit(
      _snapshot.copyWith(
        requestId: intent.requestId,
        status: PlaybackStatus.paused,
        displayTrack: null,
        error: clearError ? null : _snapshot.error,
      ),
    );
    return _snapshot;
  }

  Future<PlaybackSnapshot> _loadCandidate(
    _Intent intent,
    QueueEngine candidate,
    QueueEntry entry,
    int initialPositionMs, {
    bool naturalEnd = false,
    int manualSkipDirection = 0,
    bool autoplay = true,
    bool removeCurrent = false,
  }) async {
    _pendingCandidate = candidate;
    _pendingCandidateSerial = intent.serial;
    _pendingRemoveCurrent = removeCurrent;
    _pendingAutoplay = autoplay;
    _outgoingPositionMs = _snapshot.positionMs;
    try {
      return await _loadCandidateInner(
        intent,
        candidate,
        entry,
        initialPositionMs,
        naturalEnd: naturalEnd,
        manualSkipDirection: manualSkipDirection,
        autoplay: autoplay,
        removeCurrent: removeCurrent,
      );
    } finally {
      if (_pendingCandidateSerial == intent.serial) {
        _pendingCandidate = null;
        _pendingCandidateSerial = null;
        _pendingRemoveCurrent = false;
        _pendingAutoplay = true;
      }
    }
  }

  /// Rebase the candidate onto live-queue edits that landed after the
  /// last rebase point. Called before every commit point (load,
  /// pending-seek and gateway-play windows), not just once, so edits
  /// during any await survive the commit. Edits are also mirrored
  /// into the candidate as they happen; rebase is the safety net for
  /// paths that replaced the live queue wholesale. A candidate whose
  /// source was replaced wholesale must not be rebased against the
  /// old live source (it would drop the new source), so only rebase
  /// when the candidate current entry exists in the live queue or the
  /// live queue is the candidate's own base.
  void _rebaseCandidate(QueueEngine candidate, int baseVersion) {
    if (_queue.snapshot.version == baseVersion) return;
    if (identical(_queue, candidate)) return;
    final liveById = {for (final e in _queue.snapshot.source) e.entryId: e.track.id};
    final sameSource = candidate.snapshot.source.every((e) => liveById[e.entryId] == e.track.id);
    if (!sameSource) return;
    candidate.rebasePendingFrom(_queue.snapshot);
  }

  Future<PlaybackSnapshot> _loadCandidateInner(
    _Intent intent,
    QueueEngine candidate,
    QueueEntry entry,
    int initialPositionMs, {
    bool naturalEnd = false,
    int manualSkipDirection = 0,
    bool autoplay = true,
    bool removeCurrent = false,
  }) async {
    final baseVersion = _queue.snapshot.version;
    if (_snapshot.status != PlaybackStatus.loading) {
      _statusBeforeLoading = _snapshot.status;
    }
    _loadingIntentSerial = intent.serial;
    _loadingRequestId = intent.requestId;
    _loadingTrackId = entry.track.id;
    _loadingEntryId = entry.entryId;
    _loadingEntryRemovedSerial = null;
    _invalidatedWhileLoadingTrackId = null;
    _failureWhileLoadingTrackId = null;
    _durationWhileLoadingMs = 0;
    _pendingSeekMs = null;
    _optimisticSeekActive = false;
    _completedWhileLoading = false;
    _emit(
      _snapshot.copyWith(
        requestId: intent.requestId,
        status: PlaybackStatus.loading,
        error: null,
        displayTrack: entry.track,
      ),
      persist: false,
    );
    final int loadedDurationMs;
    try {
      loadedDurationMs = await _audioGateway.load(
        track: entry.track,
        requestId: intent.requestId,
        queueVersion: candidate.snapshot.version,
        initialPositionMs: initialPositionMs,
      );
    } catch (error) {
      final invalidatedWhileLoading = _invalidatedWhileLoadingTrackId != null;
      final removedWhileLoading = _loadingEntryRemovedSerial == intent.serial;
      if (_loadingIntentSerial == intent.serial) {
        _invalidatedWhileLoadingTrackId = null;
      }
      _clearLoading(intent);
      if (!_isLatest(intent)) return _snapshot;
      if (removedWhileLoading) {
        return _finishRemovedLoading(
          intent,
          restoreFailed: error is PlaybackSourceInvalidatedException,
        );
      }
      if (!_blockedByInterruption(intent)) _mark(entry.track.id, true);
      if (removeCurrent) {
        return _commitRemoveFailure(intent, candidate, entry, baseVersion);
      }
      if (manualSkipDirection != 0) {
        return _handleManualNavigationFailure(
          intent,
          entry,
          restoredByGateway:
              error is! PlaybackSourceInvalidatedException && !invalidatedWhileLoading,
        );
      }
      if (naturalEnd) {
        return _commitNaturalFailure(intent, candidate, entry, baseVersion);
      }
      // Double failure (load + restore both failed, source
      // invalidated): nothing was restored paused, so report a plain
      // decode failure and require a reload on retry instead of the
      // restored-paused toast.
      // An invalidation marked during loading (old or incoming
      // source) means nothing was restored paused either, even when
      // the load itself failed with a plain error.
      final restoreFailed = error is PlaybackSourceInvalidatedException || invalidatedWhileLoading;
      if (restoreFailed ||
          _snapshot.currentTrackId == null ||
          _snapshot.currentTrackId == entry.track.id) {
        _needsAudioLoad = _snapshot.currentTrackId != null;
      } else {
        _needsAudioLoad = false;
      }
      // The gateway restored the previous source under its committed
      // source identity and _activeRequestId never moved, so the
      // current track keeps its progress and completion events.
      final completedWhileLoading = _completedWhileLoading;
      _completedWhileLoading = false;
      _pendingSeekMs = null;
      _optimisticSeekActive = false;
      _emit(
        _snapshot.copyWith(
          positionMs: _outgoingPositionMs,
          requestId: _activeRequestId,
          // The gateway restored the previous source paused (confirmed
          // behaviour, no auto-resume); say so in status and error code
          // so the UI can toast exactly that.
          status: _snapshot.currentTrackId == null || restoreFailed
              ? PlaybackStatus.error
              : _blockedByInterruption(intent)
              ? _interruptionStatus()
              : PlaybackStatus.paused,
          queueVersion: _queue.snapshot.version,
          mode: _queue.snapshot.mode,
          displayTrack: null,
          // Same-track resume failure is not "restored previous", and
          // a double failure restored nothing at all.
          error:
              restoreFailed ||
                  _snapshot.currentTrackId == null ||
                  _snapshot.currentTrackId == entry.track.id
              ? 'decode_failed'
              : 'playback_failed_restored_paused',
        ),
      );
      if (completedWhileLoading) {
        return next(_internalRequest('completed'), naturalEnd: true);
      }
      return _snapshot;
    }
    final durationMs = loadedDurationMs > 0
        ? loadedDurationMs
        : (_durationWhileLoadingMs > 0 ? _durationWhileLoadingMs : (entry.track.durationMs ?? 0));
    if (!_isLatest(intent)) {
      _clearLoading(intent);
      await _discardAndRetag(intent.requestId);
      return _snapshot;
    }
    if (_loadingEntryRemovedSerial == intent.serial) {
      _clearLoading(intent);
      await _discardAndRetag(intent.requestId);
      if (!_isLatest(intent)) return _snapshot;
      return _finishRemovedLoading(intent);
    }
    if (_failureWhileLoadingTrackId == entry.track.id) {
      _failureWhileLoadingTrackId = null;
      _clearLoading(intent);
      _mark(entry.track.id, true);
      return _failInvalidatedLoad(
        intent,
        candidate,
        entry,
        baseVersion,
        naturalEnd: naturalEnd,
        manualSkipDirection: manualSkipDirection,
        removeCurrent: removeCurrent,
      );
    }
    if (_invalidatedWhileLoadingTrackId == entry.track.id) {
      // The incoming source was invalidated while loading; do not
      // start/commit it. The load result emits the unified error.
      _invalidatedWhileLoadingTrackId = null;
      _clearLoading(intent);
      return _failInvalidatedLoad(
        intent,
        candidate,
        entry,
        baseVersion,
        naturalEnd: naturalEnd,
        manualSkipDirection: manualSkipDirection,
        removeCurrent: removeCurrent,
      );
    }
    // Invalidation of the outgoing source only: the new source is
    // valid, so committing it is the unified outcome, no error flash.
    _invalidatedWhileLoadingTrackId = null;
    _rebaseCandidate(candidate, baseVersion);
    var positionMs = initialPositionMs;
    // Loop: a seek landing during the gateway-seek window re-pends
    // and must be applied too, not swallowed by the commit below.
    // The optimistic mark stays until a terminal commit so a
    // superseding intent can still restore the outgoing position.
    while (_pendingSeekMs != null) {
      final pendingSeekMs = _pendingSeekMs!;
      _pendingSeekMs = null;
      try {
        await _audioGateway.seek(intent.requestId, candidate.snapshot.version, pendingSeekMs);
        positionMs = pendingSeekMs;
      } catch (_) {
        // Keep the load position; playback itself is unaffected.
      }
      if (!_isLatest(intent)) {
        _clearLoading(intent);
        await _discardAndRetag(intent.requestId);
        return _snapshot;
      }
    }
    if (_loadingEntryRemovedSerial == intent.serial) {
      _clearLoading(intent);
      await _discardAndRetag(intent.requestId);
      if (!_isLatest(intent)) return _snapshot;
      return _finishRemovedLoading(intent);
    }
    // Edits during the pending-seek window must survive too.
    _rebaseCandidate(candidate, baseVersion);
    final explicitPause = _pauseAfterLoadSerial == intent.serial;
    final explicitPlay = _playAfterLoadSerial == intent.serial;
    if (_blockedByInterruption(intent)) {
      // Headphones were unplugged (or focus lost) while loading: commit
      // blocked (deviceLost / focus-paused), never plain paused, and
      // never start on the loudspeaker. An explicit pause during
      // loading still wins over focus-regain auto-resume.
      _pauseAfterLoadSerial = null;
      return _commitBlocked(
        intent,
        candidate,
        entry,
        positionMs,
        durationMs,
        resumeOnFocusGain: (autoplay || explicitPlay) && !explicitPause,
      );
    }
    if ((!autoplay && !explicitPlay) || explicitPause) {
      _pauseAfterLoadSerial = null;
      _playAfterLoadSerial = null;
      return _commitPaused(intent, candidate, entry, positionMs, durationMs);
    }
    _playAfterLoadSerial = null;
    try {
      await _audioGateway.play(intent.requestId, candidate.snapshot.version);
    } catch (_) {
      final removedWhileLoading = _loadingEntryRemovedSerial == intent.serial;
      _clearLoading(intent);
      if (!_isLatest(intent)) {
        await _discardAndRetag(intent.requestId);
        return _snapshot;
      }
      if (removedWhileLoading) {
        await _discardAndRetag(intent.requestId);
        if (!_isLatest(intent)) return _snapshot;
        return _finishRemovedLoading(intent);
      }
      if (_blockedByInterruption(intent)) {
        // A seek aimed at the incoming track during the play window
        // still applies to the blocked commit's resume position.
        while (_pendingSeekMs != null) {
          final pendingSeekMs = _pendingSeekMs!;
          _pendingSeekMs = null;
          try {
            await _audioGateway.seek(intent.requestId, candidate.snapshot.version, pendingSeekMs);
            positionMs = pendingSeekMs;
          } catch (_) {
            // Keep the load position; the blocked commit stands.
          }
          if (!_isLatest(intent)) {
            await _discardAndRetag(intent.requestId);
            return _snapshot;
          }
        }
        return _commitBlocked(
          intent,
          candidate,
          entry,
          positionMs,
          durationMs,
          resumeOnFocusGain:
              (autoplay || explicitPlay || _playAfterLoadSerial == intent.serial) &&
              _pauseAfterLoadSerial != intent.serial,
        );
      }
      _mark(entry.track.id, true);
      if (removeCurrent) {
        // Successor failed to start: commit it as current/error.
        // Discarding would restore the deleted track's source.
        return _commitRemoveFailure(intent, candidate, entry, baseVersion);
      }
      // Explicit start failure: put the previous source back and report it
      // instead of claiming the new track is playing. Only a discard
      // that really restored the previous source may say so; a double
      // failure (restore also failed), a superseded discard and a
      // cleared source all report decode_failed and need a reload.
      final discardOutcome = await _discardAndRetag(intent.requestId);
      if (!_isLatest(intent)) {
        // A newer intent (play/pause) owns the snapshot now; this
        // superseded discard must not emit its error over it. Only
        // repair the reload flag to match what discard actually did.
        _needsAudioLoad =
            discardOutcome != _DiscardOutcome.restored && _snapshot.currentTrackId != null;
        return _snapshot;
      }
      if (manualSkipDirection != 0) {
        return _handleManualNavigationFailure(
          intent,
          entry,
          restoredByGateway: discardOutcome == _DiscardOutcome.restored,
        );
      }
      if (naturalEnd) {
        return _commitNaturalFailure(intent, candidate, entry, baseVersion);
      }
      final restored = discardOutcome == _DiscardOutcome.restored;
      final restoredPrevious =
          restored &&
          _snapshot.currentTrackId != null &&
          _snapshot.currentTrackId != entry.track.id;
      _needsAudioLoad = !restored && _snapshot.currentTrackId != null;
      _pendingSeekMs = null;
      _optimisticSeekActive = false;
      _emit(
        _snapshot.copyWith(
          positionMs: _outgoingPositionMs,
          requestId: _activeRequestId,
          status: _snapshot.currentTrackId == null || !restored
              ? PlaybackStatus.error
              : PlaybackStatus.paused,
          queueVersion: _queue.snapshot.version,
          mode: _queue.snapshot.mode,
          displayTrack: null,
          error: restoredPrevious ? 'playback_failed_restored_paused' : 'decode_failed',
        ),
      );
      return _snapshot;
    }
    // Play succeeded, but a seek or pause arm may have landed during
    // the gateway-play window (or during the seek/pause windows
    // below): loop rechecking both so neither is swallowed by the
    // playing commit. A consumed pause arm is remembered locally;
    // an explicit play arm landing afterwards overrides it.
    var pauseAfterPlay = false;
    while (true) {
      if (_loadingEntryRemovedSerial == intent.serial) {
        _clearLoading(intent);
        await _discardAndRetag(intent.requestId);
        if (!_isLatest(intent)) return _snapshot;
        return _finishRemovedLoading(intent);
      }
      if (_invalidatedWhileLoadingTrackId == entry.track.id) {
        // Invalidated during the play/commit window, when the snapshot
        // still showed the outgoing track: do not commit the new track
        // as playing on a source the gateway already forgot.
        _invalidatedWhileLoadingTrackId = null;
        _clearLoading(intent);
        if (!_isLatest(intent)) {
          await _discardAndRetag(intent.requestId);
          return _snapshot;
        }
        return _failInvalidatedLoad(
          intent,
          candidate,
          entry,
          baseVersion,
          naturalEnd: naturalEnd,
          manualSkipDirection: manualSkipDirection,
          removeCurrent: removeCurrent,
        );
      }
      if (_failureWhileLoadingTrackId == entry.track.id) {
        _failureWhileLoadingTrackId = null;
        _clearLoading(intent);
        if (!_isLatest(intent)) {
          await _discardAndRetag(intent.requestId);
          return _snapshot;
        }
        _mark(entry.track.id, true);
        return _failInvalidatedLoad(
          intent,
          candidate,
          entry,
          baseVersion,
          naturalEnd: naturalEnd,
          manualSkipDirection: manualSkipDirection,
          removeCurrent: removeCurrent,
        );
      }
      _invalidatedWhileLoadingTrackId = null;
      if (_playAfterLoadSerial == intent.serial) {
        _playAfterLoadSerial = null;
        if (pauseAfterPlay) {
          // Explicit play overrode a consumed pause arm after the
          // gateway was already paused: start it again.
          pauseAfterPlay = false;
          try {
            await _audioGateway.play(intent.requestId, candidate.snapshot.version);
          } catch (_) {
            pauseAfterPlay = true;
            _needsAudioLoad = true;
          }
          continue;
        }
      }
      if (_pendingSeekMs != null && _isLatest(intent)) {
        final pendingSeekMs = _pendingSeekMs!;
        _pendingSeekMs = null;
        try {
          await _audioGateway.seek(intent.requestId, candidate.snapshot.version, pendingSeekMs);
          positionMs = pendingSeekMs;
        } catch (_) {
          // Keep the current position; playback itself is unaffected.
        }
        continue;
      }
      if (_pauseAfterLoadSerial == intent.serial && _isLatest(intent)) {
        // Pause armed during the gateway-play window (tonearm
        // drag-out landing here): silence and commit paused, never
        // audible. Loop afterwards: a seek during the pause window
        // still applies before the paused commit.
        _pauseAfterLoadSerial = null;
        _pauseConsumedSerial = intent.serial;
        pauseAfterPlay = true;
        try {
          await _audioGateway.pause(intent.requestId, candidate.snapshot.version);
        } catch (_) {
          // Commit paused regardless; resume reloads if needed.
          _needsAudioLoad = true;
        }
        if (!_isLatest(intent)) {
          _clearLoading(intent);
          await _discardAndRetag(intent.requestId);
          return _snapshot;
        }
        continue;
      }
      break;
    }
    if (pauseAfterPlay && _isLatest(intent)) {
      _rebaseCandidate(candidate, baseVersion);
      return _commitPaused(intent, candidate, entry, positionMs, durationMs);
    }
    _pendingSeekMs = null;
    _optimisticSeekActive = false;
    _clearLoading(intent);
    if (!_isLatest(intent)) {
      await _discardAndRetag(intent.requestId);
      return _snapshot;
    }
    _rebaseCandidate(candidate, baseVersion);
    _queue = candidate;
    _activeRequestId = intent.requestId;
    _naturalAttempted.clear();
    _manualSkipAttempted.clear();
    _mark(entry.track.id, false);
    // Only a successful start clears the need to (re)load the source.
    _needsAudioLoad = false;
    _completedWhileLoading = false;
    history?.beginTrack(entryId: entry.entryId, trackId: entry.track.id);
    _emit(
      _snapshot.copyWith(
        requestId: intent.requestId,
        currentTrackId: entry.track.id,
        currentEntryId: entry.entryId,
        status: PlaybackStatus.playing,
        positionMs: positionMs,
        durationMs: durationMs,
        queueVersion: candidate.snapshot.version,
        mode: candidate.snapshot.mode,
        error: null,
        displayTrack: null,
      ),
    );
    return _snapshot;
  }

  /// Unified outcome for a load whose incoming source was invalidated
  /// mid-flight: discard whatever remains, then report decode_failed
  /// (never restored-paused) and require a reload on toggle, unless a
  /// newer intent took over during the discard.
  Future<PlaybackSnapshot> _failInvalidatedLoad(
    _Intent intent,
    QueueEngine candidate,
    QueueEntry entry,
    int baseVersion, {
    required bool naturalEnd,
    int manualSkipDirection = 0,
    bool removeCurrent = false,
  }) async {
    final discardOutcome = await _discardAndRetag(intent.requestId);
    if (!_isLatest(intent)) {
      _needsAudioLoad = _snapshot.currentTrackId != null;
      return _snapshot;
    }
    if (removeCurrent) {
      return _commitRemoveFailure(intent, candidate, entry, baseVersion);
    }
    if (manualSkipDirection != 0) {
      return _handleManualNavigationFailure(
        intent,
        entry,
        restoredByGateway: discardOutcome == _DiscardOutcome.restored,
      );
    }
    if (naturalEnd) {
      return _commitNaturalFailure(intent, candidate, entry, baseVersion);
    }
    _needsAudioLoad = _snapshot.currentTrackId != null;
    _pendingSeekMs = null;
    _optimisticSeekActive = false;
    _emit(
      _snapshot.copyWith(
        positionMs: _outgoingPositionMs,
        requestId: _activeRequestId,
        status: PlaybackStatus.error,
        queueVersion: _queue.snapshot.version,
        mode: _queue.snapshot.mode,
        displayTrack: null,
        error: 'decode_failed',
      ),
    );
    return _snapshot;
  }

  /// The incoming entry was removed while loading: the load is
  /// superseded, the live queue (without the removed entry) stays
  /// authoritative, and the outgoing track reports paused/blocked
  /// with its live entry id instead of the removed highlight.
  PlaybackSnapshot _finishRemovedLoading(_Intent intent, {bool restoreFailed = false}) {
    final current = _queue.current;
    _needsAudioLoad = restoreFailed && current != null;
    _completedWhileLoading = false;
    // A seek aimed at the removed incoming track must not leak into
    // the outgoing track's resume position.
    _pendingSeekMs = null;
    _optimisticSeekActive = false;
    _emit(
      _snapshot.copyWith(
        requestId: _activeRequestId,
        currentTrackId: current?.track.id,
        currentEntryId: current?.entryId,
        positionMs: _outgoingPositionMs,
        status: restoreFailed
            ? PlaybackStatus.error
            : _blockedByInterruption(intent)
            ? _interruptionStatus()
            : PlaybackStatus.paused,
        queueVersion: _queue.snapshot.version,
        mode: _queue.snapshot.mode,
        displayTrack: null,
        error: restoreFailed ? 'decode_failed' : null,
      ),
    );
    return _snapshot;
  }

  /// Removing the current entry: the successor load/start failed.
  /// Commit the candidate queue with the successor as current in
  /// error state (retry reloads it); the deleted entry must never
  /// be restored as current by the generic failure path.
  PlaybackSnapshot _commitRemoveFailure(
    _Intent intent,
    QueueEngine candidate,
    QueueEntry entry,
    int baseVersion,
  ) {
    _rebaseCandidate(candidate, baseVersion);
    _queue = candidate;
    _activeRequestId = intent.requestId;
    _needsAudioLoad = true;
    _pendingSeekMs = null;
    _optimisticSeekActive = false;
    _completedWhileLoading = false;
    _emit(
      _snapshot.copyWith(
        requestId: intent.requestId,
        currentTrackId: entry.track.id,
        currentEntryId: entry.entryId,
        status: PlaybackStatus.error,
        positionMs: 0,
        durationMs: entry.track.durationMs ?? 0,
        queueVersion: candidate.snapshot.version,
        mode: candidate.snapshot.mode,
        displayTrack: null,
        error: 'decode_failed',
      ),
    );
    return _snapshot;
  }

  /// Commit a loaded track paused (explicit pause during loading, or
  /// removing the current entry while paused): source stays loaded so
  /// resume does not reload, and nothing sounds.
  PlaybackSnapshot _commitPaused(
    _Intent intent,
    QueueEngine candidate,
    QueueEntry entry,
    int positionMs,
    int durationMs,
  ) {
    _invalidatedWhileLoadingTrackId = null;
    _pendingSeekMs = null;
    _optimisticSeekActive = false;
    _clearLoading(intent);
    _queue = candidate;
    _activeRequestId = intent.requestId;
    _manualSkipAttempted.clear();
    _needsAudioLoad = false;
    _completedWhileLoading = false;
    // A paused commit is still a new playback entry: resume must
    // count listening from here, not keep the previous track's
    // history session.
    history?.beginTrack(entryId: entry.entryId, trackId: entry.track.id);
    _emit(
      _snapshot.copyWith(
        requestId: intent.requestId,
        currentTrackId: entry.track.id,
        currentEntryId: entry.entryId,
        status: PlaybackStatus.paused,
        positionMs: positionMs,
        durationMs: durationMs,
        queueVersion: candidate.snapshot.version,
        mode: candidate.snapshot.mode,
        error: null,
        displayTrack: null,
      ),
    );
    return _snapshot;
  }

  PlaybackSnapshot _commitBlocked(
    _Intent intent,
    QueueEngine candidate,
    QueueEntry entry,
    int positionMs,
    int durationMs, {
    bool resumeOnFocusGain = true,
  }) {
    _invalidatedWhileLoadingTrackId = null;
    _pendingSeekMs = null;
    _optimisticSeekActive = false;
    _clearLoading(intent);
    _queue = candidate;
    _activeRequestId = intent.requestId;
    // Playback never started, so the source still needs loading on resume.
    _needsAudioLoad = true;
    history?.beginTrack(entryId: entry.entryId, trackId: entry.track.id);
    // Assign, never only set: a residue flag from before this intent
    // must not survive a blocked commit that should not auto-resume.
    _resumeOnFocusGain = resumeOnFocusGain && _focusLostOrder > intent.order;
    _emit(
      _snapshot.copyWith(
        requestId: intent.requestId,
        currentTrackId: entry.track.id,
        currentEntryId: entry.entryId,
        status: _interruptionStatus(),
        positionMs: positionMs,
        durationMs: durationMs,
        queueVersion: candidate.snapshot.version,
        mode: candidate.snapshot.mode,
        error: null,
        displayTrack: null,
      ),
    );
    return _snapshot;
  }

  Future<PlaybackSnapshot> _commitNaturalFailure(
    _Intent intent,
    QueueEngine candidate,
    QueueEntry entry,
    int baseVersion,
  ) async {
    _rebaseCandidate(candidate, baseVersion);
    _queue = candidate;
    _needsAudioLoad = false;
    _pendingSeekMs = null;
    _optimisticSeekActive = false;
    _completedWhileLoading = false;
    final pauseArmed = _pauseAfterLoadSerial == intent.serial;
    // The failed track never played: keep the restored outgoing track's
    // identity/status (no error flash, no pause) and skip straight to the
    // next playable entry regardless of skipErrors.
    return next(_internalRequest('natural-failure'), naturalEnd: true, pauseAfterLoad: pauseArmed);
  }

  /// Manual next/previous onto an unplayable track pauses playback, keeps
  /// the unplayable track on screen and shows a toast regardless of skipErrors.
  /// Only a double failure (previous source also unrestorable) reports an error.
  Future<PlaybackSnapshot> _handleManualNavigationFailure(
    _Intent intent,
    QueueEntry entry, {
    required bool restoredByGateway,
  }) async {
    _manualSkipAttempted.add(entry.track.id);
    final restoredPrevious =
        restoredByGateway &&
        _snapshot.currentTrackId != null &&
        _snapshot.currentTrackId != entry.track.id;
    _pendingSeekMs = null;
    _optimisticSeekActive = false;
    _completedWhileLoading = false;
    if (!restoredPrevious) {
      _needsAudioLoad = _snapshot.currentTrackId != null;
      _emit(
        _snapshot.copyWith(
          positionMs: _snapshot.currentTrackId == null ? 0 : _outgoingPositionMs,
          requestId: _activeRequestId,
          status: PlaybackStatus.error,
          queueVersion: _queue.snapshot.version,
          mode: _queue.snapshot.mode,
          displayTrack: null,
          error: 'decode_failed',
        ),
      );
      return _snapshot;
    }

    _needsAudioLoad = false;
    _resumeOnFocusGain = false;
    try {
      await _audioGateway.pause(_activeRequestId, _queue.snapshot.version, immediate: true);
    } catch (_) {
      // Gateway already paused the restored outgoing source on load failure.
    }
    if (!_isLatest(intent)) return _snapshot;
    _emit(
      _snapshot.copyWith(
        displayTrack: entry.track,
        positionMs: _outgoingPositionMs,
        requestId: _activeRequestId,
        status: PlaybackStatus.paused,
        queueVersion: _queue.snapshot.version,
        mode: _queue.snapshot.mode,
        error: null,
        notice: 'manual_track_unplayable_paused',
        noticeSerial: ++_noticeSerial,
      ),
    );
    return _snapshot;
  }

  Future<PlaybackSnapshot> _restart(_Intent intent) async {
    final current = _queue.current;
    if (current == null) return _snapshot;
    if (_needsAudioLoad) {
      return _loadCandidate(intent, QueueEngine.fromSnapshot(_queue.snapshot), current, 0);
    }
    if (_blockedByInterruption(intent)) {
      _emit(_snapshot.copyWith(status: _interruptionStatus()));
      return _snapshot;
    }
    final previousActive = _activeRequestId;
    _activeRequestId = intent.requestId;
    try {
      await _audioGateway.seek(intent.requestId, _snapshot.queueVersion, 0);
      await _audioGateway.play(intent.requestId, _snapshot.queueVersion);
    } catch (_) {
      await _rollbackActive(intent.requestId, previousActive);
      if (_isLatest(intent)) {
        _emit(
          _snapshot.copyWith(
            requestId: _activeRequestId,
            status: _blockedByInterruption(intent) ? _interruptionStatus() : PlaybackStatus.paused,
            error: _blockedByInterruption(intent) ? null : 'decode_failed',
          ),
        );
      }
      return _snapshot;
    }
    if (!_isLatest(intent)) return _snapshot;
    history?.beginTrack(entryId: current.entryId, trackId: current.track.id);
    _emit(
      _snapshot.copyWith(
        requestId: intent.requestId,
        status: PlaybackStatus.playing,
        positionMs: 0,
        error: null,
      ),
    );
    return _snapshot;
  }

  /// Source resolution failed before any load: the current track, its
  /// request id and its event stream are left exactly as they were.
  PlaybackSnapshot _failSource(_Intent intent) {
    if (_isLatest(intent)) {
      _emit(
        _snapshot.copyWith(
          requestId: _activeRequestId,
          status: _snapshot.currentTrackId == null
              ? PlaybackStatus.error
              : _snapshot.status == PlaybackStatus.loading
              ? _statusBeforeLoading
              : _snapshot.status,
          error: 'source_offline',
        ),
        persist: false,
      );
    }
    return _snapshot;
  }

  _Intent _beginIntent(
    String requestId, {
    bool explicit = true,
    bool fromTransport = false,
    bool keepTransportDesired = false,
  }) {
    if (_snapshot.displayTrack != null) {
      _snapshot = _snapshot.copyWith(displayTrack: null);
    }
    // A new intent supersedes any in-flight seek emit (jump/remove/
    // next/play/pause must not let an old seek overwrite the new
    // state) and any pause-after-load armed for the superseded load.
    _seekSerial += 1;
    _pauseAfterLoadSerial = null;
    _playAfterLoadSerial = null;
    _pendingSeekMs = null;
    if (_optimisticSeekActive) {
      // The snapshot position is an optimistic target aimed at the
      // superseded incoming track; the outgoing track keeps its own
      // position in the next emit/persist instead of the target.
      _optimisticSeekActive = false;
      _snapshot = _snapshot.copyWith(positionMs: _outgoingPositionMs);
    }
    if (explicit && !fromTransport) {
      // Queued transport actions no longer describe this track.
      _transportEpoch += 1;
      // Removal keeps the desire: it decides successor autoplay, and
      // the queued transport action itself is epoch-skipped.
      if (!keepTransportDesired) _transportDesiredPlaying = null;
    }
    final intent = _Intent(++_intentSerial, requestId, ++_orderSerial, explicit: explicit);
    if (explicit) {
      _lastExplicitOrder = intent.order;
      _resumeOnFocusGain = false;
    }
    return intent;
  }

  bool _isLatest(_Intent intent) => !_disposed && intent.serial == _intentSerial;

  void _clearLoading(_Intent intent) {
    if (_loadingIntentSerial != intent.serial || _loadingRequestId != intent.requestId) {
      return;
    }
    _loadingIntentSerial = null;
    _loadingRequestId = null;
    _loadingTrackId = null;
    _loadingEntryId = null;
    if (_loadingEntryRemovedSerial == intent.serial) {
      _loadingEntryRemovedSerial = null;
    }
  }

  bool _blockedByInterruption(_Intent intent) {
    bool lostAfter(int lostOrder) =>
        lostOrder > intent.order || (!intent.explicit && lostOrder > _lastExplicitOrder);
    return lostAfter(_deviceLostOrder) || lostAfter(_focusLostOrder);
  }

  PlaybackStatus _interruptionStatus() =>
      _deviceLostOrder > _focusLostOrder ? PlaybackStatus.deviceLost : PlaybackStatus.paused;

  Future<void> _rollbackActive(String requestId, String previousActive) async {
    if (_activeRequestId != requestId) return;
    _activeRequestId = previousActive;
    try {
      await _audioGateway.retag(previousActive, _snapshot.queueVersion);
    } catch (_) {
      // Best effort: the snapshot already reports the failure.
    }
  }

  Future<_DiscardOutcome> _discardAndRetag(String requestId) async {
    try {
      final result = await _audioGateway.discard(requestId);
      // Only a discard that actually restored/cleared may retag the
      // active request; a superseded discard retagging would rewrite
      // the newer owner's event tags back to the old request.
      if (result != PlaybackDiscardResult.superseded) {
        try {
          await _audioGateway.retag(_activeRequestId, _snapshot.queueVersion);
        } catch (_) {
          // Retagging is best-effort; the discard outcome stands.
        }
      }
      return switch (result) {
        PlaybackDiscardResult.restored => _DiscardOutcome.restored,
        PlaybackDiscardResult.cleared => _DiscardOutcome.cleared,
        PlaybackDiscardResult.superseded => _DiscardOutcome.superseded,
      };
    } on PlaybackSourceInvalidatedException {
      // Double failure: the previous source could not be put back and
      // the wrong source was invalidated. Distinct from superseded,
      // where a newer load owns the player.
      return _DiscardOutcome.restoreFailed;
    } catch (_) {
      // A newer intent owns the player; discarding must not fail it.
      return _DiscardOutcome.superseded;
    }
  }

  String _internalRequest(String prefix) => '$prefix-${++_internalRequestSerial}';

  void _onAudioEvent(PlaybackAudioEvent event) {
    if (_disposed) return;
    // Device/focus events are global, not per-track: they must be heard
    // even mid track-change, when tags still describe the outgoing track,
    // or a headphone unplug during loading would be dropped and the new
    // track would start on the loudspeaker.
    switch (event.type) {
      case PlaybackAudioEventType.deviceLost:
        _deviceLostOrder = ++_orderSerial;
        _resumeOnFocusGain = false;
        unawaited(_pauseForInterruption(PlaybackStatus.deviceLost));
        return;
      case PlaybackAudioEventType.focusLost:
        _focusLostOrder = ++_orderSerial;
        _resumeOnFocusGain = _snapshot.status == PlaybackStatus.playing;
        unawaited(_pauseForInterruption(PlaybackStatus.paused));
        return;
      case PlaybackAudioEventType.focusRegained:
        _focusLostOrder = 0;
        if (_resumeOnFocusGain) {
          _resumeOnFocusGain = false;
          unawaited(_resumeAfterInterruption());
        }
        return;
      case PlaybackAudioEventType.duckStart:
      case PlaybackAudioEventType.duckEnd:
        // Ducking only lowers volume in the gateway; playback continues.
        return;
      default:
        break;
    }
    // Source invalidation is not silent: the gateway cleared the
    // expected source (wrong source may still be on the player), so
    // surface error/decode_failed and require a reload on toggle,
    // even when the event's request tag predates a concurrent
    // play/pause retag. A stale invalidation for a track that is no
    // longer current is dropped by the track check.
    if (event.type == PlaybackAudioEventType.failure &&
        event.error is PlaybackSourceInvalidatedException &&
        _loadingIntentSerial != null &&
        _loadingIntentSerial == _intentSerial &&
        (event.trackId == _loadingTrackId || event.trackId == _snapshot.currentTrackId)) {
      // Mid-load (including the commit window): only mark it. The
      // load result emits the unified outcome, so a successful load
      // does not flash an error and a failed one is not lost.
      // Repeated invalidations just re-mark the same flag.
      _invalidatedWhileLoadingTrackId = event.trackId;
      _needsAudioLoad = true;
      return;
    }
    if (event.type == PlaybackAudioEventType.failure &&
        event.error is! PlaybackSourceInvalidatedException &&
        _loadingIntentSerial != null &&
        _loadingIntentSerial == _intentSerial &&
        event.trackId == _loadingTrackId) {
      // During load/play the gateway may retag the player to the new
      // request while the snapshot still shows the outgoing track and
      // _activeRequestId. Remember the incoming source failure so the
      // load outcome cannot commit playing on a failed source.
      _failureWhileLoadingTrackId = event.trackId;
      return;
    }
    if (event.type == PlaybackAudioEventType.failure &&
        event.error is PlaybackSourceInvalidatedException &&
        event.trackId == _snapshot.currentTrackId &&
        _snapshot.currentTrackId != null) {
      _needsAudioLoad = true;
      _emit(
        _snapshot.copyWith(
          requestId: _activeRequestId,
          status: PlaybackStatus.error,
          error: 'decode_failed',
        ),
      );
      return;
    }
    if (event.type == PlaybackAudioEventType.duration) {
      if (event.durationMs <= 0) return;
      if (_loadingTrackId != null && event.trackId == _loadingTrackId) {
        _durationWhileLoadingMs = event.durationMs;
      }
    }
    final queueVersion = _queue.snapshot.version;
    if (event.requestId != _activeRequestId ||
        event.trackId != _snapshot.currentTrackId ||
        event.queueVersion >
            (_snapshot.queueVersion > queueVersion ? _snapshot.queueVersion : queueVersion)) {
      return;
    }
    switch (event.type) {
      case PlaybackAudioEventType.position:
        if (_loadingIntentSerial != null && _loadingIntentSerial == _intentSerial) {
          return;
        }
        history?.onPosition(
          positionMs: event.positionMs,
          playing: _snapshot.status == PlaybackStatus.playing,
          durationMs: _snapshot.durationMs,
        );
        final shouldPersist = (event.positionMs - _lastPersistedPositionMs).abs() >= 5000;
        _emit(_snapshot.copyWith(positionMs: event.positionMs), persist: shouldPersist);
      case PlaybackAudioEventType.duration:
        _emit(_snapshot.copyWith(durationMs: event.durationMs), persist: false);
      case PlaybackAudioEventType.playing:
        if (_snapshot.status != PlaybackStatus.loading &&
            _snapshot.status != PlaybackStatus.deviceLost &&
            _snapshot.status != PlaybackStatus.error) {
          _emit(_snapshot.copyWith(status: PlaybackStatus.playing), persist: false);
        }
      case PlaybackAudioEventType.paused:
        if (_snapshot.status != PlaybackStatus.deviceLost &&
            _snapshot.status != PlaybackStatus.loading &&
            _snapshot.status != PlaybackStatus.error) {
          _emit(_snapshot.copyWith(status: PlaybackStatus.paused), persist: false);
        }
      case PlaybackAudioEventType.completed:
        history?.onCompleted(durationMs: _snapshot.durationMs);
        if (_loadingIntentSerial != null && _loadingIntentSerial == _intentSerial) {
          // The outgoing track ended while its replacement loads. The
          // replacement wins; if it fails, this completion still advances.
          _completedWhileLoading = true;
          return;
        }
        unawaited(next(_internalRequest('completed'), naturalEnd: true));
      case PlaybackAudioEventType.failure:
        if (_loadingIntentSerial == null || _loadingIntentSerial != _intentSerial) {
          final id = _snapshot.currentTrackId;
          final wasPlaying = _snapshot.status == PlaybackStatus.playing;
          if (id != null) _mark(id, true);
          if (wasPlaying) {
            unawaited(next(_internalRequest('decode-error'), naturalEnd: true));
          } else {
            _needsAudioLoad = true;
            _emit(_snapshot.copyWith(status: PlaybackStatus.error, error: 'decode_failed'));
          }
        }
      case PlaybackAudioEventType.deviceLost:
      case PlaybackAudioEventType.focusLost:
      case PlaybackAudioEventType.focusRegained:
      case PlaybackAudioEventType.duckStart:
      case PlaybackAudioEventType.duckEnd:
        break;
    }
  }

  Future<void> _pauseForInterruption(PlaybackStatus status) async {
    final intentSerialAtStart = _intentSerial;
    try {
      await _audioGateway.pause(_activeRequestId, _snapshot.queueVersion, immediate: true);
    } catch (_) {
      // The gateway already stopped output for device loss; reporting the
      // interruption state matters more than the pause acknowledgement.
    }
    if (_disposed || _intentSerial != intentSerialAtStart) return;
    if (_loadingIntentSerial != null && _loadingIntentSerial == _intentSerial) return;
    _emit(_snapshot.copyWith(requestId: _activeRequestId, status: status));
  }

  Future<void> _resumeAfterInterruption() async {
    if ((_loadingIntentSerial != null && _loadingIntentSerial == _intentSerial) ||
        _snapshot.status != PlaybackStatus.paused) {
      return;
    }
    if (_deviceLostOrder > _lastExplicitOrder) {
      _emit(_snapshot.copyWith(status: PlaybackStatus.deviceLost));
      return;
    }
    final intentSerialAtStart = _intentSerial;
    try {
      await _audioGateway.play(_activeRequestId, _snapshot.queueVersion);
    } catch (_) {
      if (!_disposed && _intentSerial == intentSerialAtStart) {
        _emit(_snapshot.copyWith(status: PlaybackStatus.paused, error: 'decode_failed'));
      }
      return;
    }
    if (_disposed || _intentSerial != intentSerialAtStart) return;
    _needsAudioLoad = false;
    _emit(_snapshot.copyWith(status: PlaybackStatus.playing, error: null));
  }

  void _emit(PlaybackSnapshot value, {bool persist = true}) {
    _snapshot = value;
    if (value.status == PlaybackStatus.playing) {
      if (_audioGateway case final SongTransitionGateway gateway) {
        gateway.previewNext(_queue.previewPlayable(_failed)?.track);
      }
    }
    if (persist) _lastPersistedPositionMs = value.positionMs;
    if (!_snapshots.isClosed) _snapshots.add(value);
    mediaControlBridge?.publish(value, _queue.snapshot);
    if (persist) {
      final queue = _queue.snapshot;
      _writeQueue = _writeQueue.then((_) async {
        try {
          await _snapshotRepository.save(value, queue);
        } catch (error) {
          _persistenceError = error;
        }
      });
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    mediaControlBridge?.detach();
    await _eventSubscription.cancel();
    _writeQueue = _writeQueue.then((_) async {
      try {
        await _snapshotRepository.save(
          _snapshot.copyWith(status: PlaybackStatus.paused),
          _queue.snapshot,
        );
      } catch (error) {
        _persistenceError = error;
      }
    });
    await _writeQueue;
    await _audioGateway.dispose();
    await _snapshots.close();
  }
}
