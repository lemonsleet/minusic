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
  Stream<ScanProgress> reconcile(String requestId, String sourceId);

  Future<void> cancelReconcile(String requestId);

  Future<void> removeSource(String sourceId);

  Future<List<ScanFailure>> latestFailures();
}

class DriftSourcesRepository implements SourcesRepository {
  DriftSourcesRepository({required this._database, required this._library});

  static const mediaStoreSourceId = 'media-store';

  final AppDatabase _database;
  final LibraryRepository _library;
  String? _activeRequestId;
  String? _activeSourceId;

  @override
  Stream<List<SourceSnapshot>> watchSources() => _database.libraryDao.watchSources();

  @override
  Stream<ScanProgress> reconcile(String requestId, String sourceId) =>
      _reconcile(requestId, sourceId);

  Stream<ScanProgress> _reconcile(String requestId, String sourceId) async* {
    if (_activeRequestId != null) throw StateError('reconcile_in_progress');
    _activeRequestId = requestId;
    _activeSourceId = sourceId;
    var finalized = false;
    try {
      final snapshots = await watchSources().first;
      final source = snapshots.where((item) => item.id == sourceId).firstOrNull;
      if (source == null) throw StateError('source_not_found');
      await _database.libraryDao.markSourceFilesPending(sourceId);
      ScanProgress? last;
      final events = source.type == 'mediaStore'
          ? _library.scanAllForReconcile(requestId)
          : _library.importSafForReconcile(requestId, [source.uri]);
      await for (final progress in events) {
        last = progress;
        yield progress;
      }
      if (last?.isSuccessful != true) return;
      final preserved = (last?.failures ?? const <ScanFailure>[])
          .map((failure) => failure.fileId)
          .whereType<String>()
          .toSet();
      final lost = await _database.libraryDao.finalizePendingFiles(
        sourceId,
        exceptFileIds: {...preserved, ...last!.filteredFileIds},
      );
      // Failures are preserved, not treated as disappeared: restore their
      // pre-reconcile availability rather than leaving them pending forever.
      await _database.libraryDao.restorePendingFiles(sourceId);
      // A successful full reconcile proves authorization again: clear any
      // revoked/removed state and derive online/partial/offline from the
      // files actually seen. Single-file rescans never reach this path.
      await _database.libraryDao.refreshSourceStatusAfterFullScan(sourceId);
      finalized = true;
      if (lost.isEmpty) return;
      yield ScanProgress(
        requestId: requestId,
        processedCount: last.processedCount,
        insertedCount: last.insertedCount,
        totalCount: last.totalCount,
        filteredCount: last.filteredCount,
        unknownDurationCount: last.unknownDurationCount,
        filteredFileIds: last.filteredFileIds,
        failures: [
          ...last.failures,
          for (final identity in lost) ScanFailure(uri: identity, reason: 'source_offline'),
        ],
        isComplete: true,
        isSuccessful: true,
      );
    } finally {
      if (!finalized) await _database.libraryDao.restorePendingFiles(sourceId);
      if (_activeRequestId == requestId) {
        _activeRequestId = null;
        _activeSourceId = null;
      }
    }
  }

  @override
  Future<void> cancelReconcile(String requestId) async {
    if (_activeRequestId != requestId) return;
    await _library.cancelScan(requestId);
    final sourceId = _activeSourceId;
    if (sourceId != null) await _database.libraryDao.restorePendingFiles(sourceId);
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
