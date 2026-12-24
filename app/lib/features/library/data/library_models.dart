enum SourceType { mediaStore, saf }

class AudioSource {
  const AudioSource({
    required this.id,
    required this.type,
    required this.uri,
    required this.displayName,
  });

  final String id;
  final SourceType type;
  final String uri;
  final String displayName;
}

class AudioFileIdentity {
  const AudioFileIdentity({
    required this.externalId,
    required this.identityKey,
    required this.uri,
    required this.relativePath,
    this.sizeBytes,
    this.mtimeMs,
    this.contentHash,
  });

  final String externalId;
  final String identityKey;
  final String uri;
  final String relativePath;
  final int? sizeBytes;
  final int? mtimeMs;
  final String? contentHash;
}

class AudioMetadata {
  const AudioMetadata({
    required this.title,
    required this.artistName,
    required this.artistId,
    this.albumName,
    this.durationMs,
    this.mimeType,
    this.container,
    this.codec,
    this.artworkRef,
    this.genres = const [],
  });

  final String title;
  final String artistName;
  final String artistId;
  final String? albumName;
  final int? durationMs;
  final String? mimeType;
  final String? container;
  final String? codec;
  final String? artworkRef;
  final List<String> genres;
}

class ScannedAudio {
  const ScannedAudio({required this.source, required this.file, required this.metadata});

  final AudioSource source;
  final AudioFileIdentity file;
  final AudioMetadata metadata;
}

class Track {
  const Track({
    required this.id,
    required this.title,
    required this.artistName,
    required this.uri,
    required this.availability,
    this.albumName,
    this.durationMs,
    this.artworkRef,
    this.genres = const [],
  });

  final String id;
  final String title;
  final String artistName;
  final String uri;
  final String availability;
  final String? albumName;
  final int? durationMs;
  final String? artworkRef;
  final List<String> genres;
}

class TrackCursor {
  const TrackCursor({required this.title, required this.id});

  final String title;
  final String id;
}

class TrackQuery {
  const TrackQuery({this.search = '', this.limit = 100, this.after});

  final String search;
  final int limit;
  final TrackCursor? after;
}

class ScanFailure {
  const ScanFailure({required this.uri, required this.reason});

  final String uri;
  final String reason;

  Map<String, Object> toJson() => {'uri': uri, 'reason': reason};
}

class ScanProgress {
  const ScanProgress({
    required this.requestId,
    required this.processedCount,
    required this.insertedCount,
    required this.failures,
    this.totalCount,
    this.isComplete = false,
    this.isCancelled = false,
  });

  final String requestId;
  final int processedCount;
  final int insertedCount;
  final int? totalCount;
  final List<ScanFailure> failures;
  final bool isComplete;
  final bool isCancelled;
}
