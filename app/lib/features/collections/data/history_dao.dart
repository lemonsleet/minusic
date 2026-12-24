import 'package:drift/drift.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/library/data/library_models.dart';

/// One played track as shown on the recent page: the newest qualifying play
/// of a track, joined with the track row so offline tracks stay visible.
class HistoryEntry {
  const HistoryEntry({
    required this.trackId,
    required this.title,
    required this.artistName,
    required this.uri,
    required this.playedAt,
    required this.availability,
    this.artworkRef,
  });

  final String trackId;
  final String title;
  final String artistName;
  final String uri;
  final DateTime playedAt;
  final String availability;
  final String? artworkRef;

  Track toTrack() => Track(
    id: trackId,
    title: title,
    artistName: artistName,
    uri: uri,
    availability: availability,
    artworkRef: artworkRef,
  );
}

class HistoryDao {
  HistoryDao(this._database);

  final AppDatabase _database;

  Future<void> record({
    required String trackId,
    required DateTime playedAt,
    required int listenedMs,
  }) {
    return _database
        .into(_database.playHistory)
        .insert(
          PlayHistoryCompanion.insert(
            trackId: trackId,
            playedAt: playedAt.millisecondsSinceEpoch,
            listenedMs: Value(listenedMs),
          ),
        );
  }

  /// Deduplicated by track: one row per track using its most recent play.
  Stream<List<HistoryEntry>> watchRecent({int limit = 500}) {
    return _database
        .customSelect(
          '''
          WITH ranked AS (
            SELECT h.*, ROW_NUMBER() OVER (
              PARTITION BY h.track_id ORDER BY h.played_at DESC, h.id DESC
            ) AS position
            FROM play_history h
          )
          SELECT h.track_id, h.played_at, t.title, a.name AS artist_name,
                 f.uri, f.availability, t.artwork_ref
          FROM ranked h
          JOIN tracks t ON t.id = h.track_id
          JOIN audio_files f ON f.id = t.primary_file_id
          LEFT JOIN artists a ON a.id = t.artist_id
          WHERE h.position = 1
          ORDER BY h.played_at DESC, h.id DESC
          LIMIT ?
          ''',
          variables: [Variable.withInt(limit)],
          readsFrom: {
            _database.playHistory,
            _database.tracks,
            _database.audioFiles,
            _database.artists,
          },
        )
        .watch()
        .map(
          (rows) => rows
              .map(
                (row) => HistoryEntry(
                  trackId: row.read<String>('track_id'),
                  title: row.read<String>('title'),
                  artistName: row.read<String?>('artist_name') ?? '',
                  uri: row.read<String>('uri'),
                  playedAt: DateTime.fromMillisecondsSinceEpoch(row.read<int>('played_at')),
                  availability: row.read<String>('availability'),
                  artworkRef: row.read<String?>('artwork_ref'),
                ),
              )
              .toList(),
        );
  }

  Future<int> countTracks() async {
    final row = await _database
        .customSelect('SELECT COUNT(DISTINCT track_id) AS total FROM play_history')
        .getSingle();
    return row.read<int>('total');
  }

  Future<DateTime?> lastPlayedAt(String trackId) async {
    final row = await _database
        .customSelect(
          'SELECT MAX(played_at) AS latest FROM play_history WHERE track_id = ?',
          variables: [Variable.withString(trackId)],
        )
        .getSingle();
    final value = row.read<int?>('latest');
    return value == null ? null : DateTime.fromMillisecondsSinceEpoch(value);
  }

  Future<int> clearAll() async {
    return _database.delete(_database.playHistory).go();
  }
}
