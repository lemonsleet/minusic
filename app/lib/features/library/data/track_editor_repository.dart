import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/features/library/data/library_models.dart';

class LyricsImport {
  const LyricsImport({required this.fileName, required this.text});

  final String fileName;
  final String text;
}

abstract interface class LyricsFilePicker {
  Future<LyricsImport?> pickLyricsFile();
}

class MethodChannelLyricsFilePicker implements LyricsFilePicker {
  MethodChannelLyricsFilePicker({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('local_music/library');

  final MethodChannel _channel;

  @override
  Future<LyricsImport?> pickLyricsFile() async {
    final result = await _channel.invokeMethod<Map<Object?, Object?>>('pickLyricsFile');
    if (result == null) return null;
    final text = result['text'] as String?;
    if (text == null) return null;
    final name = (result['name'] as String?)?.trim();
    return LyricsImport(fileName: name == null || name.isEmpty ? 'lyrics.lrc' : name, text: text);
  }
}

/// Sentinel for "lyricsText was not passed" in [TrackEditorRepository].
const Object lyricsUnchanged = _LyricsUnchanged();

class _LyricsUnchanged {
  const _LyricsUnchanged();
}

abstract interface class TrackEditorRepository {
  /// Saves manual title/artist/album edits.
  ///
  /// [lyricsText] is tri-state: omit it (or pass null) to leave stored
  /// lyrics untouched, pass an empty/blank string to clear them, pass text
  /// to replace them. Editing only the title or album must never wipe
  /// lyrics as a side effect.
  ///
  /// An empty [artistName], or [restoreArtist] true, reverts the artist to
  /// the latest scanned tag value and marks it embedded again, so future
  /// rescans keep following the tag instead of pinning "未知歌手" forever.
  Future<void> saveTrackEdits({
    required String trackId,
    required String title,
    required String artistName,
    String? albumName,
    String? newArtworkRef,
    Object? lyricsText = lyricsUnchanged,
    String? lyricsSource,
    String? lyricsFileName,
    bool restoreArtist = false,
  });

  /// Reverts only the artist to the scanned tag value, leaving title,
  /// album and lyrics exactly as they are.
  Future<void> restoreArtistFromTag(String trackId);
}

class DriftTrackEditorRepository implements TrackEditorRepository {
  DriftTrackEditorRepository(this._database);

  final AppDatabase _database;

  @override
  Future<void> restoreArtistFromTag(String trackId) async {
    await _database.transaction(() async {
      final track = await (_database.select(
        _database.tracks,
      )..where((row) => row.id.equals(trackId))).getSingleOrNull();
      if (track == null) throw StateError('track_not_found');
      final artistId = await _ensureScannedArtist(track.scannedArtistName);
      await (_database.update(_database.tracks)..where((row) => row.id.equals(trackId))).write(
        TracksCompanion(artistId: Value(artistId), artistSource: const Value('embedded')),
      );
      await _deleteOrphanArtists();
    });
  }

  Future<String> _ensureScannedArtist(String? scannedArtistName) async {
    final name = scannedArtistName == null || scannedArtistName.trim().isEmpty
        ? unknownArtistName
        : displayArtistName(scannedArtistName);
    final artistId = scannedArtistId(name);
    await _database
        .into(_database.artists)
        .insert(
          ArtistsCompanion.insert(
            id: artistId,
            name: name,
            normalizedName: normalizeArtistName(name),
          ),
          mode: InsertMode.insertOrIgnore,
        );
    return artistId;
  }

  Future<void> _deleteOrphanArtists() {
    return _database.customStatement(
      'DELETE FROM artists WHERE id NOT IN (SELECT DISTINCT artist_id FROM tracks WHERE artist_id IS NOT NULL)',
    );
  }

  @override
  Future<void> saveTrackEdits({
    required String trackId,
    required String title,
    required String artistName,
    String? albumName,
    String? newArtworkRef,
    Object? lyricsText = lyricsUnchanged,
    String? lyricsSource,
    String? lyricsFileName,
    bool restoreArtist = false,
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) {
      throw ArgumentError.value(title, 'title', 'Song title cannot be blank');
    }
    final cleanAlbum = _blankToNull(albumName);
    final lyricsPassed = lyricsText is String;
    final cleanLyrics = lyricsPassed ? _cleanLyrics(lyricsText) : null;
    final storedLyricsSource = cleanLyrics == null
        ? null
        : (lyricsSource == 'file' ? 'file' : 'paste');
    final storedFileName = storedLyricsSource == 'file'
        ? _blankToNull(lyricsFileName) ?? 'lyrics.lrc'
        : null;
    final revertArtist = restoreArtist || artistName.trim().isEmpty;
    final cleanArtist = revertArtist ? null : displayArtistName(artistName);

    await _database.transaction(() async {
      final track = await (_database.select(
        _database.tracks,
      )..where((row) => row.id.equals(trackId))).getSingleOrNull();
      if (track == null) throw StateError('track_not_found');

      final String artistId;
      final String artistSource;
      if (revertArtist) {
        artistId = await _ensureScannedArtist(track.scannedArtistName);
        artistSource = 'embedded';
      } else {
        // Dedicated manual-artist namespace is never rewritten by scanner
        // upserts. Keep first-set casing so case variants never rename
        // existing tracks.
        artistId = manualArtistId(cleanArtist!);
        artistSource = 'manual';
        await _database
            .into(_database.artists)
            .insert(
              ArtistsCompanion.insert(
                id: artistId,
                name: cleanArtist,
                normalizedName: normalizeArtistName(cleanArtist),
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }

      await (_database.update(_database.tracks)..where((row) => row.id.equals(trackId))).write(
        TracksCompanion(
          artworkRef: newArtworkRef == null ? const Value.absent() : Value(newArtworkRef),
          title: Value(cleanTitle),
          titleSource: const Value('manual'),
          artistId: Value(artistId),
          artistSource: Value(artistSource),
          albumName: Value(cleanAlbum),
          albumSource: const Value('manual'),
          // Absent lyrics stay absent from the UPDATE entirely.
          lyricsText: lyricsPassed ? Value(cleanLyrics) : const Value.absent(),
          lyricsSource: lyricsPassed ? Value(storedLyricsSource) : const Value.absent(),
          lyricsFileName: lyricsPassed ? Value(storedFileName) : const Value.absent(),
        ),
      );
      await _deleteOrphanArtists();
    });
  }

  static String? _blankToNull(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<void> saveLyrics(String id, String text, String? fileName) async {
    final lyrics = _cleanLyrics(text);
    final updated = await (_database.update(_database.tracks)..where((t) => t.id.equals(id))).write(
      TracksCompanion(
        lyricsText: Value(lyrics),
        lyricsSource: Value(
          lyrics == null
              ? null
              : fileName == null
              ? 'paste'
              : 'file',
        ),
        lyricsFileName: Value(lyrics == null ? null : fileName),
      ),
    );
    if (updated != 1) throw StateError('track_not_found');
  }

  static String? _cleanLyrics(String? value) {
    final normalized = value?.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim() ?? '';
    return normalized.isEmpty ? null : normalized;
  }
}

final lyricsWriterProvider = Provider(
  (ref) => DriftTrackEditorRepository(ref.watch(appDatabaseProvider)).saveLyrics,
);
final lyricsFilePickerProvider = Provider<LyricsFilePicker>(
  (ref) => MethodChannelLyricsFilePicker(),
);

final trackEditorRepositoryProvider = Provider<TrackEditorRepository>(
  (ref) => DriftTrackEditorRepository(ref.watch(appDatabaseProvider)),
);

final lrcTimestampPattern = RegExp(r'\[\d{1,2}:\d{2}(?:\.\d{1,3})?\]');

bool isLrcLyrics(String text) => lrcTimestampPattern.hasMatch(text);

String lyricsPreviewText(String text, {int? maxLines = 4}) {
  final output = <String>[];
  for (final rawLine in text.replaceAll('\r\n', '\n').split('\n')) {
    if (RegExp(r'^\s*\[(ti|ar|al|by|offset|length):', caseSensitive: false).hasMatch(rawLine)) {
      continue;
    }
    final line = rawLine.replaceAll(lrcTimestampPattern, '').trim();
    if (line.isNotEmpty) output.add(line);
    if (maxLines != null && output.length >= maxLines) break;
  }
  return output.join('\n');
}
