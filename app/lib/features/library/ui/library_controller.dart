import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/features/library/data/library_channel_gateway.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/library_platform_gateway.dart';
import 'package:minusic/features/library/data/library_repository.dart';

final libraryPlatformGatewayProvider = Provider<LibraryPlatformGateway>(
  (ref) => MethodChannelLibraryGateway(),
);

final liveTrackProvider = StreamProvider.autoDispose.family<Track?, String>(
  (ref, trackId) => ref.watch(libraryRepositoryProvider).watchTrackById(trackId),
);

final libraryRepositoryProvider = Provider<LibraryRepository>(
  (ref) => DriftLibraryRepository(
    database: ref.watch(appDatabaseProvider),
    gateway: ref.watch(libraryPlatformGatewayProvider),
  ),
);

final hasTracksProvider = FutureProvider<bool>(
  (ref) => ref.watch(libraryRepositoryProvider).hasTracks(),
);

final mediaIndexProvider = FutureProvider<bool>(
  (ref) => ref.watch(libraryRepositoryProvider).hasMediaIndex(),
);

final libraryChangesProvider = StreamProvider<String>(
  (ref) => ref.watch(libraryRepositoryProvider).watchChanges(),
);

final tracksProvider = NotifierProvider<TrackListController, AsyncValue<List<Track>>>(
  TrackListController.new,
);

class TrackListController extends Notifier<AsyncValue<List<Track>>> {
  static const _pageSize = 100;
  StreamSubscription<List<Track>>? _subscription;
  var _limit = _pageSize;
  var _refreshRequested = false;
  Future<void>? _refreshFuture;

  @override
  AsyncValue<List<Track>> build() {
    _subscription = ref
        .read(libraryRepositoryProvider)
        .watchTracks(const TrackQuery())
        .listen(
          (tracks) {
            if (_limit == _pageSize) {
              state = AsyncData(tracks);
            } else {
              refresh();
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            state = AsyncError(error, stackTrace);
          },
        );
    ref.onDispose(() => _subscription?.cancel());
    return const AsyncLoading();
  }

  Future<void> refresh() {
    _refreshRequested = true;
    return _refreshFuture ??= _drainRefreshes();
  }

  Future<void> _drainRefreshes() async {
    try {
      do {
        _refreshRequested = false;
        await _reload();
      } while (_refreshRequested);
    } finally {
      _refreshFuture = null;
    }
  }

  Future<void> _reload() async {
    final repository = ref.read(libraryRepositoryProvider);
    final tracks = <Track>[];
    TrackCursor? cursor;
    while (tracks.length < _limit) {
      final pageLimit = (_limit - tracks.length).clamp(1, _pageSize);
      final page = await repository.watchTracks(TrackQuery(limit: pageLimit, after: cursor)).first;
      tracks.addAll(page);
      if (page.length < pageLimit) break;
      final last = page.last;
      cursor = TrackCursor(sortKey: last.sortKey, id: last.id);
    }
    state = AsyncData(tracks);
  }

  Future<void> loadMore() async {
    _limit += _pageSize;
    await refresh();
  }
}

class LibraryState {
  const LibraryState({this.progress, this.error});

  final ScanProgress? progress;
  final String? error;

  bool get isScanning => progress != null && !progress!.isComplete;
}

final libraryControllerProvider = NotifierProvider<LibraryController, LibraryState>(
  LibraryController.new,
);

class LibraryController extends Notifier<LibraryState> {
  StreamSubscription<ScanProgress>? _subscription;
  Future<void> _queue = Future.value();
  var _serial = 0;
  var _disposed = false;
  var _operationGeneration = 0;
  String? _activeRequestId;
  String? _activeOperation;

  @override
  LibraryState build() {
    final repository = ref.read(libraryRepositoryProvider);
    ref.onDispose(() {
      _disposed = true;
      _operationGeneration += 1;
      final requestId = _activeRequestId;
      if (requestId != null) {
        unawaited(repository.cancelScan(requestId));
      }
      unawaited(_subscription?.cancel());
    });
    return const LibraryState();
  }

  Future<void> scanAll() => _enqueue(
    (requestId) => ref.read(libraryRepositoryProvider).scanAll(requestId),
    operation: 'mediaStore',
  );

  Future<void> importFiles({void Function(ScanProgress result)? onComplete}) async {
    final generation = ++_operationGeneration;
    try {
      final uris = await ref.read(libraryRepositoryProvider).pickAudioFiles();
      if (_disposed || generation != _operationGeneration) return;
      if (uris.isEmpty) return;
      await _enqueue(
        (requestId) => ref.read(libraryRepositoryProvider).importSaf(requestId, uris),
        replace: true,
        generation: generation,
        onComplete: onComplete,
      );
    } catch (error) {
      if (!_disposed && generation == _operationGeneration) {
        state = LibraryState(progress: state.progress, error: '$error');
      }
    }
  }

