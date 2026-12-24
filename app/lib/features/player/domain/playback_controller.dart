import 'dart:async';

import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/domain/playback_audio_gateway.dart';
import 'package:minusic/features/player/domain/playback_engine.dart';
import 'package:minusic/features/player/domain/play_history_tracker.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/domain/queue_engine.dart';

class PlaybackController implements PlaybackEngine {
  PlaybackController({
    required PlaybackTrackResolver trackResolver,
    required PlaybackAudioGateway audioGateway,
    required PlaybackSnapshotRepository snapshotRepository,
    required PlaybackNotificationPermission notificationPermission,
    this.history,
  }) : _trackResolver = trackResolver,
       _audioGateway = audioGateway,
       _snapshotRepository = snapshotRepository,
       _notificationPermission = notificationPermission {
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
  var _internalRequestSerial = 0;
  var _needsAudioLoad = false;
  var _resumeOnFocusGain = false;
  var _disposed = false;
  var _lastPersistedPositionMs = 0;
  Future<void> _writeQueue = Future.value();
  Object? _persistenceError;
  final _naturalAttempted = <String>{};

  @override
  PlaybackSnapshot get snapshot => _snapshot;

  @override
  Track? get currentTrack => _queue.current?.track;

  Object? get persistenceError => _persistenceError;
  @override
  Stream<PlaybackSnapshot> watchSnapshot() => _snapshots.stream;

  Future<void> restore() async {
    final stored = await _snapshotRepository.read();
    if (stored == null || _disposed) return;
    _queue = QueueEngine.fromSnapshot(stored.queue);
    _snapshot = stored.snapshot.copyWith(status: PlaybackStatus.paused, requestId: '');
    _activeRequestId = '';
    _needsAudioLoad = _queue.current != null;
    _emit(_snapshot);
  }

  @override
  Future<PlaybackSnapshot> play(String requestId, String trackId, TrackQuery sourceQuery) async {
    _begin(requestId);
    _naturalAttempted.clear();
    _emit(_snapshot.copyWith(requestId: requestId, error: null), persist: false);
    final notificationGranted = await _notificationPermission.ensureForPlayback();
    final tracks = await _trackResolver.loadQueue(sourceQuery);
    if (!_isCurrent(requestId)) return _snapshot;
    _emit(_snapshot.copyWith(notificationDenied: !notificationGranted), persist: false);
    final candidate = QueueEngine.fromSnapshot(_queue.snapshot);
    try {
      candidate.replaceSource(tracks, trackId);
    } on ArgumentError {
      return _failLatest(requestId, 'source_offline');
    }
    return _loadCandidate(requestId, candidate, candidate.current!, 0);
  }

  @override
  Future<PlaybackSnapshot> playTracks(
    String requestId,
    List<Track> tracks,
    String trackId, {
    List<String>? entryIds,
    String? selectedEntryId,
  }) async {
    _begin(requestId);
    _naturalAttempted.clear();
    _emit(_snapshot.copyWith(requestId: requestId, error: null), persist: false);
    final notificationGranted = await _notificationPermission.ensureForPlayback();
    if (!_isCurrent(requestId)) return _snapshot;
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
      return _failLatest(requestId, 'source_offline');
    }
    return _loadCandidate(requestId, candidate, candidate.current!, 0);
  }

  @override
  Future<PlaybackSnapshot> togglePlayPause(String requestId) async {
    final current = _queue.current;
    if (current == null) return _snapshot;
    _begin(requestId);
    _naturalAttempted.clear();
    if (_snapshot.status == PlaybackStatus.playing) {
      await _audioGateway.pause(requestId, _snapshot.queueVersion);
      if (!_isCurrent(requestId)) return _snapshot;
      _resumeOnFocusGain = false;
      _emit(_snapshot.copyWith(requestId: requestId, status: PlaybackStatus.paused));
      return _snapshot;
    }
    final granted = await _notificationPermission.ensureForPlayback();
    if (!_isCurrent(requestId)) return _snapshot;
    _emit(_snapshot.copyWith(notificationDenied: !granted), persist: false);
    if (_needsAudioLoad) {
      _needsAudioLoad = false;
      return _loadCandidate(
        requestId,
        QueueEngine.fromSnapshot(_queue.snapshot),
        current,
        _snapshot.positionMs,
      );
    }
    await _audioGateway.play(requestId, _snapshot.queueVersion);
    if (!_isCurrent(requestId)) return _snapshot;
    _emit(_snapshot.copyWith(requestId: requestId, status: PlaybackStatus.playing, error: null));
    return _snapshot;
  }

