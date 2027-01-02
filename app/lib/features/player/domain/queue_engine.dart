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

  /// Mirror a manual edit made on the live queue into a pending
  /// candidate queue with the same entry id, so committing the
  /// candidate cannot lose edits made while it was loading.
  void insertManualEntry(String entryId, Track track, {required bool playNext}) {
    if (containsEntry(entryId)) return;
    final entry = QueueEntry(entryId: entryId, track: track);
    if (playNext) {
      _manual.insert(0, entry);
    } else {
      _manual.add(entry);
    }
    _lastManualEditId = entryId;
    final serial = int.tryParse(entryId.split(':').last);
    if (serial != null && serial > _manualSerial) _manualSerial = serial;
    _version += 1;
  }

  /// Mirror an undo/removal of a manual entry into a pending candidate.
  bool removeManualEntry(String entryId) {
    final index = _manual.indexWhere((entry) => entry.entryId == entryId);
    if (index < 0) return false;
    _manual.removeAt(index);
    if (_lastManualEditId == entryId) _lastManualEditId = null;
    _version += 1;
    return true;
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
    // In-place removals that landed while this candidate was loading
    // must not resurrect: drop source entries the live queue no longer
    // has (except the candidate's own current entry).
    final liveSourceIds = latest.source.map((e) => e.entryId).toSet();
    // Resume point after rebase: count surviving source entries at or
    // before the old cursor. If the cursor entry itself was deleted
    // while loading, the cursor steps back one so next() lands on the
    // following surviving entry instead of skipping it.
    final survivingPrefix = _source
        .take(_sourceCursor + 1)
        .where((e) => e.entryId == consumedEntryId || liveSourceIds.contains(e.entryId))
        .length;
    _source.removeWhere((e) => e.entryId != consumedEntryId && !liveSourceIds.contains(e.entryId));
    _originalSource.removeWhere(
      (e) => e.entryId != consumedEntryId && !liveSourceIds.contains(e.entryId),
    );
    _sourceCursor = (survivingPrefix - 1).clamp(-1, _source.length - 1);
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

  /// Playback/display order: source order with manual entries inserted
  /// after the cursor, and a manual current entry at its playing slot.
  List<QueueEntry> get displayEntries {
    final current = _current;
    final currentIsManual =
        current != null &&
        (_sourceCursor < 0 ||
            _sourceCursor >= _source.length ||
            _source[_sourceCursor].entryId != current.entryId);
    final entries = <QueueEntry>[];
    if (_sourceCursor < 0) {
      // Manual segment sits before the whole source (e.g. the source
      // entry under the cursor was removed): current/manual first.
      if (currentIsManual) entries.add(current);
      entries.addAll(_manual);
      entries.addAll(_source);
      return entries;
    }
    for (var i = 0; i < _source.length; i++) {
      entries.add(_source[i]);
      if (i == _sourceCursor) {
        if (currentIsManual) entries.add(current);
        entries.addAll(_manual);
      }
    }
    if (_sourceCursor >= _source.length) {
      if (currentIsManual) entries.add(current);
      entries.addAll(_manual);
    }
    return entries;
  }

  bool containsEntry(String entryId) =>
      _current?.entryId == entryId ||
      _manual.any((e) => e.entryId == entryId) ||
      _source.any((e) => e.entryId == entryId);

  /// Jump in place to [entryId]. Manual entries scheduled before the
  /// target in display order are consumed; manual/source distinction and
  /// shuffle order of everything after the target are preserved.
  QueueNavigation? jumpTo(String entryId) {
    if (_current?.entryId == entryId) return QueueNavigation(_current!, restart: true);
    final manualIndex = _manual.indexWhere((e) => e.entryId == entryId);
    if (manualIndex >= 0) {
      final target = _manual[manualIndex];
      _manual.removeRange(0, manualIndex + 1);
      if (_lastManualEditId != null && !_manual.any((e) => e.entryId == _lastManualEditId)) {
        _lastManualEditId = null;
      }
      _current = target;
      _version += 1;
      return QueueNavigation(target);
    }
    final sourceIndex = _source.indexWhere((e) => e.entryId == entryId);
    if (sourceIndex < 0) return null;
    if (_current?.entryId == entryId) return QueueNavigation(_current!, restart: true);
    // Manual entries sit after the old cursor in display order; jumping
    // past them consumes them, jumping at/before the cursor keeps them.
    if (sourceIndex > _sourceCursor) {
      _manual.clear();
      _lastManualEditId = null;
    }
    _sourceCursor = sourceIndex;
    _current = _source[sourceIndex];
    _version += 1;
    return QueueNavigation(_current!);
  }

  /// Remove [entryId] in place. Returns the successor entry when the
  /// current entry was removed (next in display order, else the new
  /// last), the unchanged current entry for a non-current removal, or
  /// null when nothing was removed / the queue became empty.
  ({bool removed, bool removedCurrent, QueueEntry? successor}) removeEntry(
    String entryId, {
    Set<String> failed = const {},
  }) {
    if (!containsEntry(entryId)) {
      return (removed: false, removedCurrent: false, successor: _current);
    }
    final removedCurrent = _current?.entryId == entryId;
    QueueEntry? successor;
    if (removedCurrent) {
      final display = displayEntries;
      final index = display.indexWhere((e) => e.entryId == entryId);
      if (display.length > 1) {
        successor = display
            .skip(index + 1)
            .followedBy(display.take(index).toList().reversed)
            .where((entry) => !failed.contains(entry.track.id))
            .firstOrNull;
      }
    }
    final manualIndex = _manual.indexWhere((e) => e.entryId == entryId);
    if (manualIndex >= 0) _manual.removeAt(manualIndex);
    if (_lastManualEditId == entryId) _lastManualEditId = null;
    final sourceIndex = _source.indexWhere((e) => e.entryId == entryId);
    if (sourceIndex >= 0) {
      _source.removeAt(sourceIndex);
      _originalSource.removeWhere((e) => e.entryId == entryId);
      if (sourceIndex < _sourceCursor) {
        _sourceCursor -= 1;
      } else if (sourceIndex == _sourceCursor && !removedCurrent) {
        // Cursor entry removed under a manual current: resume from the
        // entry before it so next() lands on the following source entry.
        _sourceCursor -= 1;
      } else if (sourceIndex == _sourceCursor &&
          removedCurrent &&
          (successor == null || _manual.any((e) => e.entryId == successor!.entryId))) {
        // Current source removed and the successor is manual (or none):
        // step the cursor back so after the manual segment next()
        // lands on the following source entry instead of past it.
        // A source successor remaps the cursor via jumpTo below.
        _sourceCursor -= 1;
      }
    }
    if (removedCurrent) {
      _current = null;
      if (successor != null) {
        // Reuse jump semantics on the successor (consumes manual entries
        // scheduled before it, remaps the cursor), then fix the version
        // bump below to count removal+jump as one edit.
        final versionBeforeJump = _version;
        jumpTo(successor.entryId);
        _version = versionBeforeJump;
      } else if (_sourceCursor >= _source.length) {
        _sourceCursor = _source.length - 1;
      }
    }
    _version += 1;
    return (removed: true, removedCurrent: removedCurrent, successor: _current);
  }

  QueueEntry? previewPlayable(Set<String> failed) {
    final immediate = naturalSuccessor;
    if (immediate == null || !failed.contains(immediate.track.id)) return immediate;
    bool playable(QueueEntry entry) => !failed.contains(entry.track.id);
    return _manual.where(playable).firstOrNull ??
        _source.skip(_sourceCursor + 1).where(playable).firstOrNull ??
        (_mode == PlaybackMode.list
            ? _source.take(_sourceCursor + 1).where(playable).firstOrNull
            : null);
  }

  QueueNavigation? advancePlayable(
    Set<String> failed, {
    bool naturalEnd = false,
    int? backwardsFrom,
  }) => advancePlayableWithSkipped(
    failed,
    naturalEnd: naturalEnd,
    backwardsFrom: backwardsFrom,
  ).navigation;

  /// Advances past entries whose track id is in [failed], returning both the
  /// chosen [navigation] target and the [skipped] entries bypassed along the way.
  ({QueueNavigation? navigation, List<QueueEntry> skipped}) advancePlayableWithSkipped(
    Set<String> failed, {
    bool naturalEnd = false,
    int? backwardsFrom,
  }) {
    final skipped = <QueueEntry>[];
    final count = _source.length + _manual.length + 1;
    for (var i = 0; i < count; i++) {
      final nav = backwardsFrom == null
          ? next(naturalEnd: naturalEnd && (i == 0 && !failed.contains(_current?.track.id)))
          : previous(i == 0 ? backwardsFrom : 0);
      if (nav == null || !failed.contains(nav.entry.track.id)) {
        return (navigation: nav, skipped: skipped);
      }
      if (nav.restart) return (navigation: null, skipped: skipped);
      skipped.add(nav.entry);
    }
    return (navigation: null, skipped: skipped);
  }

  QueueEntry? get naturalSuccessor {
    if (_current == null || _mode == PlaybackMode.one) return _current;
    if (_manual.isNotEmpty) return _manual.first;
    if (_sourceCursor + 1 < _source.length) return _source[_sourceCursor + 1];
    return _mode == PlaybackMode.list ? _source.firstOrNull : null;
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
