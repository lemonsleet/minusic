import 'dart:convert';

import 'package:minusic/features/library/data/library_models.dart';

enum PlaybackMode { sequence, shuffle, list, one }

enum PlaybackStatus { idle, loading, playing, paused, seeking, error, deviceLost }

class PlaybackSnapshot {
  const PlaybackSnapshot({
    this.requestId = '',
    this.currentTrackId,
    this.currentEntryId,
    this.status = PlaybackStatus.idle,
    this.positionMs = 0,
    this.durationMs = 0,
    this.queueVersion = 0,
    this.mode = PlaybackMode.sequence,
    this.error,
    this.notificationDenied = false,
    this.notice,
    this.noticeSerial = 0,
    this.displayTrack,
  });

  final String requestId;
  final String? currentTrackId;

  /// Live queue entry id of the current track. Distinct from
  /// [currentTrackId] when the same track appears more than once.
  final String? currentEntryId;
  final PlaybackStatus status;
  final int positionMs;
  final int durationMs;
  final int queueVersion;
  final PlaybackMode mode;
  final String? error;
  final bool notificationDenied;
  final String? notice;
  final int noticeSerial;

  /// Track shown on the full player page while an unplayable candidate fails
  /// underneath; null means the page shows the playing source.
  final Track? displayTrack;

  PlaybackSnapshot copyWith({
    String? requestId,
    Object? currentTrackId = _unchanged,
    Object? currentEntryId = _unchanged,
    PlaybackStatus? status,
    int? positionMs,
    int? durationMs,
    int? queueVersion,
    PlaybackMode? mode,
    Object? error = _unchanged,
    bool? notificationDenied,
    Object? notice = _unchanged,
    int? noticeSerial,
    Object? displayTrack = _unchanged,
  }) {
    return PlaybackSnapshot(
      requestId: requestId ?? this.requestId,
      currentTrackId: identical(currentTrackId, _unchanged)
          ? this.currentTrackId
          : currentTrackId as String?,
      currentEntryId: identical(currentEntryId, _unchanged)
          ? this.currentEntryId
          : currentEntryId as String?,
      status: status ?? this.status,
      positionMs: positionMs ?? this.positionMs,
      durationMs: durationMs ?? this.durationMs,
      queueVersion: queueVersion ?? this.queueVersion,
      mode: mode ?? this.mode,
      error: identical(error, _unchanged) ? this.error : error as String?,
      notificationDenied: notificationDenied ?? this.notificationDenied,
      notice: identical(notice, _unchanged) ? this.notice : notice as String?,
      noticeSerial: noticeSerial ?? this.noticeSerial,
      displayTrack: identical(displayTrack, _unchanged)
          ? this.displayTrack
          : displayTrack as Track?,
    );
  }

  static const _unchanged = Object();
}

class QueueEntry {
  const QueueEntry({required this.entryId, required this.track});

  final String entryId;
  final Track track;

  Map<String, Object?> toJson() => {
    'entryId': entryId,
    'track': {
      'id': track.id,
      'title': track.title,
      'artistName': track.artistName,
      'uri': track.uri,
      'availability': track.availability,
      'albumName': track.albumName,
      'durationMs': track.durationMs,
      'artworkRef': track.artworkRef,
    },
  };

  factory QueueEntry.fromJson(Map<String, Object?> json) {
    final trackJson = json['track']! as Map<String, Object?>;
    return QueueEntry(
      entryId: json['entryId']! as String,
      track: Track(
        id: trackJson['id']! as String,
        title: trackJson['title']! as String,
        artistName: trackJson['artistName']! as String,
        uri: trackJson['uri']! as String,
        availability: trackJson['availability']! as String,
        albumName: trackJson['albumName'] as String?,
        durationMs: trackJson['durationMs'] as int?,
        artworkRef: trackJson['artworkRef'] as String?,
        // Legacy snapshots may carry a 'genres' key; it is ignored.
      ),
    );
  }
}