  @override
  Future<PlaybackSnapshot> next(String requestId, {bool naturalEnd = false}) async {
    _begin(requestId);
    if (naturalEnd) {
      final current = _queue.current;
      if (current != null) _naturalAttempted.add(current.entryId);
    } else {
      _naturalAttempted.clear();
    }
    final candidate = QueueEngine.fromSnapshot(_queue.snapshot);
    final navigation = candidate.next(naturalEnd: naturalEnd);
    if (navigation == null) {
      await _audioGateway.pause(requestId, _snapshot.queueVersion);
      if (!_isCurrent(requestId)) return _snapshot;
      _emit(_snapshot.copyWith(requestId: requestId, status: PlaybackStatus.paused));
      return _snapshot;
    }
    if (navigation.restart) return _restart(requestId);
    if (naturalEnd) {
      if (_naturalAttempted.contains(navigation.entry.entryId)) {
        await _audioGateway.pause(requestId, _snapshot.queueVersion);
        if (!_isCurrent(requestId)) return _snapshot;
        _emit(_snapshot.copyWith(requestId: requestId, status: PlaybackStatus.paused));
        return _snapshot;
      }
      _naturalAttempted.add(navigation.entry.entryId);
    }
    return _loadCandidate(requestId, candidate, navigation.entry, 0, naturalEnd: naturalEnd);
  }

  @override
  Future<PlaybackSnapshot> previous(String requestId) async {
    _begin(requestId);
    _naturalAttempted.clear();
    final candidate = QueueEngine.fromSnapshot(_queue.snapshot);
    final navigation = candidate.previous(_snapshot.positionMs);
    if (navigation == null) return _snapshot;
    if (navigation.restart) return _restart(requestId);
    return _loadCandidate(requestId, candidate, navigation.entry, 0);
  }

  @override
  Future<PlaybackSnapshot> seek(String requestId, int positionMs) async {
    if (_queue.current == null) return _snapshot;
    _begin(requestId);
    final previousStatus = _snapshot.status;
    _emit(_snapshot.copyWith(requestId: requestId, status: PlaybackStatus.seeking), persist: false);
    try {
      await _audioGateway.seek(requestId, _snapshot.queueVersion, positionMs);
    } catch (_) {
      if (_isCurrent(requestId)) {
        _emit(_snapshot.copyWith(requestId: requestId, status: previousStatus));
      }
      return _snapshot;
    }
    if (!_isCurrent(requestId)) return _snapshot;
    _emit(
      _snapshot.copyWith(
        requestId: requestId,
        status: previousStatus == PlaybackStatus.playing
            ? PlaybackStatus.playing
            : PlaybackStatus.paused,
        positionMs: positionMs,
      ),
    );
    return _snapshot;
  }

  @override
  Future<PlaybackSnapshot> setMode(String requestId, PlaybackMode mode) async {
    _begin(requestId);
    _queue.setMode(mode);
    await _audioGateway.retag(requestId, _queue.snapshot.version);
    if (!_isCurrent(requestId)) return _snapshot;
    _emit(
      _snapshot.copyWith(requestId: requestId, mode: mode, queueVersion: _queue.snapshot.version),
    );
    return _snapshot;
  }

  @override
  Future<PlaybackSnapshot> retryCurrent(String requestId) async {
    final entry = _queue.current;
    if (entry == null) return _snapshot;
    _begin(requestId);
    return _loadCandidate(
      requestId,
      QueueEngine.fromSnapshot(_queue.snapshot),
      entry,
      _snapshot.positionMs,
    );
  }

  @override
  Future<QueueEditResult> queueNext(String trackId) => _editQueue(trackId, playNext: true);

  @override
  Future<QueueEditResult> appendQueue(String trackId) => _editQueue(trackId, playNext: false);

