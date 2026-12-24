import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/features/collections/data/favorite_dao.dart';

export 'package:minusic/features/collections/data/favorite_dao.dart' show FavoriteEntry;

/// Single write entry point for favorites (AGENTS.md 4.3).
abstract interface class FavoriteRepository {
  Stream<bool> watchFavorite(String trackId);
  Stream<Set<String>> watchFavoriteIds();
  Stream<List<FavoriteEntry>> watchFavoriteTracks();
  Future<int> count();
  Future<bool> setFavorite(String trackId, bool favorite);
  Future<bool> toggleFavorite(String trackId);
}

class DriftFavoriteRepository implements FavoriteRepository {
  DriftFavoriteRepository(this._database);

  final AppDatabase _database;

  @override
  Stream<bool> watchFavorite(String trackId) => _database.favoriteDao.watchFavorite(trackId);

  @override
  Stream<Set<String>> watchFavoriteIds() => _database.favoriteDao.watchFavoriteIds();

  @override
  Stream<List<FavoriteEntry>> watchFavoriteTracks() => _database.favoriteDao.watchFavoriteTracks();

  @override
  Future<int> count() => _database.favoriteDao.count();

  @override
  Future<bool> setFavorite(String trackId, bool favorite) =>
      _database.favoriteDao.setFavorite(trackId, favorite);

  @override
  Future<bool> toggleFavorite(String trackId) => _database.favoriteDao.toggleFavorite(trackId);
}

final favoriteRepositoryProvider = Provider<FavoriteRepository>(
  (ref) => DriftFavoriteRepository(ref.watch(appDatabaseProvider)),
);

final favoriteIdsProvider = StreamProvider<Set<String>>(
  (ref) => ref.watch(favoriteRepositoryProvider).watchFavoriteIds(),
);

final favoritesProvider = StreamProvider<List<FavoriteEntry>>(
  (ref) => ref.watch(favoriteRepositoryProvider).watchFavoriteTracks(),
);
