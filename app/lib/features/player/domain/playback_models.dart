import 'dart:convert';

import 'package:minusic/features/library/data/library_models.dart';

enum PlaybackMode { sequence, shuffle, list, one }

enum PlaybackStatus { idle, loading, playing, paused, seeking, error, deviceLost }

/// Classified reason a track failed to load or decode.
enum TrackFailureReason {
  /// Format unsupported, encrypted container (e.g. .kgm/.kgg), or codec/parser error.
  unsupportedFormat('unsupported_format'),

  /// Generic decode failure when the platform error is not more specific.
  decodeFailed('decode_failed'),

  /// Temporary read/I/O/timeout failure (e.g. unmounted storage, busy file).
  /// Kept in memory for the current session only.
  ioTemporary('io_temporary'),

  /// Source revoked, removed, or file offline.
  sourceOffline('source_offline');

  const TrackFailureReason(this.code);
  final String code;

  static TrackFailureReason? fromCode(String? code) {
    for (final reason in values) {
      if (reason.code == code) return reason;
    }
    return null;
  }
}

/// Lifetime of a recorded track failure.
enum TrackFailureScope {
  /// Persisted across launches until manually retried successfully or file changes on rescan.
  persistent,

  /// Session-only; cleared on app restart, successful rescan, or successful retry.
  session,
}

class TrackFileFingerprint {
  const TrackFileFingerprint({required this.availability, this.sizeBytes, this.mtimeMs});

  final String availability;
  final int? sizeBytes;
  final int? mtimeMs;
}

class TrackFailureRecord {
  const TrackFailureRecord({
    required this.reason,
    required this.scope,
    required this.recordedAtMs,
    this.sizeBytes,
    this.mtimeMs,
  });

  final TrackFailureReason reason;
  final TrackFailureScope scope;
  final int recordedAtMs;
  final int? sizeBytes;
  final int? mtimeMs;

  TrackFailureRecord copyWith({
    TrackFailureReason? reason,
    TrackFailureScope? scope,
    int? recordedAtMs,
    Object? sizeBytes = _unchanged,
    Object? mtimeMs = _unchanged,
  }) => TrackFailureRecord(
    reason: reason ?? this.reason,
    scope: scope ?? this.scope,
    recordedAtMs: recordedAtMs ?? this.recordedAtMs,
    sizeBytes: identical(sizeBytes, _unchanged) ? this.sizeBytes : sizeBytes as int?,
    mtimeMs: identical(mtimeMs, _unchanged) ? this.mtimeMs : mtimeMs as int?,
  );

  Map<String, Object?> toJson() => {
    'reason': reason.code,
    'recordedAtMs': recordedAtMs,
    if (sizeBytes != null) 'sizeBytes': sizeBytes,
    if (mtimeMs != null) 'mtimeMs': mtimeMs,
  };

  factory TrackFailureRecord.fromJson(Map<String, Object?> json) {
    final reason =
        TrackFailureReason.fromCode(json['reason'] as String?) ?? TrackFailureReason.decodeFailed;
    final recordedAtMs = json['recordedAtMs'] is int ? json['recordedAtMs']! as int : 0;
    return TrackFailureRecord(
      reason: reason,
      scope: TrackFailureScope.persistent,
      recordedAtMs: recordedAtMs,
      sizeBytes: json['sizeBytes'] as int?,
      mtimeMs: json['mtimeMs'] as int?,
    );
  }

  static const _unchanged = Object();
}

const _encryptedAudioExtensions = <String>{
  '.kgm',
  '.kgma',
  '.kgg',
  '.vpr',
  '.ncm',
  '.qmc0',
  '.qmc3',
  '.qmcflac',
  '.mflac',
  '.mgg',
  '.tm0',
  '.tm2',
  '.tm3',
  '.tm6',
};

/// Classifies a playback error after an actual load/play failure.
TrackFailureRecord classifyPlaybackFailure(
  Object? error, {
  Track? track,
  int? recordedAtMs,
  int? sizeBytes,
  int? mtimeMs,
}) {
  final timestamp = recordedAtMs ?? DateTime.now().millisecondsSinceEpoch;
  final availability = track?.availability;
  if (availability == 'revoked' || availability == 'removed' || availability == 'offline') {
    return TrackFailureRecord(
      reason: TrackFailureReason.sourceOffline,
      scope: TrackFailureScope.session,
      recordedAtMs: timestamp,
      sizeBytes: sizeBytes,
      mtimeMs: mtimeMs,
    );
  }
  final uri = track?.uri.toLowerCase() ?? '';
  final pathOnly = Uri.tryParse(uri)?.path.toLowerCase() ?? uri.split('?').first;
  for (final ext in _encryptedAudioExtensions) {
    if (pathOnly.endsWith(ext)) {
      return TrackFailureRecord(
        reason: TrackFailureReason.unsupportedFormat,
        scope: TrackFailureScope.persistent,
        recordedAtMs: timestamp,
        sizeBytes: sizeBytes,
        mtimeMs: mtimeMs,
      );
    }
  }
  final message = error?.toString().toLowerCase() ?? '';
  if (message.contains('source_offline') ||
      message.contains('revoked') ||
      message.contains('removed')) {
    return TrackFailureRecord(
      reason: TrackFailureReason.sourceOffline,
      scope: TrackFailureScope.session,
      recordedAtMs: timestamp,
      sizeBytes: sizeBytes,
      mtimeMs: mtimeMs,
    );
  }
  if (message.contains('timeout') ||
      message.contains('ioexception') ||
      message.contains('filenotfound') ||
      message.contains('enoent') ||
      message.contains('eacces') ||
      message.contains('ebusy') ||
      message.contains('permission') ||
      message.contains('open failed') ||
      message.contains('read failed') ||
      message.contains('network') ||
      message.contains('source_error') ||
      message.contains('source error') ||
      RegExp(r'\(200[0-8]\)').hasMatch(message)) {
    return TrackFailureRecord(
      reason: TrackFailureReason.ioTemporary,
      scope: TrackFailureScope.session,
      recordedAtMs: timestamp,
      sizeBytes: sizeBytes,
      mtimeMs: mtimeMs,
    );
  }
  if (message.contains('unsupported') ||
      message.contains('unrecognizedinputformat') ||
      message.contains('malformed') ||
      message.contains('parser') ||
      message.contains('extractor') ||
      message.contains('codec') ||
      message.contains('decoder') ||
      message.contains('no suitable') ||
      message.contains('format') ||
      RegExp(r'\((300[1-4]|400[1-5])\)').hasMatch(message)) {
    return TrackFailureRecord(
      reason: TrackFailureReason.unsupportedFormat,
      scope: TrackFailureScope.persistent,
      recordedAtMs: timestamp,
      sizeBytes: sizeBytes,
      mtimeMs: mtimeMs,
    );
  }
  return TrackFailureRecord(
    reason: TrackFailureReason.decodeFailed,
    scope: TrackFailureScope.persistent,
    recordedAtMs: timestamp,
    sizeBytes: sizeBytes,
    mtimeMs: mtimeMs,
  );
}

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
    this.noticeTrackTitle,
    this.noticeCount = 0,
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
  final String? noticeTrackTitle;
  final int noticeCount;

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
    Object? noticeTrackTitle = _unchanged,
    int? noticeCount,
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
      noticeTrackTitle: identical(noticeTrackTitle, _unchanged)
          ? this.noticeTrackTitle
          : noticeTrackTitle as String?,
      noticeCount: noticeCount ?? this.noticeCount,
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
