import 'dart:async';

import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/library_platform_gateway.dart';

abstract class LibraryRepository {
  Stream<ScanProgress> scanAll(String requestId);

  /// Reconcile variant: existing availability is left to the sources repository,
  /// which needs the pre-scan pending markers to detect disappeared files.
  Stream<ScanProgress> scanAllForReconcile(String requestId) => scanAll(requestId);
  Stream<ScanProgress> importSaf(String requestId, List<String> uris);

  /// Reconcile variant of [importSaf]: authorization state is left for the
  /// sources repository to clear only after pending files are finalized.
  Stream<ScanProgress> importSafForReconcile(String requestId, List<String> uris) =>
      importSaf(requestId, uris);
  Stream<List<Track>> watchTracks(TrackQuery query);
  Future<List<Track>> loadTracks(TrackQuery query) => watchTracks(query).first;
  Future<Track?> findTrackById(String trackId) async {
    final tracks = await loadTracks(const TrackQuery(limit: 100000));
    for (final track in tracks) {
      if (track.id == trackId) return track;
    }
    return null;
  }

  Stream<Track?> watchTrackById(String trackId) => Stream.fromFuture(findTrackById(trackId));

  Future<List<String>> pickAudioFiles();
  Future<String?> pickAudioDirectory();
  Future<void> cancelScan(String requestId);
  Future<void> setSourceAvailability(String sourceId, String status);
  Future<bool> hasTracks();
  Future<bool> hasMediaIndex() => hasTracks();
  Stream<String> watchChanges();
  Stream<void> get onScanCompleted => const Stream.empty();

  Stream<ScanProgress> retryFailures(String requestId, List<String> uris) =>
      importSaf(requestId, uris);
}

class DriftLibraryRepository implements LibraryRepository {
  DriftLibraryRepository({required this._database, required this._gateway});

  static const _indexed = 'library.mediaStore.indexed';

  @override
  Future<bool> hasMediaIndex() async {
    final source = await (_database.select(
      _database.sources,
    )..where((s) => s.id.equals('media-store'))).getSingleOrNull();
    if (source?.status == 'revoked') return false;
    final marker = await _database.readSetting(_indexed);
    if (marker != null) return marker == 'true';
    // Previous versions already indexed MediaStore but had no explicit flag.
    return source != null &&
        (await (_database.select(_database.scanJobs)
                  ..where((s) => s.status.equals('completed'))
                  ..limit(1))
                .getSingleOrNull()) !=
            null;
  }

  final AppDatabase _database;
  final LibraryPlatformGateway _gateway;
  final _cancelled = <String>{};
  final _latestProgress = <String, ScanProgress>{};
  final _scanCompleted = StreamController<void>.broadcast(sync: true);
  Future<void> _writeQueue = Future.value();

  @override
  Stream<void> get onScanCompleted => _scanCompleted.stream;

  @override
  Stream<ScanProgress> scanAll(String requestId) async* {
    if (!await hasMediaIndex()) await _database.saveSetting(_indexed, 'false');
    yield* _runScan(
      requestId,
      _gateway.scanAll(requestId),
      offlineMissingSourceId: 'media-store',
      clearAuthorizationForSeenSources: true,
    );
  }

  @override
  Stream<ScanProgress> scanAllForReconcile(String requestId) =>
      _runScan(requestId, _gateway.scanAll(requestId));

  @override
  Stream<ScanProgress> importSaf(String requestId, List<String> uris) => _runScan(
    requestId,
    _gateway.importSaf(requestId, uris),
    // Explicitly picking files/directories again is a re-authorization.
    clearAuthorizationForSeenSources: true,
  );

  @override
  Stream<ScanProgress> importSafForReconcile(String requestId, List<String> uris) =>
      _runScan(requestId, _gateway.importSaf(requestId, uris));

  @override
  Stream<ScanProgress> retryFailures(String requestId, List<String> uris) =>
      // Retrying single failed files must not wash the whole source status.
      _runScan(requestId, _gateway.retryFailures(requestId, uris));

