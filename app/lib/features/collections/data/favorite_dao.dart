import 'package:drift/drift.dart';
import 'package:minusic/core/database/app_database.dart';

class FavoriteDao {
  FavoriteDao(this._database);

  final AppDatabase _database;

  Stream<bool> watchFavorite(String trackId) {
    return (_database.select(
      _database.favorites,
    )..where((row) => row.trackId.equals(trackId))).watch().map((rows) => rows.isNotEmpty);
  }

  Future<bool> setFavorite(String trackId, bool favorite, {DateTime? now}) async {
    await _database.transaction(() async {
      if (favorite) {
        await _database
            .into(_database.favorites)
            .insertOnConflictUpdate(
              FavoritesCompanion.insert(
                trackId: trackId,
                addedAt: (now ?? DateTime.now()).millisecondsSinceEpoch,
              ),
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
