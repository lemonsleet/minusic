import 'package:drift/drift.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/library/data/library_models.dart';

/// A favorited track joined with what the favorites page needs, including
/// tracks whose source is offline (they stay visible, per PAGES.md).
class FavoriteEntry {
  const FavoriteEntry({
    required this.trackId,
    required this.title,
    required this.artistName,
    required this.uri,
    required this.addedAt,
    required this.availability,
    this.artworkRef,
  });

  final String trackId;
  final String title;
  final String artistName;
  final String uri;
  final DateTime addedAt;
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

class FavoriteDao {
  FavoriteDao(this._database);

  final AppDatabase _database;

  Stream<bool> watchFavorite(String trackId) {
    return (_database.select(
      _database.favorites,
    )..where((row) => row.trackId.equals(trackId))).watch().map((rows) => rows.isNotEmpty);
  }

  /// One stream for every list page: which track ids are currently favorited.
  Stream<Set<String>> watchFavoriteIds() {
    return _database
        .customSelect('SELECT track_id FROM favorites', readsFrom: {_database.favorites})
        .watch()
        .map((rows) => rows.map((row) => row.read<String>('track_id')).toSet());
  }

  Stream<List<FavoriteEntry>> watchFavoriteTracks({int limit = 500}) {
    return _database
        .customSelect(
          '''
          SELECT fav.track_id, fav.added_at, t.title, a.name AS artist_name,
                 f.uri, f.availability, t.artwork_ref
          FROM favorites fav
          JOIN tracks t ON t.id = fav.track_id
          JOIN audio_files f ON f.id = t.primary_file_id
          LEFT JOIN artists a ON a.id = t.artist_id
          ORDER BY fav.added_at DESC, fav.track_id ASC
          LIMIT ?
          ''',
          variables: [Variable.withInt(limit)],
          readsFrom: {
            _database.favorites,
            _database.tracks,
            _database.audioFiles,
            _database.artists,
          },
        )
        .watch()
        .map(
          (rows) => rows
              .map(
                (row) => FavoriteEntry(
                  trackId: row.read<String>('track_id'),
                  title: row.read<String>('title'),
                  artistName: row.read<String?>('artist_name') ?? '',
                  uri: row.read<String>('uri'),
                  addedAt: DateTime.fromMillisecondsSinceEpoch(row.read<int>('added_at')),
                  availability: row.read<String>('availability'),
                  artworkRef: row.read<String?>('artwork_ref'),
                ),
              )
              .toList(),
        );
  }

  Future<bool> setFavorite(
    String trackId,
    bool favorite, {
    DateTime? now,
    DateTime? addedAt,
  }) async {
    await _database.transaction(() async {
      if (favorite) {
        await _database
            .into(_database.favorites)
            .insert(
              FavoritesCompanion.insert(
                trackId: trackId,
                addedAt: (addedAt ?? now ?? DateTime.now()).millisecondsSinceEpoch,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      } else {
        await (_database.delete(
          _database.favorites,
        )..where((row) => row.trackId.equals(trackId))).go();
      }
    });
    return favorite;
  }

  Future<bool> toggleFavorite(String trackId, {DateTime? now}) async {
    return _database.transaction(() async {
      final current = await isFavorite(trackId);
      if (current) {
        await (_database.delete(
          _database.favorites,
        )..where((row) => row.trackId.equals(trackId))).go();
        return false;
      }
      await _database
          .into(_database.favorites)
          .insert(
            FavoritesCompanion.insert(
              trackId: trackId,
              addedAt: (now ?? DateTime.now()).millisecondsSinceEpoch,
            ),
          );
      return true;
    });
  }

  Future<DateTime?> favoriteAddedAt(String trackId) async {
    final row = await (_database.select(
      _database.favorites,
    )..where((item) => item.trackId.equals(trackId))).getSingleOrNull();
    return row == null ? null : DateTime.fromMillisecondsSinceEpoch(row.addedAt);
  }

  Future<bool> isFavorite(String trackId) async {
    final row = await (_database.select(
      _database.favorites,
    )..where((row) => row.trackId.equals(trackId))).getSingleOrNull();
    return row != null;
  }

  Future<int> count() async {
    final count = _database.favorites.trackId.count();
    final row = await (_database.selectOnly(_database.favorites)..addColumns([count])).getSingle();
    return row.read(count) ?? 0;
  }
}
