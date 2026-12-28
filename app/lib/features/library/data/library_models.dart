enum SourceType { mediaStore, saf }

/// Display name used when a file carries no usable artist tag.
const String unknownArtistName = '未知歌手';

/// Canonical artist-name normalization: trim, collapse internal whitespace
/// runs to one space and lower-case. This is the stable aggregation key for
/// scanned artists; it must never contain per-track data such as the file
/// content hash (that split one singer into one artist row per song).
String normalizeArtistName(String name) =>
    name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

/// Artist name as stored for display: trimmed with collapsed whitespace,
/// original casing preserved.
String displayArtistName(String name) => name.trim().replaceAll(RegExp(r'\s+'), ' ');

/// Stable id for a scanned (tag/MediaStore) artist, keyed only by the
/// normalized name so every song by the same singer aggregates together.
String scannedArtistId(String name) => 'metadata-artist:${normalizeArtistName(name)}';

/// Stable id for a manually edited artist. Kept in its own namespace so a
/// rescan of other tracks can never rename a manual artist row.
String manualArtistId(String name) => 'manual-artist:${normalizeArtistName(name)}';

/// Independent stable track id for a track first introduced by [fileId].
///
/// Derived only from the file locator (source + external id), never from
/// the file content: editing tags externally changes the content hash but
/// must not change the track id. The double FNV-1a digest keeps the id
/// URL-safe even when a SAF document id contains slashes or colons.
String stableTrackIdForFile(String fileId) {
  final bytes = fileId.codeUnits;
  String digest(String offsetHex, Iterable<int> input) {
    var hash = BigInt.parse(offsetHex, radix: 16);
    final prime = BigInt.parse('100000001b3', radix: 16);
    final mask = (BigInt.one << 64) - BigInt.one;
    for (final byte in input) {
      hash = ((hash ^ BigInt.from(byte)) * prime) & mask;
    }
    return hash.toRadixString(16).padLeft(16, '0');
  }

  final first = digest('cbf29ce484222325', bytes);
  final second = digest('9e3779b97f4a7c15', bytes.reversed);
  return 'track-$first$second';
}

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

/// Stable ordering used by every track list (docs/arch/DATA.md 5).
enum TrackSort { title, artist, duration, recentlyAdded }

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
    this.sortKey = '',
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

  /// Opaque keyset token for the current sort; never a list index.
  final String sortKey;
}

class TrackCursor {
  const TrackCursor({required this.sortKey, required this.id});

  final String sortKey;
  final String id;
}

class TrackQuery {
  const TrackQuery({
    this.search = '',
    this.limit = 100,
    this.after,
    this.artistId,
    this.genreIds = const [],
    this.unclassifiedOnly = false,
    this.favoritesOnly = false,
    this.tagGenreRawTag,
    this.untaggedOnly = false,
    this.albumName,
    this.unknownAlbumOnly = false,
    this.sort = TrackSort.title,
  });

  final String search;
  final int limit;
  final TrackCursor? after;
  final String? artistId;

  /// Tracks in any of these categories, resolved through the effective genres
  /// (manual override first, otherwise the mapped raw tags).
  final List<String> genreIds;
  final bool unclassifiedOnly;
  final bool favoritesOnly;

  /// Raw-tag genre filter (PAGE-TAG-GENRE-DETAIL): matches the trimmed original
  /// tag text in track_genre_tags, ignoring manual classification overrides.
  final String? tagGenreRawTag;
  final bool untaggedOnly;

  /// Album filter (PAGE-ALBUM-DETAIL): exact album name, or the unknown
  /// bucket for tracks without an album tag.
  final String? albumName;
  final bool unknownAlbumOnly;
  final TrackSort sort;

  bool sameCriteria(TrackQuery other) =>
      search == other.search &&
      artistId == other.artistId &&
      unclassifiedOnly == other.unclassifiedOnly &&
      favoritesOnly == other.favoritesOnly &&
      tagGenreRawTag == other.tagGenreRawTag &&
      untaggedOnly == other.untaggedOnly &&
      albumName == other.albumName &&
      unknownAlbumOnly == other.unknownAlbumOnly &&
      sort == other.sort &&
      _sameSet(genreIds, other.genreIds);

  static bool _sameSet(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    final set = a.toSet();
    return b.every(set.contains);
  }
}

class ArtistSummary {
  const ArtistSummary({
    required this.id,
    required this.name,
    required this.trackCount,
    this.artworkRef,
  });

  final String id;
  final String name;
  final int trackCount;

  /// Representative track artwork (first non-empty cover, title order).
  final String? artworkRef;
}

class GenreSummary {
  const GenreSummary({
    required this.id,
    required this.name,
    required this.trackCount,
    required this.isPreset,
    this.representativeTitles = const [],
    this.artworkRefs = const [],
  });

