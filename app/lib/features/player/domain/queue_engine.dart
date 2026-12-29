import 'dart:math';

import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/domain/playback_models.dart';

class QueueEngine {
  QueueEngine({Random? random}) : this.fromSnapshot(QueueSnapshot.empty(), random: random);

  QueueEngine.fromSnapshot(QueueSnapshot snapshot, {Random? random})
    : _random = random ?? Random(),
      _source = List.of(snapshot.source),
      _originalSource = List.of(snapshot.originalSource),
      _manual = List.of(snapshot.manual),
      _current = snapshot.current,
      _sourceCursor = snapshot.sourceCursor,
      _manualSerial = snapshot.manualSerial,
      _mode = snapshot.mode,
      _version = snapshot.version,
      _lastManualEditId = snapshot.lastManualEditId;

  final Random _random;
  List<QueueEntry> _source;
  final List<QueueEntry> _originalSource;
  final List<QueueEntry> _manual;
  QueueEntry? _current;
  int _sourceCursor;
  int _manualSerial;
  PlaybackMode _mode;
  int _version;
  String? _lastManualEditId;

  QueueEntry? get current => _current;

  QueueSnapshot get snapshot => QueueSnapshot(
    source: _source,
    originalSource: _originalSource,
    manual: _manual,
    current: _current,
    sourceCursor: _sourceCursor,
    manualSerial: _manualSerial,
    mode: _mode,
    version: _version,
    lastManualEditId: _lastManualEditId,
  );

  void replaceSource(
    List<Track> tracks,
    String trackId, {
    List<String>? entryIds,
    String? selectedEntryId,
  }) {
    if (entryIds != null &&
        (entryIds.length != tracks.length || entryIds.toSet().length != entryIds.length)) {
      throw ArgumentError.value(entryIds, 'entryIds', 'Expected one unique ID per source track');
    }
    final ids =
        entryIds ?? [for (var i = 0; i < tracks.length; i += 1) 'source:$i:${tracks[i].id}'];
    _originalSource
      ..clear()
      ..addAll([
        for (var i = 0; i < tracks.length; i += 1) QueueEntry(entryId: ids[i], track: tracks[i]),
      ]);
    _source = List.of(_originalSource);
    _sourceCursor = _source.indexWhere(
      (entry) =>
          entry.track.id == trackId &&
          (selectedEntryId == null || entry.entryId == selectedEntryId),
    );
    if (_sourceCursor < 0) {
      throw ArgumentError.value(trackId, 'trackId', 'Expected a matching source entry');
    }
    _current = _source[_sourceCursor];
    if (_mode == PlaybackMode.shuffle) _shuffleSource();
    _version += 1;
  }

  QueueEditResult playNext(Track track) {
    final entry = QueueEntry(entryId: 'manual:${++_manualSerial}', track: track);
    _manual.insert(0, entry);
    _lastManualEditId = entry.entryId;
    _version += 1;
    return QueueEditResult(entryId: entry.entryId, queueVersion: _version);
  }

  QueueEditResult appendQueue(Track track) {
    final entry = QueueEntry(entryId: 'manual:${++_manualSerial}', track: track);
    _manual.add(entry);
    _lastManualEditId = entry.entryId;
    _version += 1;
    return QueueEditResult(entryId: entry.entryId, queueVersion: _version);
  }

  /// Scoped undo: removes a manually queued entry only when it is still the
  /// most recent queue edit. Any other entry (an older edit, an already
  /// consumed or already undone one) returns null and changes nothing, so a
  /// stale undo can never delete a different queued track.
  QueueEditResult? removeManual(String entryId) {
    if (entryId != _lastManualEditId) return null;
    final index = _manual.indexWhere((entry) => entry.entryId == entryId);
    if (index < 0) {
      _lastManualEditId = null;
      return null;
    }
    _manual.removeAt(index);
    _lastManualEditId = null;
    _version += 1;
    return QueueEditResult(entryId: entryId, queueVersion: _version);
  }

