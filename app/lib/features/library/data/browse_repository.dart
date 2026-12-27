import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/features/library/data/library_models.dart';

/// Read side of browsing: artists, track detail and the counts each page shows.
abstract interface class BrowseRepository {
  Stream<List<ArtistSummary>> watchArtists({String search});
  Stream<List<TagGenreSummary>> watchTagGenres();
  Stream<List<AlbumSummary>> watchAlbums();
  Future<TrackDetail?> findTrackDetail(String trackId);
  Future<List<Track>> loadArtistTracks(String artistId, {int limit});
}

class DriftBrowseRepository implements BrowseRepository {
  DriftBrowseRepository(this._database);

  final AppDatabase _database;

  @override
  Stream<List<ArtistSummary>> watchArtists({String search = ''}) =>
      _database.libraryDao.watchArtists(search: search);

  @override
  Stream<List<TagGenreSummary>> watchTagGenres() => _database.libraryDao.watchTagGenres();

  @override
  Stream<List<AlbumSummary>> watchAlbums() => _database.libraryDao.watchAlbums();

  @override
  Future<TrackDetail?> findTrackDetail(String trackId) =>
      _database.libraryDao.findTrackDetail(trackId);

  @override
  Future<List<Track>> loadArtistTracks(String artistId, {int limit = 500}) =>
      _database.libraryDao.loadTracks(TrackQuery(artistId: artistId, limit: limit));
}

final browseRepositoryProvider = Provider<BrowseRepository>(
  (ref) => DriftBrowseRepository(ref.watch(appDatabaseProvider)),
);
