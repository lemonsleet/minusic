import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/library_repository.dart';
import 'package:minusic/features/player/domain/playback_models.dart';

class LibraryPlaybackTrackResolver implements PlaybackTrackResolver {
  LibraryPlaybackTrackResolver(this._libraryRepository);

  final LibraryRepository _libraryRepository;

  @override
  Future<Track?> findById(String trackId) => _libraryRepository.findTrackById(trackId);

  @override
  Future<List<Track>> loadQueue(TrackQuery query) => _libraryRepository.loadTracks(query);
}
