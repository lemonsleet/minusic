import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';

abstract interface class FavoriteRepository {
  Stream<bool> watchFavorite(String trackId);
  Future<bool> setFavorite(String trackId, bool favorite);
  Future<bool> toggleFavorite(String trackId);
}

class DriftFavoriteRepository implements FavoriteRepository {
  DriftFavoriteRepository(this._database);

  final AppDatabase _database;

  @override
  Stream<bool> watchFavorite(String trackId) => _database.favoriteDao.watchFavorite(trackId);

  @override
  Future<bool> setFavorite(String trackId, bool favorite) =>
      _database.favoriteDao.setFavorite(trackId, favorite);

  @override
  Future<bool> toggleFavorite(String trackId) => _database.favoriteDao.toggleFavorite(trackId);
}

final favoriteRepositoryProvider = Provider<FavoriteRepository>(
  (ref) => DriftFavoriteRepository(ref.watch(appDatabaseProvider)),
);
