import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/library_repository.dart';
import 'package:minusic/features/library/ui/library_controller.dart';

/// Source states and the recovery paths required by PAGE-SOURCES.
///
/// Owning module is features/library/data (docs/arch/API.yaml). It never
/// deletes audio files: an unavailable source keeps its tracks, favorites,
/// playlists and history as references.
abstract interface class SourcesRepository {
  Stream<List<SourceSnapshot>> watchSources();

  /// Re-reads the platform source and marks files it no longer reports offline.
  Stream<ScanProgress> reconcile(String requestId);

  Future<void> removeSource(String sourceId);

  Future<List<ScanFailure>> latestFailures();
}

class DriftSourcesRepository implements SourcesRepository {
  DriftSourcesRepository({required AppDatabase database, required LibraryRepository library})
    : _database = database,
      _library = library;

  static const mediaStoreSourceId = 'media-store';

  final AppDatabase _database;
  final LibraryRepository _library;

  @override
  Stream<List<SourceSnapshot>> watchSources() => _database.libraryDao.watchSources();

  @override
  Stream<ScanProgress> reconcile(String requestId) => _reconcile(requestId);

  Stream<ScanProgress> _reconcile(String requestId) async* {
    await _database.libraryDao.markSourceFilesPending(mediaStoreSourceId);
    ScanProgress? last;
    await for (final progress in _library.scanAllForReconcile(requestId)) {
      last = progress;
      yield progress;
    }
    final lost = await _database.libraryDao.finalizePendingFiles(mediaStoreSourceId);
    if (last != null && lost.isEmpty && last.isComplete) yield last;
    if (lost.isNotEmpty) {
      yield ScanProgress(
        requestId: requestId,
        processedCount: last?.processedCount ?? 0,
        insertedCount: last?.insertedCount ?? 0,
        totalCount: last?.totalCount,
        failures: [
          ...?last?.failures,
          for (final identity in lost) ScanFailure(uri: identity, reason: 'source_offline'),
        ],
        isComplete: true,
      );
    }
  }

  @override
  Future<void> removeSource(String sourceId) => _database.libraryDao.removeSource(sourceId);

  @override
  Future<List<ScanFailure>> latestFailures() => _database.libraryDao.latestScanFailures();
}

final sourcesRepositoryProvider = Provider<SourcesRepository>(
  (ref) => DriftSourcesRepository(
    database: ref.watch(appDatabaseProvider),
    library: ref.watch(libraryRepositoryProvider),
  ),
);

final sourcesProvider = StreamProvider<List<SourceSnapshot>>(
  (ref) => ref.watch(sourcesRepositoryProvider).watchSources(),
);