  @override
  Future<QueueEditResult?> undoQueueEdit(String entryId) async {
    final result = _queue.removeManual(entryId);
    if (result == null) return null;
    await _audioGateway.retag(_activeRequestId, result.queueVersion);
    _emit(_snapshot.copyWith(queueVersion: result.queueVersion));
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

  Future<PlaybackSnapshot> _loadCandidate(
    String requestId,
    QueueEngine candidate,
    QueueEntry entry,
    int initialPositionMs, {
    bool naturalEnd = false,
  }) async {
    final previousStatus = _snapshot.status == PlaybackStatus.loading
        ? PlaybackStatus.paused
        : _snapshot.status;
    final baseVersion = _queue.snapshot.version;
    _emit(
      _snapshot.copyWith(requestId: requestId, status: PlaybackStatus.loading, error: null),
      persist: false,
    );
    try {
      final durationMs = await _audioGateway.load(
        track: entry.track,
        requestId: requestId,
        queueVersion: candidate.snapshot.version,
        initialPositionMs: initialPositionMs,
      );
      if (!_isCurrent(requestId)) {
        await _audioGateway.discard(requestId);
        return _snapshot;
      }
      if (_queue.snapshot.version != baseVersion) {
        candidate.rebasePendingFrom(_queue.snapshot);
      }
      _queue = candidate;
      _needsAudioLoad = false;
      history?.beginTrack(entryId: entry.entryId, trackId: entry.track.id);
      _emit(
        _snapshot.copyWith(
          requestId: requestId,
          currentTrackId: entry.track.id,
          status: PlaybackStatus.paused,
          positionMs: initialPositionMs,
          durationMs: durationMs,
          queueVersion: candidate.snapshot.version,
          mode: candidate.snapshot.mode,
          error: null,
        ),
        persist: false,
      );
      await _audioGateway.play(requestId, candidate.snapshot.version);
      if (!_isCurrent(requestId)) return _snapshot;
      _emit(_snapshot.copyWith(status: PlaybackStatus.playing));
    } catch (_) {
      if (_isCurrent(requestId)) {
        if (naturalEnd) {
          if (_queue.snapshot.version != baseVersion) {
            candidate.rebasePendingFrom(_queue.snapshot);
          }
          _queue = candidate;
          _emit(
            _snapshot.copyWith(
              currentTrackId: entry.track.id,
              status: PlaybackStatus.error,
              queueVersion: candidate.snapshot.version,
              error: 'decode_failed',
            ),
          );
          return next(_internalRequest('natural-failure'), naturalEnd: true);
        }
        _emit(
          _snapshot.copyWith(
            requestId: requestId,
            status: _snapshot.currentTrackId == null ? PlaybackStatus.error : previousStatus,
            error: 'decode_failed',
          ),
        );
      }
    }
    return _snapshot;
  }

  Future<PlaybackSnapshot> _restart(String requestId) async {
    await _audioGateway.seek(requestId, _snapshot.queueVersion, 0);
    await _audioGateway.play(requestId, _snapshot.queueVersion);
    if (!_isCurrent(requestId)) return _snapshot;
    final current = _queue.current;
    if (current != null) {
      history?.beginTrack(entryId: current.entryId, trackId: current.track.id);
    }
    _emit(
      _snapshot.copyWith(
        requestId: requestId,
        status: PlaybackStatus.playing,
        positionMs: 0,
        error: null,
      ),
    );
    return _snapshot;
  }

  PlaybackSnapshot _failLatest(String requestId, String error) {
    if (_isCurrent(requestId)) {
      _emit(_snapshot.copyWith(requestId: requestId, status: PlaybackStatus.error, error: error));
    }
    return _snapshot;
  }

  void _begin(String requestId) {
    _activeRequestId = requestId;
    _resumeOnFocusGain = false;
  }

  bool _isCurrent(String requestId) => !_disposed && _activeRequestId == requestId;

  String _internalRequest(String prefix) => '$prefix-${++_internalRequestSerial}';

  void _onAudioEvent(PlaybackAudioEvent event) {
    if (_disposed ||
        event.requestId != _activeRequestId ||
        event.queueVersion > _snapshot.queueVersion ||
        event.trackId != _snapshot.currentTrackId) {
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
        _emit(_snapshot.copyWith(status: PlaybackStatus.playing), persist: false);
      case PlaybackAudioEventType.paused:
        if (_snapshot.status != PlaybackStatus.deviceLost) {
          _emit(_snapshot.copyWith(status: PlaybackStatus.paused), persist: false);
        }
      case PlaybackAudioEventType.completed:
        history?.onCompleted(durationMs: _snapshot.durationMs);
        unawaited(next(_internalRequest('completed'), naturalEnd: true));
      case PlaybackAudioEventType.deviceLost:
        _resumeOnFocusGain = false;
        unawaited(_pauseForInterruption(PlaybackStatus.deviceLost));
      case PlaybackAudioEventType.focusLost:
        _resumeOnFocusGain = _snapshot.status == PlaybackStatus.playing;
        unawaited(_pauseForInterruption(PlaybackStatus.paused));
      case PlaybackAudioEventType.focusRegained:
        if (_resumeOnFocusGain) {
          _resumeOnFocusGain = false;
          unawaited(_resumeAfterInterruption());
        }
      case PlaybackAudioEventType.failure:
        _emit(_snapshot.copyWith(status: PlaybackStatus.error, error: 'decode_failed'));
    }
  }

  Future<void> _pauseForInterruption(PlaybackStatus status) async {
    final requestId = _activeRequestId;
    await _audioGateway.pause(requestId, _snapshot.queueVersion);
    if (!_isCurrent(requestId)) return;
    _emit(_snapshot.copyWith(status: status));
  }

  Future<void> _resumeAfterInterruption() async {
    final requestId = _activeRequestId;
    await _audioGateway.play(requestId, _snapshot.queueVersion);
    if (!_isCurrent(requestId)) return;
    _emit(_snapshot.copyWith(status: PlaybackStatus.playing));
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
