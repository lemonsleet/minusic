import 'dart:async';

import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/domain/playback_audio_gateway.dart';
import 'package:minusic/features/player/domain/playback_engine.dart';
import 'package:minusic/features/player/domain/play_history_tracker.dart';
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

class PlaybackController implements PlaybackEngine {
  PlaybackController({
    required this._trackResolver,
    required this._audioGateway,
    required this._snapshotRepository,
    required this._notificationPermission,
    this.history,
  }) {
    _eventSubscription = _audioGateway.events.listen(_onAudioEvent);
  }

  final PlaybackTrackResolver _trackResolver;
  final PlaybackAudioGateway _audioGateway;
  final PlaybackSnapshotRepository _snapshotRepository;
  final PlaybackNotificationPermission _notificationPermission;

  /// Optional recent-play tracker (docs/arch/DATA.md play_history rules).
  final PlayHistoryTracker? history;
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
  // Track whose source was invalidated while the latest load is in
  // flight. Only marked here; the load result emits the unified
  // outcome (success commits, failure reports decode_failed).
  String? _invalidatedWhileLoadingTrackId;
  int? _pendingSeekMs;
  var _completedWhileLoading = false;
  var _statusBeforeLoading = PlaybackStatus.paused;
  var _seekSerial = 0;
  var _modeSerial = 0;
  var _internalRequestSerial = 0;
  var _needsAudioLoad = false;
  var _resumeOnFocusGain = false;
  var _disposed = false;
  var _lastPersistedPositionMs = 0;
  Future<void> _writeQueue = Future.value();
  Future<void> _queueEditChain = Future.value();
  Object? _persistenceError;
  final _naturalAttempted = <String>{};

  /// PAGE-PLAYBACK 自动跳过错误音乐 (default on): when off, a natural-end
  /// load failure stops on the failed track instead of advancing.
  var skipErrors = true;

  @override
  PlaybackSnapshot get snapshot => _snapshot;