class QueueSnapshot {
  QueueSnapshot({
    required List<QueueEntry> source,
    required List<QueueEntry> originalSource,
    required List<QueueEntry> manual,
    required this.current,
    required this.sourceCursor,
    required this.manualSerial,
    required this.mode,
    required this.version,
    this.lastManualEditId,
  }) : source = List.unmodifiable(source),
       originalSource = List.unmodifiable(originalSource),
       manual = List.unmodifiable(manual);

  QueueSnapshot.empty()
    : this(
        source: const [],
        originalSource: const [],
        manual: const [],
        current: null,
        sourceCursor: -1,
        manualSerial: 0,
        mode: PlaybackMode.sequence,
        version: 0,
      );

  final List<QueueEntry> source;
  final List<QueueEntry> originalSource;
  final List<QueueEntry> manual;
  final QueueEntry? current;
  final int sourceCursor;
  final int manualSerial;
  final PlaybackMode mode;
  final int version;

  /// Entry id of the most recent manual queue edit, the only edit
  /// `undoQueueEdit` may revert. Null when there is nothing to undo.
  final String? lastManualEditId;

  Map<String, Object?> toJson() => {
    'schemaVersion': 1,
    'source': source.map((entry) => entry.toJson()).toList(),
    'originalSource': originalSource.map((entry) => entry.toJson()).toList(),
    'manual': manual.map((entry) => entry.toJson()).toList(),
    'current': current?.toJson(),
    'sourceCursor': sourceCursor,
    'manualSerial': manualSerial,
    'mode': mode.name,
    'version': version,
    'lastManualEditId': lastManualEditId,
  };

  String encode() => jsonEncode(toJson());

  factory QueueSnapshot.fromJson(Map<String, Object?> json) {
    List<QueueEntry> entries(String key) => (json[key]! as List<Object?>)
        .map((value) => QueueEntry.fromJson((value! as Map).cast<String, Object?>()))
        .toList();
    final currentJson = json['current'];
    return QueueSnapshot(
      source: entries('source'),
      originalSource: entries('originalSource'),
      manual: entries('manual'),
      current: currentJson == null
          ? null
          : QueueEntry.fromJson((currentJson as Map).cast<String, Object?>()),
      sourceCursor: json['sourceCursor']! as int,
      manualSerial: json['manualSerial']! as int,
      mode: PlaybackMode.values.byName(json['mode']! as String),
      version: json['version']! as int,
      // Snapshots written before scoped undo existed have no such field.
      lastManualEditId: json['lastManualEditId'] as String?,
    );
  }

  factory QueueSnapshot.decode(String value) =>
      QueueSnapshot.fromJson((jsonDecode(value) as Map).cast<String, Object?>());
}

class QueueNavigation {
  const QueueNavigation(this.entry, {this.restart = false});

  final QueueEntry entry;
  final bool restart;
}

/// Outcome of an in-place queue-entry removal.
class QueueRemoveResult {
  const QueueRemoveResult({
    required this.removed,
    required this.removedCurrent,
    required this.snapshot,
  });

  final bool removed;
  final bool removedCurrent;
  final PlaybackSnapshot snapshot;
}

class QueueEditResult {
  const QueueEditResult({required this.entryId, required this.queueVersion});

  final String entryId;
  final int queueVersion;
}

abstract interface class PlaybackTrackResolver {
  Future<Track?> findById(String trackId);
  Future<List<Track>> loadQueue(TrackQuery query);
}

abstract interface class PlaybackNotificationPermission {
  Future<bool> ensureForPlayback();
}

class PersistedPlayback {
  const PersistedPlayback({required this.snapshot, required this.queue, required this.updatedAt});

  final PlaybackSnapshot snapshot;
  final QueueSnapshot queue;
  final int updatedAt;
}

abstract interface class PlaybackSnapshotRepository {
  Future<PersistedPlayback?> read();
  Future<void> save(PlaybackSnapshot snapshot, QueueSnapshot queue);
}
