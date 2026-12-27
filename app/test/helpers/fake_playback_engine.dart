import 'dart:async';

import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/domain/playback_engine.dart';
import 'package:minusic/features/player/domain/playback_models.dart';

/// Lightweight in-memory PlaybackEngine for widget tests so UI never starts
/// native just_audio channels unless explicitly overridden by a test.
class FakePlaybackEngine implements PlaybackEngine {
  FakePlaybackEngine({PlaybackSnapshot? initial, this.currentTrack})
    : _snapshot = initial ?? const PlaybackSnapshot();

  PlaybackSnapshot _snapshot;
  @override
  Track? currentTrack;
  final commands = <String>[];
  final Map<String, QueueEditResult> _manualEdits = {};
  final Set<String> _entryOrder = <String>{};
  String? _lastEditId;
  var _serial = 0;
  final StreamController<PlaybackSnapshot> _changes = StreamController<PlaybackSnapshot>.broadcast(
    sync: true,
  );

  @override
  PlaybackSnapshot get snapshot => _snapshot;

  @override
  Stream<PlaybackSnapshot> watchSnapshot() => _changes.stream;

  void emit(PlaybackSnapshot next) {
    _snapshot = next;
    if (!_changes.isClosed) _changes.add(next);
  }

  void dispose() {
    _changes.close();
  }

  @override
  Future<PlaybackSnapshot> play(String requestId, String trackId, TrackQuery sourceQuery) async {
    commands.add('play:$trackId');
    emit(
      _snapshot.copyWith(
        requestId: requestId,
        currentTrackId: trackId,
        status: PlaybackStatus.playing,
        positionMs: 0,
        error: null,
      ),
    );
    return _snapshot;
  }

  @override
  Future<PlaybackSnapshot> playTracks(
    String requestId,
    List<Track> tracks,
    String trackId, {
    List<String>? entryIds,
    String? selectedEntryId,
  }) async {
    commands.add('playTracks:$trackId:${tracks.length}');
    if (currentTrack == null && tracks.isNotEmpty) {
      currentTrack = tracks.where((t) => t.id == trackId).firstOrNull ?? tracks.first;
    }
    emit(
      _snapshot.copyWith(
        requestId: requestId,
        currentTrackId: trackId,
        status: PlaybackStatus.playing,
        positionMs: 0,
        error: null,
      ),
    );
    return _snapshot;
  }

  @override
  Future<PlaybackSnapshot> togglePlayPause(String requestId) async {
    commands.add('toggle:$requestId');
    final playing = _snapshot.status == PlaybackStatus.playing;
    emit(
      _snapshot.copyWith(
        requestId: requestId,
        status: playing ? PlaybackStatus.paused : PlaybackStatus.playing,
      ),
    );
    return _snapshot;
  }

  @override
  Future<PlaybackSnapshot> next(String requestId) async {
    commands.add('next:$requestId');
    return _snapshot;
  }

  @override
  Future<PlaybackSnapshot> previous(String requestId) async {
    commands.add('previous:$requestId');
    return _snapshot;
  }

  @override
  Future<PlaybackSnapshot> seek(String requestId, int positionMs) async {
    commands.add('seek:$positionMs');
    emit(_snapshot.copyWith(positionMs: positionMs, requestId: requestId));
    return _snapshot;
  }

  @override
  Future<PlaybackSnapshot> setMode(String requestId, PlaybackMode mode) async {
    commands.add('setMode:${mode.name}');
    emit(_snapshot.copyWith(mode: mode, requestId: requestId));
    return _snapshot;
  }

  @override
  Future<PlaybackSnapshot> retryCurrent(String requestId) async {
    commands.add('retry:$requestId');
    emit(_snapshot.copyWith(status: PlaybackStatus.playing, error: null, requestId: requestId));
    return _snapshot;
  }

  @override
  Future<QueueEditResult> queueNext(String trackId) async {
    commands.add('queueNext:$trackId');
    final entry = QueueEditResult(entryId: 'qn-${++_serial}', queueVersion: _serial);
    _manualEdits[entry.entryId] = entry;
    _entryOrder.remove(entry.entryId);
    _entryOrder.add(entry.entryId);
    _lastEditId = entry.entryId;
    return entry;
  }

  @override
  Future<QueueEditResult> appendQueue(String trackId) async {
    commands.add('append:$trackId');
    final entry = QueueEditResult(entryId: 'qa-${++_serial}', queueVersion: _serial);
    _manualEdits[entry.entryId] = entry;
    _entryOrder.add(entry.entryId);
    _lastEditId = entry.entryId;
    return entry;
  }

  @override
  Future<QueueEditResult?> undoQueueEdit(String entryId) async {
    commands.add('undoQueue:$entryId');
    if (!_manualEdits.containsKey(entryId) || _lastEditId != entryId) return null;
    _manualEdits.remove(entryId);
    _entryOrder.remove(entryId);
    _lastEditId = _entryOrder.isEmpty ? null : _entryOrder.last;
    return QueueEditResult(entryId: entryId, queueVersion: ++_serial);
  }
}