  Stream<ScanProgress> _runScan(
    String requestId,
    Stream<ScanEvent> events, {
    String? offlineMissingSourceId,
    bool clearAuthorizationForSeenSources = false,
  }) async* {
    var processed = 0;
    var inserted = 0;
    var filtered = 0;
    var unknownDuration = 0;
    int? total;
    final failures = <ScanFailure>[];
    final seenFileIds = <String>{};
    final filteredFileIds = <String>[];
    final seenSourceIds = <String>{};
    var receivedComplete = false;
    final limitSeconds =
        (int.tryParse(await _database.readSetting('import_min_duration_seconds') ?? '') ?? 0).clamp(
          0,
          120,
        );
    final limitMs = limitSeconds * 1000;
    final filterUnplayable = await _database.readSetting('import_filter_unplayable') != 'false';
    await _database.libraryDao.beginScan(requestId);
    try {
      await for (final event in events) {
        if (event.requestId.isNotEmpty && event.requestId != requestId) continue;
        processed = event.processedCount;
        total = event.totalCount ?? total;
        switch (event.type) {
          case ScanEventType.batch:
            for (final item in event.items) {
              if (_cancelled.contains(requestId)) break;
              seenSourceIds.add(item.source.id);
              if (offlineMissingSourceId != null && item.source.id == offlineMissingSourceId) {
                seenFileIds.add('${item.source.id}:${item.file.externalId}');
              }
              final durationMs = item.metadata.durationMs;
              final tooShort = limitMs > 0 && durationMs != null && durationMs < limitMs;
              final unplayable = filterUnplayable && durationMs == null;
              if (unplayable || tooShort) {
                filtered += 1;
                filteredFileIds.add('${item.source.id}:${item.file.externalId}');
                yield _record(
                  ScanProgress(
                    requestId: requestId,
                    processedCount: processed,
                    insertedCount: inserted,
                    totalCount: total,
                    failures: List.unmodifiable(failures),
                    filteredCount: filtered,
                    unknownDurationCount: unknownDuration,
                    filteredFileIds: List.unmodifiable(filteredFileIds),
                  ),
                );
                continue;
              }
              if (limitMs > 0 && durationMs == null) unknownDuration += 1;
              final write = _writeQueue.then((_) => _database.libraryDao.upsertAudio(item));
              _writeQueue = write.catchError((_) {});
              try {
                await write;
                inserted += 1;
              } catch (error) {
                failures.add(ScanFailure(uri: item.file.uri, reason: '$error'));
              }
              yield _record(
                ScanProgress(
                  requestId: requestId,
                  processedCount: processed,
                  insertedCount: inserted,
                  totalCount: total,
                  failures: List.unmodifiable(failures),
                  filteredCount: filtered,
                  unknownDurationCount: unknownDuration,
                  filteredFileIds: List.unmodifiable(filteredFileIds),
                ),
              );
            }
          case ScanEventType.failure:
            final failure = event.failure;
            if (failure != null) failures.add(failure);
            if (failure?.fileId != null && offlineMissingSourceId != null) {
              seenFileIds.add(failure!.fileId!);
            }
            yield _record(
              ScanProgress(
                requestId: requestId,
                processedCount: processed,
                insertedCount: inserted,
                totalCount: total,
                failures: List.unmodifiable(failures),
                filteredCount: filtered,
                unknownDurationCount: unknownDuration,
                filteredFileIds: List.unmodifiable(filteredFileIds),
              ),
            );
          case ScanEventType.complete:
            receivedComplete = true;
            final result = _record(
              ScanProgress(
                requestId: requestId,
                processedCount: processed,
                insertedCount: inserted,
                totalCount: total,
                failures: List.unmodifiable(failures),
                filteredCount: filtered,
                unknownDurationCount: unknownDuration,
                filteredFileIds: List.unmodifiable(filteredFileIds),
                isComplete: true,
                isCancelled: event.isCancelled || _cancelled.contains(requestId),
                isSuccessful:
                    event.isSuccessful && !event.isCancelled && !_cancelled.contains(requestId),
              ),
            );
            await _database.libraryDao.completeScan(requestId, result);
            if (offlineMissingSourceId != null &&
                result.isSuccessful &&
                !_cancelled.contains(requestId) &&
                result.totalCount != null) {
              final changed = await _database.libraryDao.markUnseenFilesOffline(
                offlineMissingSourceId,
                seenFileIds,
                isCancelled: () => _cancelled.contains(requestId),
              );
              if (_cancelled.contains(requestId)) {
                await _database.libraryDao.restoreFilesAvailable(changed);
              }
            }
            if (clearAuthorizationForSeenSources &&
                result.isSuccessful &&
                !_cancelled.contains(requestId)) {
              for (final sourceId in seenSourceIds) {
                await _database.libraryDao.refreshSourceStatusAfterFullScan(sourceId);
              }
            }
            if (offlineMissingSourceId == 'media-store' &&
                result.isSuccessful &&
                !_cancelled.contains(requestId)) {
              await _database.saveSetting(_indexed, 'true');
            }
            if (result.isSuccessful &&
                !_cancelled.contains(requestId) &&
                !_scanCompleted.isClosed) {
              _scanCompleted.add(null);
            }
            yield result;
        }
      }
      if (!receivedComplete) {
        receivedComplete = true;
        final result = _record(
          ScanProgress(
            requestId: requestId,
            processedCount: processed,
            insertedCount: inserted,
            totalCount: total,
            failures: List.unmodifiable(failures),
            filteredCount: filtered,
            unknownDurationCount: unknownDuration,
            filteredFileIds: List.unmodifiable(filteredFileIds),
            isComplete: true,
            isCancelled: _cancelled.contains(requestId),
          ),
        );
        await _database.libraryDao.completeScan(requestId, result);
        yield result;
      }
    } catch (error) {
      receivedComplete = true;
      failures.add(ScanFailure(uri: '', reason: '$error'));
      final result = _record(
        ScanProgress(
          requestId: requestId,
          processedCount: processed,
          insertedCount: inserted,
          totalCount: total,
          failures: List.unmodifiable(failures),
          filteredCount: filtered,
          unknownDurationCount: unknownDuration,
          filteredFileIds: List.unmodifiable(filteredFileIds),
          isComplete: true,
        ),
      );
      await _database.libraryDao.completeScan(requestId, result);
      yield result;
    } finally {
      if (!receivedComplete) {
        final previous = _latestProgress[requestId];
        await _database.libraryDao.completeScan(
          requestId,
          ScanProgress(
            requestId: requestId,
            processedCount: previous?.processedCount ?? 0,
            insertedCount: previous?.insertedCount ?? 0,
            totalCount: previous?.totalCount,
            failures: previous?.failures ?? const [],
            filteredCount: previous?.filteredCount ?? 0,
            unknownDurationCount: previous?.unknownDurationCount ?? 0,
            filteredFileIds: previous?.filteredFileIds ?? const [],
            isComplete: true,
            isCancelled: true,
          ),
        );
      }
      _latestProgress.remove(requestId);
    }
  }