  Future<void> importDirectory({void Function(ScanProgress result, String uri)? onComplete}) async {
    final generation = ++_operationGeneration;
    try {
      final uri = await ref.read(libraryRepositoryProvider).pickAudioDirectory();
      if (_disposed || generation != _operationGeneration) return;
      if (uri == null || uri.isEmpty) return;
      await _enqueue(
        (requestId) => ref.read(libraryRepositoryProvider).importSaf(requestId, [uri]),
        replace: true,
        generation: generation,
        onComplete: onComplete == null ? null : (result) => onComplete(result, uri),
      );
    } catch (error) {
      if (!_disposed && generation == _operationGeneration) {
        state = LibraryState(progress: state.progress, error: '$error');
      }
    }
  }

  Future<void> retryFailures() async {
    final uris = state.progress?.failures
        .map((failure) => failure.uri)
        .where((uri) => uri.isNotEmpty)
        .toList();
    if (uris == null || uris.isEmpty) return;
    await _enqueue(
      (requestId) => ref.read(libraryRepositoryProvider).retryFailures(requestId, uris),
      replace: true,
    );
  }

  Future<void> cancel() {
    final operation = _queue.then((_) => _cancelActive());
    _queue = operation.catchError((_) {});
    return operation;
  }

  Future<void> _cancelActive() async {
    final requestId = _activeRequestId;
    _activeRequestId = null;
    _activeOperation = null;
    if (requestId != null) {
      await ref.read(libraryRepositoryProvider).cancelScan(requestId);
      await _subscription?.cancel();
    }
  }

  Future<void> _enqueue(
    Stream<ScanProgress> Function(String requestId) start, {
    bool replace = false,
    String? operation,
    int? generation,
    void Function(ScanProgress progress)? onComplete,
  }) {
    final queued = _queue.then(
      (_) => _start(
        start,
        replace: replace,
        operation: operation,
        generation: generation,
        onComplete: onComplete,
      ),
    );
    _queue = queued.catchError((_) {});
    return queued;
  }

  Future<void> _start(
    Stream<ScanProgress> Function(String requestId) start, {
    bool replace = false,
    String? operation,
    int? generation,
    void Function(ScanProgress progress)? onComplete,
  }) async {
    if (_disposed) return;
    if (generation != null && generation != _operationGeneration) return;
    if (!replace &&
        _activeRequestId != null &&
        _activeOperation == 'mediaStore' &&
        state.progress?.isComplete != true) {
      // Do not cancel a healthy in-flight scan just because another lifecycle or
      // observer signal asked for the same work again.
      return;
    }
    if (generation == null) _operationGeneration += 1;
    final previousRequestId = _activeRequestId;
    _activeRequestId = null;
    if (previousRequestId != null) {
      await ref.read(libraryRepositoryProvider).cancelScan(previousRequestId);
      unawaited(_subscription?.cancel());
    }
    if (_disposed) return;
    if (generation != null && generation != _operationGeneration) return;
    final requestId = 'scan-${DateTime.now().microsecondsSinceEpoch}-${_serial++}';
    _activeRequestId = requestId;
    _activeOperation = operation ?? (replace ? 'saf' : 'mediaStore');
    state = const LibraryState();
    var completeNotified = false;
    try {
      _subscription = start(requestId).listen(
        (progress) {
          if (_activeRequestId != requestId || _disposed) return;
          if (_activeOperation == 'mediaStore' &&
              progress.isComplete &&
              progress.isSuccessful &&
              !progress.isCancelled) {
            ref.invalidate(mediaIndexProvider);
          }
          state = LibraryState(progress: progress);
          if (progress.isComplete && !completeNotified) {
            completeNotified = true;
            onComplete?.call(progress);
          }
        },
        onError: (Object error) {
          if (_activeRequestId == requestId && !_disposed) {
            _activeRequestId = null;
            _activeOperation = null;
            state = LibraryState(progress: state.progress, error: '$error');
          }
        },
        onDone: () {
          if (_activeRequestId == requestId) {
            _activeRequestId = null;
            _activeOperation = null;
          }
        },
      );
    } catch (error) {
      if (_activeRequestId == requestId && !_disposed) {
        _activeRequestId = null;
        _activeOperation = null;
        state = LibraryState(progress: state.progress, error: '$error');
      }
    }
  }
}
