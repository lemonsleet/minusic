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
      _version = snapshot.version;

  final Random _random;
  List<QueueEntry> _source;
  final List<QueueEntry> _originalSource;
  final List<QueueEntry> _manual;
  QueueEntry? _current;
  int _sourceCursor;
  int _manualSerial;
  PlaybackMode _mode;
  int _version;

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
    _version += 1;
    return QueueEditResult(entryId: entry.entryId, queueVersion: _version);
  }

  QueueEditResult appendQueue(Track track) {
    final entry = QueueEntry(entryId: 'manual:${++_manualSerial}', track: track);
    _manual.add(entry);
    _version += 1;
    return QueueEditResult(entryId: entry.entryId, queueVersion: _version);
  }

  /// Removes one manually queued entry, used by the scoped undo of the last
  /// queue edit. Returns null when the entry is already gone.
  QueueEditResult? removeManual(String entryId) {
    final index = _manual.indexWhere((entry) => entry.entryId == entryId);
    if (index < 0) return null;
    _manual.removeAt(index);
    _version += 1;
    return QueueEditResult(entryId: entryId, queueVersion: _version);
  }

  void setMode(PlaybackMode mode) {
    if (_mode == mode) return;
    final currentSourceId = _currentSourceId;
    _mode = mode;
    if (mode == PlaybackMode.shuffle) {
      _shuffleSource();
    } else {
      _source = List.of(_originalSource);
    }
    if (currentSourceId != null) {
      _sourceCursor = _source.indexWhere((entry) => entry.entryId == currentSourceId);
    }
    _version += 1;
  }

  void rebasePendingFrom(QueueSnapshot latest) {
    if (latest.version == _version) return;
    _manual
      ..clear()
      ..addAll(latest.manual);
    if (latest.manualSerial > _manualSerial) _manualSerial = latest.manualSerial;
    if (latest.mode != _mode) {
      _mode = latest.mode;
      if (_mode == PlaybackMode.shuffle) {
        _shuffleSource();
      } else {
        _source = List.of(_originalSource);
        _sourceCursor = _source.indexWhere((entry) => entry.entryId == _current?.entryId);
      }
    }
    _version = (latest.version > _version ? latest.version : _version) + 1;
  }

  QueueNavigation? next({bool naturalEnd = false}) {
    if (_current == null) return null;
    if (naturalEnd && _mode == PlaybackMode.one) return QueueNavigation(_current!, restart: true);
    if (_manual.isNotEmpty) {
      _current = _manual.removeAt(0);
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