  ScanProgress _record(ScanProgress progress) {
    _latestProgress[progress.requestId] = progress;
    return progress;
  }

  @override
  Stream<List<Track>> watchTracks(TrackQuery query) => _database.libraryDao.watchTracks(query);

  @override
  Future<List<Track>> loadTracks(TrackQuery query) => _database.libraryDao.loadTracks(query);

  @override
  Future<Track?> findTrackById(String trackId) => _database.libraryDao.findTrackById(trackId);

  @override
  Stream<Track?> watchTrackById(String trackId) => _database.libraryDao.watchTrackById(trackId);

  @override
  Future<List<String>> pickAudioFiles() => _gateway.pickAudioFiles();

  @override
  Future<String?> pickAudioDirectory() => _gateway.pickAudioDirectory();

  @override
  Future<void> cancelScan(String requestId) async {
    _cancelled.add(requestId);
    await _gateway.cancelScan(requestId);
    await _writeQueue;
    final previous = _latestProgress[requestId];
    await _database.libraryDao.completeScan(
      requestId,
      ScanProgress(
        requestId: requestId,
        processedCount: previous?.processedCount ?? 0,
        insertedCount: previous?.insertedCount ?? 0,
        totalCount: previous?.totalCount,
        failures: previous?.failures ?? const [],
        filteredCount: previous?.filteredCount ?? 0,
        unknownDurationCount: previous?.unknownDurationCount ?? 0,
        filteredFileIds: previous?.filteredFileIds ?? const [],
        isComplete: true,
        isCancelled: true,
      ),
    );
  }

  @override
  Future<void> setSourceAvailability(String sourceId, String status) =>
      _database.libraryDao.setSourceAvailability(sourceId, status);

  @override
  Future<bool> hasTracks() => _database.libraryDao.hasTracks();

  @override
  Stream<String> watchChanges() => _gateway.watchChanges();
}