  void setMode(PlaybackMode mode) {
    if (_mode == mode) return;
    // The cursor identifies the source position playback resumes from after
    // any manual entries. When the current entry is manual, that is the
    // entry under the cursor, not the current entry, so capture it before
    // the source order changes and remap it into the new order.
    final cursorEntryId = _cursorEntryId;
    _mode = mode;
    if (mode == PlaybackMode.shuffle) {
      _shuffleSource();
    } else {
      _source = List.of(_originalSource);
    }
    if (cursorEntryId != null) {
      _sourceCursor = _source.indexWhere((entry) => entry.entryId == cursorEntryId);
    }
    _version += 1;
  }

  void rebasePendingFrom(QueueSnapshot latest) {
    // No version-equality shortcut: the candidate and the live queue can
    // reach the same version number through different changes (a source
    // replacement vs. a mode change during loading).
    // The candidate's current entry may already have consumed a manual
    // entry that the live queue still lists (loading consumed it after
    // the live snapshot was taken). Copying it back would resurrect and
    // replay it, so the current entry is always excluded.
    final consumedEntryId = _current?.entryId;
    _manual
      ..clear()
      ..addAll(latest.manual.where((entry) => entry.entryId != consumedEntryId));
    if (latest.manualSerial > _manualSerial) _manualSerial = latest.manualSerial;
    _lastManualEditId = latest.lastManualEditId == consumedEntryId ? null : latest.lastManualEditId;
    if (latest.mode != _mode) {
      final cursorEntryId = _cursorEntryId;
      _mode = latest.mode;
      if (_mode == PlaybackMode.shuffle) {
        _shuffleSource();
      } else {
        _source = List.of(_originalSource);
        if (cursorEntryId != null) {
          _sourceCursor = _source.indexWhere((entry) => entry.entryId == cursorEntryId);
        }
      }
    }
    _version = (latest.version > _version ? latest.version : _version) + 1;
  }

  QueueNavigation? next({bool naturalEnd = false}) {
    if (_current == null) return null;
    if (naturalEnd && _mode == PlaybackMode.one) return QueueNavigation(_current!, restart: true);
    if (_manual.isNotEmpty) {
      _current = _manual.removeAt(0);
      if (_current!.entryId == _lastManualEditId) _lastManualEditId = null;
      _version += 1;
      return QueueNavigation(_current!);
    }
    if (_source.isEmpty) return null;
    var target = _sourceCursor + 1;
    if (target >= _source.length) {
      if (_mode != PlaybackMode.list) return null;
      target = 0;
    }
    _sourceCursor = target;
    _current = _source[target];
    _version += 1;
    return QueueNavigation(_current!);
  }

  QueueNavigation? previous(int positionMs) {
    final current = _current;
    if (current == null) return null;
    if (positionMs > 3000) return QueueNavigation(current, restart: true);
    if (_currentSourceId == null) {
      if (_sourceCursor >= 0 && _sourceCursor < _source.length) {
        _current = _source[_sourceCursor];
        _version += 1;
        return QueueNavigation(_current!);
      }
      return QueueNavigation(current, restart: true);
    }
    var target = _sourceCursor - 1;
    if (target < 0) {
      if (_mode == PlaybackMode.list && _source.isNotEmpty) {
        target = _source.length - 1;
      } else {
        return QueueNavigation(current, restart: true);
      }
    }
    _sourceCursor = target;
    _current = _source[target];
    _version += 1;
    return QueueNavigation(_current!);
  }

  /// Entry id under the source cursor, whether or not it is the current
  /// (possibly manual) entry.
  String? get _cursorEntryId {
    if (_sourceCursor < 0 || _sourceCursor >= _source.length) return null;
    return _source[_sourceCursor].entryId;
  }

  String? get _currentSourceId {
    final current = _current;
    if (current == null || _sourceCursor < 0 || _sourceCursor >= _source.length) return null;
    return _source[_sourceCursor].entryId == current.entryId ? current.entryId : null;
  }

  void _shuffleSource() {
    final firstUnplayed = _sourceCursor + 1;
    for (var index = _source.length - 1; index > firstUnplayed; index -= 1) {
      final other = firstUnplayed + _random.nextInt(index - firstUnplayed + 1);
      final entry = _source[index];
      _source[index] = _source[other];
      _source[other] = entry;
    }
  }
}
