import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/library/data/browse_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/library/data/sources_repository.dart';

/// Every list the browse pages share: same filters, same stable ordering.
class TrackListParams {
  const TrackListParams({
    this.search = '',
    this.artistId,
    this.favoritesOnly = false,
    this.albumName,
    this.unknownAlbumOnly = false,
    this.sort = TrackSort.title,
  });

  final String search;
  final String? artistId;
  final bool favoritesOnly;
  final String? albumName;
  final bool unknownAlbumOnly;
  final TrackSort sort;

  TrackListParams copyWith({TrackSort? sort}) => TrackListParams(
    search: search,
    artistId: artistId,
    favoritesOnly: favoritesOnly,
    albumName: albumName,
    unknownAlbumOnly: unknownAlbumOnly,
    sort: sort ?? this.sort,
  );

  TrackQuery toQuery({int limit = 60, TrackCursor? after}) => TrackQuery(
    search: search,
    limit: limit,
    after: after,
    artistId: artistId,
    favoritesOnly: favoritesOnly,
    albumName: albumName,
    unknownAlbumOnly: unknownAlbumOnly,
    sort: sort,
  );

  @override
  bool operator ==(Object other) =>
      other is TrackListParams &&
      other.search == search &&
      other.artistId == artistId &&
      other.favoritesOnly == favoritesOnly &&
      other.albumName == albumName &&
      other.unknownAlbumOnly == unknownAlbumOnly &&
      other.sort == sort;

  @override
  int get hashCode =>
      Object.hash(search, artistId, favoritesOnly, albumName, unknownAlbumOnly, sort);
}

const _pageSize = 60;

/// Keyset paging over one filter (docs/arch/DATA.md 5). A filter change resets the
/// window; a live update from Drift keeps the loaded window size.
class PagedTrackList extends Notifier<AsyncValue<List<Track>>> {
  PagedTrackList(this.params);

  final TrackListParams params;
  StreamSubscription<List<Track>>? _subscription;
  var _loaded = 0;
  var _serial = 0;
  bool _refreshRequested = false;
  bool _canLoadMore = true;
  Future<void>? _refreshFuture;

  @override
  AsyncValue<List<Track>> build() {
    final repository = ref.read(libraryRepositoryProvider);
    final request = ++_serial;
    _loaded = _pageSize;
    _subscription?.cancel();
    ref.onDispose(() => _subscription?.cancel());
    _subscription = repository
        .watchTracks(params.toQuery(limit: _pageSize))
        .listen(
          (rows) {
            if (request != _serial) return;
            if (rows.length >= _pageSize && _loaded > _pageSize) {
              _reload();
            } else {
              state = AsyncData(rows);
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            if (request == _serial) state = AsyncError(error, stackTrace);
          },
        );
    return const AsyncLoading();
  }

  Future<void> loadMore() async {
    if (!canLoadMore()) return;
    _loaded += _pageSize;
    await _reload();
  }

  bool canLoadMore() => _canLoadMore && _refreshFuture == null;

  Future<void> _reload() {
    _refreshRequested = true;
    return _refreshFuture ??= _drain();
  }

  Future<void> _drain() async {
    try {
      do {
        _refreshRequested = false;
        await _loadWindow();
      } while (_refreshRequested);
    } finally {
      _refreshFuture = null;
    }
  }

  Future<void> _loadWindow() async {
    final repository = ref.read(libraryRepositoryProvider);
    final request = _serial;
    final tracks = <Track>[];
    TrackCursor? cursor;
    while (tracks.length < _loaded) {
      final pageLimit = (_loaded - tracks.length).clamp(1, _pageSize);
      final page = await repository
          .watchTracks(params.toQuery(limit: pageLimit, after: cursor))
          .first;
      if (request != _serial) return;
      tracks.addAll(page);
      if (page.length < pageLimit) {
        _canLoadMore = false;
        break;
      }
      _canLoadMore = true;
      cursor = TrackCursor(sortKey: page.last.sortKey, id: page.last.id);
    }
    if (request != _serial) return;
    state = AsyncData(tracks);
  }
}

final pagedTracksProvider = NotifierProvider.autoDispose
    .family<PagedTrackList, AsyncValue<List<Track>>, TrackListParams>(PagedTrackList.new);

final artistsProvider = StreamProvider.autoDispose.family<List<ArtistSummary>, String>(
  (ref, search) => ref.watch(browseRepositoryProvider).watchArtists(search: search),
);

final albumsProvider = StreamProvider.autoDispose<List<AlbumSummary>>(
  (ref) => ref.watch(browseRepositoryProvider).watchAlbums(),
);

final trackDetailProvider = FutureProvider.autoDispose.family<TrackDetail?, String>(
  (ref, trackId) => ref.watch(browseRepositoryProvider).findTrackDetail(trackId),
);

final scanFailuresProvider = FutureProvider<List<ScanFailure>>(
  (ref) => ref.watch(sourcesRepositoryProvider).latestFailures(),
);