  @override
  Track? get currentTrack => _queue.current?.track;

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
      positionMs: positionMs,
      error: null,
    );
    _emit(_snapshot);
    if (current == null) return;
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
  Future<PlaybackSnapshot> togglePlayPause(String requestId) async {
    final current = _queue.current;
    if (current == null) return _snapshot;
    final intent = _beginIntent(requestId);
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
  Future<PlaybackSnapshot> next(String requestId, {bool naturalEnd = false}) async {
    final intent = _beginIntent(requestId, explicit: !naturalEnd);
    if (naturalEnd) {
      final current = _queue.current;
      if (current != null) _naturalAttempted.add(current.entryId);
    } else {
      _naturalAttempted.clear();
    }
    final candidate = QueueEngine.fromSnapshot(_queue.snapshot);
    final navigation = candidate.next(naturalEnd: naturalEnd);
    if (navigation == null) return _pauseCurrent(intent);
    if (navigation.restart) return _restart(intent);
    if (naturalEnd && _naturalAttempted.contains(navigation.entry.entryId)) {
      return _pauseCurrent(intent);
    }
    if (naturalEnd) _naturalAttempted.add(navigation.entry.entryId);
    return _loadCandidate(intent, candidate, navigation.entry, 0, naturalEnd: naturalEnd);
  }

  @override
  Future<PlaybackSnapshot> previous(String requestId) async {
    final intent = _beginIntent(requestId);
    _naturalAttempted.clear();
    final candidate = QueueEngine.fromSnapshot(_queue.snapshot);
    final navigation = candidate.previous(_snapshot.positionMs);
    if (navigation == null) return _snapshot;
    if (navigation.restart) return _restart(intent);
    return _loadCandidate(intent, candidate, navigation.entry, 0);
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
      _emit(_snapshot.copyWith(positionMs: targetMs), persist: false);
      return _snapshot;
    }
    if (_needsAudioLoad) {
      _emit(_snapshot.copyWith(positionMs: targetMs));
      return _snapshot;
    }
    final previousStatus = _snapshot.status;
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
    _queue.setMode(mode);
    await _audioGateway.retag(_activeRequestId, _queue.snapshot.version);
    if (serial != _modeSerial || _disposed) return _snapshot;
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
    final result = _queue.removeManual(entryId);
    if (result == null) return null;
    await _audioGateway.retag(_activeRequestId, result.queueVersion);
    _emit(_snapshot.copyWith(queueVersion: result.queueVersion));
    return result;
  });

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
    final result = playNext ? _queue.playNext(track) : _queue.appendQueue(track);
    await _audioGateway.retag(_activeRequestId, result.queueVersion);
    _emit(_snapshot.copyWith(queueVersion: result.queueVersion));
    return result;
  }

  Future<PlaybackSnapshot> _pauseCurrent(_Intent intent) async {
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
    _emit(_snapshot.copyWith(requestId: intent.requestId, status: PlaybackStatus.paused));
    return _snapshot;
  }

  Future<PlaybackSnapshot> _loadCandidate(
    _Intent intent,
    QueueEngine candidate,
    QueueEntry entry,
    int initialPositionMs, {
    bool naturalEnd = false,
  }) async {
    final baseVersion = _queue.snapshot.version;
    if (_snapshot.status != PlaybackStatus.loading) {
      _statusBeforeLoading = _snapshot.status;
    }
    _loadingIntentSerial = intent.serial;
    _loadingRequestId = intent.requestId;
    _loadingTrackId = entry.track.id;
    _invalidatedWhileLoadingTrackId = null;
    _pendingSeekMs = null;
    _completedWhileLoading = false;
    _emit(
      _snapshot.copyWith(requestId: intent.requestId, status: PlaybackStatus.loading, error: null),
      persist: false,
    );
    final int durationMs;
    try {
      durationMs = await _audioGateway.load(
        track: entry.track,
        requestId: intent.requestId,
        queueVersion: candidate.snapshot.version,
        initialPositionMs: initialPositionMs,
      );
    } catch (error) {
      final invalidatedWhileLoading = _invalidatedWhileLoadingTrackId != null;
      if (_loadingIntentSerial == intent.serial) {
        _invalidatedWhileLoadingTrackId = null;
      }
      _clearLoading(intent);
      if (!_isLatest(intent)) return _snapshot;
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
      _emit(
        _snapshot.copyWith(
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
    if (!_isLatest(intent)) {
      _clearLoading(intent);
      await _discardAndRetag(intent.requestId);
      return _snapshot;
    }
    if (_invalidatedWhileLoadingTrackId == entry.track.id) {
      // The incoming source was invalidated while loading; do not
      // start/commit it. The load result emits the unified error.
      _invalidatedWhileLoadingTrackId = null;
      _clearLoading(intent);
      return _failInvalidatedLoad(intent, candidate, entry, baseVersion, naturalEnd: naturalEnd);
    }
    // Invalidation of the outgoing source only: the new source is
    // valid, so committing it is the unified outcome, no error flash.
    _invalidatedWhileLoadingTrackId = null;
    if (_queue.snapshot.version != baseVersion) {
      candidate.rebasePendingFrom(_queue.snapshot);
    }
    var positionMs = initialPositionMs;
    final pendingSeekMs = _pendingSeekMs;
    _pendingSeekMs = null;
    if (pendingSeekMs != null) {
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
    if (_blockedByInterruption(intent)) {
      // Headphones were unplugged (or focus lost) while loading: commit
      // the new track paused instead of starting it on the loudspeaker.
      return _commitBlocked(intent, candidate, entry, positionMs, durationMs);
    }
    try {
      await _audioGateway.play(intent.requestId, candidate.snapshot.version);
    } catch (_) {
      _clearLoading(intent);
      if (!_isLatest(intent)) {
        await _discardAndRetag(intent.requestId);
        return _snapshot;
      }
      if (_blockedByInterruption(intent)) {
        return _commitBlocked(intent, candidate, entry, positionMs, durationMs);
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
      if (naturalEnd) {
        return _commitNaturalFailure(intent, candidate, entry, baseVersion);
      }
      final restored = discardOutcome == _DiscardOutcome.restored;
      final restoredPrevious =
          restored &&
          _snapshot.currentTrackId != null &&
          _snapshot.currentTrackId != entry.track.id;
      _needsAudioLoad = !restored && _snapshot.currentTrackId != null;
      _emit(
        _snapshot.copyWith(
          requestId: _activeRequestId,
          status: _snapshot.currentTrackId == null || !restored
              ? PlaybackStatus.error
              : PlaybackStatus.paused,
          queueVersion: _queue.snapshot.version,
          mode: _queue.snapshot.mode,
          error: restoredPrevious ? 'playback_failed_restored_paused' : 'decode_failed',
        ),
      );
      return _snapshot;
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
      return _failInvalidatedLoad(intent, candidate, entry, baseVersion, naturalEnd: naturalEnd);
    }
    _invalidatedWhileLoadingTrackId = null;
    _clearLoading(intent);
    if (!_isLatest(intent)) {
      await _discardAndRetag(intent.requestId);
      return _snapshot;
    }
    _queue = candidate;
    _activeRequestId = intent.requestId;
    // Only a successful start clears the need to (re)load the source.
    _needsAudioLoad = false;
    _completedWhileLoading = false;
    history?.beginTrack(entryId: entry.entryId, trackId: entry.track.id);
    _emit(
      _snapshot.copyWith(
        requestId: intent.requestId,
        currentTrackId: entry.track.id,
        status: PlaybackStatus.playing,
        positionMs: positionMs,
        durationMs: durationMs,
        queueVersion: candidate.snapshot.version,
        mode: candidate.snapshot.mode,
        error: null,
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
  }) async {
    await _discardAndRetag(intent.requestId);
    if (!_isLatest(intent)) {
      _needsAudioLoad = _snapshot.currentTrackId != null;
      return _snapshot;
    }
    if (naturalEnd) {
      return _commitNaturalFailure(intent, candidate, entry, baseVersion);
    }
    _needsAudioLoad = _snapshot.currentTrackId != null;
    _emit(
      _snapshot.copyWith(
        requestId: _activeRequestId,
        status: PlaybackStatus.error,
        queueVersion: _queue.snapshot.version,
        mode: _queue.snapshot.mode,
        error: 'decode_failed',
      ),
    );
    return _snapshot;
  }

  PlaybackSnapshot _commitBlocked(
    _Intent intent,
    QueueEngine candidate,
    QueueEntry entry,
    int positionMs,
    int durationMs,
  ) {
    _invalidatedWhileLoadingTrackId = null;
    _clearLoading(intent);
    _queue = candidate;
    _activeRequestId = intent.requestId;
    // Playback never started, so the source still needs loading on resume.
    _needsAudioLoad = true;
    if (_focusLostOrder > intent.order) _resumeOnFocusGain = true;
    _emit(
      _snapshot.copyWith(
        requestId: intent.requestId,
        currentTrackId: entry.track.id,
        status: _interruptionStatus(),
        positionMs: positionMs,
        durationMs: durationMs,
        queueVersion: candidate.snapshot.version,
        mode: candidate.snapshot.mode,
        error: null,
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
    if (_queue.snapshot.version != baseVersion) {
      candidate.rebasePendingFrom(_queue.snapshot);
    }
    _queue = candidate;
    _activeRequestId = intent.requestId;
    // The failed track has no usable source loaded; a retry must load.
    _needsAudioLoad = true;
    _emit(
      _snapshot.copyWith(
        requestId: intent.requestId,
        currentTrackId: entry.track.id,
        status: PlaybackStatus.error,
        queueVersion: candidate.snapshot.version,
        mode: candidate.snapshot.mode,
        error: 'decode_failed',
      ),
    );
    if (!skipErrors) return _snapshot;
    return next(_internalRequest('natural-failure'), naturalEnd: true);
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

  _Intent _beginIntent(String requestId, {bool explicit = true}) {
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
    final queueVersion = _queue.snapshot.version;
    if (event.requestId != _activeRequestId ||
        event.trackId != _snapshot.currentTrackId ||
        event.queueVersion >
            (_snapshot.queueVersion > queueVersion ? _snapshot.queueVersion : queueVersion)) {
      return;
    }
    switch (event.type) {
      case PlaybackAudioEventType.position:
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
            _snapshot.status != PlaybackStatus.deviceLost) {
          _emit(_snapshot.copyWith(status: PlaybackStatus.playing), persist: false);
        }
      case PlaybackAudioEventType.paused:
        if (_snapshot.status != PlaybackStatus.deviceLost &&
            _snapshot.status != PlaybackStatus.loading) {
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
          _needsAudioLoad = true;
          _emit(_snapshot.copyWith(status: PlaybackStatus.error, error: 'decode_failed'));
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
    if (persist) _lastPersistedPositionMs = value.positionMs;
    if (!_snapshots.isClosed) _snapshots.add(value);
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