  final String id;
  final String name;
  final int trackCount;
  final bool isPreset;
  final List<String> representativeTitles;
  final List<String?> artworkRefs;
}

/// Id of the untagged raw-tag bucket.
const String untaggedGenreId = 'untagged';

/// One raw-tag genre bucket (PAGE-TAG-GENRES).
///
/// For the untagged bucket [id] is [untaggedGenreId], [name] is '' and [rawTag]
/// is null. For a named genre [id] is 'raw:' + raw tag text, while [name] and
/// [rawTag] are the trimmed raw tag text from the file.
class TagGenreSummary {
  const TagGenreSummary({
    required this.id,
    required this.name,
    this.rawTag,
    required this.trackCount,
    this.representativeTitles = const [],
    this.artworkRefs = const [],
  });

  final String id;
  final String name;
  final String? rawTag;
  final int trackCount;
  final List<String> representativeTitles;

  /// Artwork paths for the first 4 distinct track slots (null for a track
  /// without artwork; positions are never shifted or deduplicated by path).
  final List<String?> artworkRefs;

  bool get isUntagged => id == untaggedGenreId;
}

/// One album bucket (PAGE-ALBUMS); [name] is null for the unknown album.
class AlbumSummary {
  const AlbumSummary({
    required this.name,
    required this.trackCount,
    this.artistNames = const [],
    this.artworkRef,
  });

  final String? name;
  final int trackCount;
  final List<String> artistNames;
  final String? artworkRef;
}

class SourceSnapshot {
  const SourceSnapshot({
    required this.id,
    required this.type,
    required this.uri,
    required this.displayName,
    required this.status,
    required this.trackCount,
    this.grantedAt,
    this.lastSeenAt,
  });

  final String id;
  final String type;
  final String uri;
  final String displayName;
  final String status;
  final int trackCount;
  final DateTime? grantedAt;
  final DateTime? lastSeenAt;
}

class TrackDetail {
  const TrackDetail({
    required this.trackId,
    required this.title,
    required this.artistName,
    required this.availability,
    required this.rawGenreTags,
    required this.effectiveGenreIds,
    required this.effectiveGenreNames,
    required this.hasManualOverride,
    required this.manualGenreIds,
    required this.sourceName,
    required this.sourceType,
    required this.sourceStatus,
    required this.relativePath,
    this.albumName,
    this.durationMs,
    this.mimeType,
    this.container,
    this.codec,
    this.artworkRef,
    this.lyricsText,
    this.lyricsSource,
    this.lyricsFileName,
    this.titleSource = 'embedded',
    this.artistSource = 'embedded',
    this.albumSource = 'embedded',
    this.tagTitle,
    this.tagArtistName,
    this.tagAlbumName,
  });

  final String trackId;
  final String title;
  final String artistName;
  final String availability;

  /// Read-only original tag values, always preserved (AGENTS.md 6).
  final List<String> rawGenreTags;
  final List<String> effectiveGenreIds;
  final List<String> effectiveGenreNames;
  final bool hasManualOverride;
  final List<String> manualGenreIds;
  final String sourceName;
  final String sourceType;
  final String sourceStatus;
  final String relativePath;
  final String? albumName;
  final int? durationMs;
  final String? mimeType;
  final String? container;
  final String? codec;
  final String? artworkRef;
  final String? lyricsText;
  final String? lyricsSource;
  final String? lyricsFileName;

  /// Where the displayed title/artist/album came from: 'embedded' (tag) or
  /// 'manual' (user edit that survives rescans).
  final String titleSource;
  final String artistSource;
  final String albumSource;

  /// Latest scanned tag values, kept even while a manual edit is displayed
  /// so the editor can offer "restore tag value". Null when never scanned
  /// with the current schema (legacy rows) or when the tag has no value.
  final String? tagTitle;
  final String? tagArtistName;
  final String? tagAlbumName;
}

/// Outcome of a manual classification save.
///
/// `changed` is false when the submitted selection already matches what is
/// stored, in which case no row was written (docs/arch/DATA.md 4).
class GenreEditResult {
  const GenreEditResult({required this.trackId, required this.changed, required this.genreIds});

  final String trackId;
  final bool changed;
  final List<String> genreIds;
}

class ScanFailure {
  const ScanFailure({required this.uri, required this.reason, this.fileId});

  final String uri;
  final String reason;
  final String? fileId;

  Map<String, Object> toJson() => {'uri': uri, 'reason': reason, 'fileId': ?fileId};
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
    this.isSuccessful = false,
  });

  final String requestId;
  final int processedCount;
  final int insertedCount;
  final int? totalCount;
  final List<ScanFailure> failures;
  final bool isComplete;
  final bool isCancelled;

  /// True only for an authoritative, non-cancelled platform completion.
  /// A closed stream or caught I/O error is terminal but not successful.
  final bool isSuccessful;
}
