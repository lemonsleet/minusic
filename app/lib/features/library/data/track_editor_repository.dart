import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';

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

abstract interface class TrackEditorRepository {
  Future<void> saveTrackEdits({
    required String trackId,
    required String title,
    required String artistName,
    String? albumName,
    String? lyricsText,
    String? lyricsSource,
    String? lyricsFileName,
  });
}

class DriftTrackEditorRepository implements TrackEditorRepository {
  DriftTrackEditorRepository(this._database);

  final AppDatabase _database;

  @override
  Future<void> saveTrackEdits({
    required String trackId,
    required String title,
    required String artistName,
    String? albumName,
    String? lyricsText,
    String? lyricsSource,
    String? lyricsFileName,
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) {
      throw ArgumentError.value(title, 'title', 'Song title cannot be blank');
    }
    final cleanArtist = artistName.trim().isEmpty ? '未知歌手' : artistName.trim();
    final cleanAlbum = _blankToNull(albumName);
    final cleanLyrics = _cleanLyrics(lyricsText);
    final storedLyricsSource = cleanLyrics == null
        ? null
        : (lyricsSource == 'file' ? 'file' : 'paste');
    final storedFileName = storedLyricsSource == 'file'
        ? _blankToNull(lyricsFileName) ?? 'lyrics.lrc'
        : null;
    final normalizedArtist = cleanArtist.toLowerCase();

    await _database.transaction(() async {
      final track = await (_database.select(
        _database.tracks,
      )..where((row) => row.id.equals(trackId))).getSingleOrNull();
      if (track == null) throw StateError('track_not_found');

      // Dedicated manual-artist namespace is never rewritten by scanner upserts.
      final artistId = 'manual-artist:$normalizedArtist';
      // Keep first-set casing so case variants never rename existing tracks.
      await _database
          .into(_database.artists)
          .insert(
            ArtistsCompanion.insert(
              id: artistId,
              name: cleanArtist,
              normalizedName: normalizedArtist,
            ),
            mode: InsertMode.insertOrIgnore,
          );

      await (_database.update(_database.tracks)..where((row) => row.id.equals(trackId))).write(
        TracksCompanion(
          title: Value(cleanTitle),
          titleSource: const Value('manual'),
          artistId: Value(artistId),
          artistSource: const Value('manual'),
          albumName: Value(cleanAlbum),
          albumSource: const Value('manual'),
          lyricsText: Value(cleanLyrics),
          lyricsSource: Value(storedLyricsSource),
          lyricsFileName: Value(storedFileName),
        ),
      );
      // Remove artist rows no longer referenced by any track.
      await _database.customStatement(
        'DELETE FROM artists WHERE id NOT IN (SELECT DISTINCT artist_id FROM tracks WHERE artist_id IS NOT NULL)',
      );
    });
  }

  static String? _blankToNull(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  static String? _cleanLyrics(String? value) {
    final normalized = value?.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim() ?? '';
    return normalized.isEmpty ? null : normalized;
  }
}

final lyricsFilePickerProvider = Provider<LyricsFilePicker>(
  (ref) => MethodChannelLyricsFilePicker(),
);

final trackEditorRepositoryProvider = Provider<TrackEditorRepository>(
  (ref) => DriftTrackEditorRepository(ref.watch(appDatabaseProvider)),
);

final lrcTimestampPattern = RegExp(r'\[\d{1,2}:\d{2}(?:\.\d{1,3})?\]');

bool isLrcLyrics(String text) => lrcTimestampPattern.hasMatch(text);

String lyricsPreviewText(String text, {int maxLines = 4}) {
  final output = <String>[];
  for (final rawLine in text.replaceAll('\r\n', '\n').split('\n')) {
    if (RegExp(r'^\s*\[(ti|ar|al|by|offset|length):', caseSensitive: false).hasMatch(rawLine)) {
      continue;
    }
    final line = rawLine.replaceAll(lrcTimestampPattern, '').trim();
    if (line.isNotEmpty) output.add(line);
    if (output.length >= maxLines) break;
  }
  return output.join('\n');
}
