import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/features/collections/data/playlist_dao.dart';

abstract interface class PlaylistRepository {
  Stream<List<PlaylistSummary>> watchPlaylists();
  Future<String> createPlaylist(String name);
  Future<void> addTrack(String playlistId, String trackId);
}

class DriftPlaylistRepository implements PlaylistRepository {
  DriftPlaylistRepository(this._database);

  final AppDatabase _database;

  @override
  Stream<List<PlaylistSummary>> watchPlaylists() => _database.playlistDao.watchPlaylists();

  @override
  Future<String> createPlaylist(String name) => _database.playlistDao.createPlaylist(name);

  @override
  Future<void> addTrack(String playlistId, String trackId) =>
      _database.playlistDao.addTrack(playlistId, trackId);
}

final playlistRepositoryProvider = Provider<PlaylistRepository>(
  (ref) => DriftPlaylistRepository(ref.watch(appDatabaseProvider)),
);

final playlistsProvider = StreamProvider<List<PlaylistSummary>>(
  (ref) => ref.watch(playlistRepositoryProvider).watchPlaylists(),
);
