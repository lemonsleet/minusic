import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/features/collections/data/playlist_dao.dart';

export 'package:minusic/features/collections/data/playlist_dao.dart'
    show PlaylistItemView, PlaylistSummary, RemovedPlaylistItem;

/// Single write entry point for playlists (AGENTS.md 4.3). No other layer may
/// insert, reorder or delete playlist rows.
abstract interface class PlaylistRepository {
  Stream<List<PlaylistSummary>> watchPlaylists();
  Stream<List<PlaylistItemView>> watchItems(String playlistId);
  Stream<int> watchItemCount(String playlistId);
  Future<int> count();
  Future<String> createPlaylist(String name);
  Future<void> renamePlaylist(String playlistId, String name);
  Future<void> deletePlaylist(String playlistId);
  Future<String> addTrack(String playlistId, String trackId);
  Future<void> addTracks(String playlistId, List<String> trackIds);
  Future<RemovedPlaylistItem> removeItem(String itemId);
  Future<void> restoreItem(RemovedPlaylistItem removed);
  Future<void> moveItem(String itemId, int targetPosition);
  Future<void> moveItemBefore(String itemId, String? beforeItemId);
}

class DriftPlaylistRepository implements PlaylistRepository {
  DriftPlaylistRepository(this._database);

  final AppDatabase _database;

  @override
  Stream<List<PlaylistSummary>> watchPlaylists() => _database.playlistDao.watchPlaylists();

  @override
  Stream<List<PlaylistItemView>> watchItems(String playlistId) =>
      _database.playlistDao.watchItems(playlistId);

  @override
  Stream<int> watchItemCount(String playlistId) => _database.playlistDao.watchItemCount(playlistId);

  @override
  Future<int> count() => _database.playlistDao.count();

  @override
  Future<String> createPlaylist(String name) => _database.playlistDao.createPlaylist(name);

  @override
  Future<void> renamePlaylist(String playlistId, String name) =>
      _database.playlistDao.renamePlaylist(playlistId, name);

  @override
  Future<void> deletePlaylist(String playlistId) =>
      _database.playlistDao.deletePlaylist(playlistId);

  @override
  Future<String> addTrack(String playlistId, String trackId) =>
      _database.playlistDao.addTrack(playlistId, trackId);

  @override
  Future<void> addTracks(String playlistId, List<String> trackIds) =>
      _database.playlistDao.addTracks(playlistId, trackIds);

  @override
  Future<RemovedPlaylistItem> removeItem(String itemId) => _database.playlistDao.removeItem(itemId);

  @override
  Future<void> restoreItem(RemovedPlaylistItem removed) =>
      _database.playlistDao.restoreItem(removed);

  @override
  Future<void> moveItem(String itemId, int targetPosition) =>
      _database.playlistDao.moveItem(itemId, targetPosition);

  @override
  Future<void> moveItemBefore(String itemId, String? beforeItemId) =>
      _database.playlistDao.moveItemBefore(itemId, beforeItemId);
}

final playlistRepositoryProvider = Provider<PlaylistRepository>(
  (ref) => DriftPlaylistRepository(ref.watch(appDatabaseProvider)),
);

final playlistsProvider = StreamProvider<List<PlaylistSummary>>(
  (ref) => ref.watch(playlistRepositoryProvider).watchPlaylists(),
);
