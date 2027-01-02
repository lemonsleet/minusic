import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/library_platform_gateway.dart';
import 'package:minusic/features/library/data/library_repository.dart';
import 'package:minusic/features/library/data/sources_repository.dart';

import '../fixtures.dart';

class FakeGateway extends LibraryPlatformGateway {
  FakeGateway(this.events);

  final List<ScanEvent> events;
  final scanAllCalls = <String>[];
  final importSafCalls = <List<String>>[];
  final cancelCalls = <String>[];
  Stream<ScanEvent> Function(String requestId)? scanHandler;

  @override
  Stream<ScanEvent> scanAll(String requestId) {
    scanAllCalls.add(requestId);
    return scanHandler?.call(requestId) ?? _eventsFor(requestId);
  }

  @override
  Stream<ScanEvent> importSaf(String requestId, List<String> uris) {
    importSafCalls.add(uris);
    return _eventsFor(requestId);
  }

  Stream<ScanEvent> _eventsFor(String requestId) =>
      Stream.fromIterable(events.map((event) => event.withRequestId(requestId)));

  @override
  Future<List<String>> pickAudioFiles() async => const [];

  @override
  Future<String?> pickAudioDirectory() async => null;

  @override
  Future<void> cancelScan(String requestId) async => cancelCalls.add(requestId);

  @override
  Stream<String> watchChanges() => const Stream.empty();
}

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase.forTest(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('completed empty index survives restart while cancelled scan remains retryable', () async {
    final gateway = FakeGateway([const ScanEvent.complete(processedCount: 0, isCancelled: true)]);
    DriftLibraryRepository open() => DriftLibraryRepository(database: database, gateway: gateway);
    await open().scanAll('cancel').last;
    expect(await open().hasMediaIndex(), isFalse);
    gateway.events[0] = const ScanEvent.complete(processedCount: 0, totalCount: 0);
    await open().scanAll('success').last;
    expect(await open().hasMediaIndex(), isTrue);
    expect(await open().hasTracks(), isFalse);
  });

  test('repeat scans keep stable IDs; same content in two sources stays two tracks', () async {
    final repository = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        ScanEvent.batch(
          items: [
            scannedAudio(),
            scannedAudio(
              sourceId: 'saf-source',
              sourceType: SourceType.saf,
              externalId: 'document-1',
            ),
          ],
          processedCount: 2,
          totalCount: 2,
        ),
        const ScanEvent.complete(processedCount: 2, totalCount: 2),
      ]),
    );

    await repository.scanAll('request-1').last;
    await repository.scanAll('request-1').last;

    final tracks = await repository.watchTracks(const TrackQuery()).first;
    // Content identity is a weak hint (review F1): two available copies
    // are two tracks, each with its own stable id and primary file.
    expect(tracks, hasLength(2));
    expect(tracks.map((track) => track.id), contains('track-fab096379bd8eb3636966d5649a975de'));
    expect(tracks.map((track) => track.uri).toSet(), hasLength(2));
    expect(await database.libraryDao.countFiles(), 2);
    expect(await database.libraryDao.countSources(), 2);
  });

  test('bad files are summarized without rolling back successful items', () async {
    final repository = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        ScanEvent.batch(items: [scannedAudio()], processedCount: 1),
        const ScanEvent.failure(
          processedCount: 2,
          failure: ScanFailure(uri: 'content://bad/2', reason: '无法读取标签'),
        ),
        ScanEvent.batch(
          items: [scannedAudio(externalId: '3', identityKey: 'recording-3', title: '夜航二')],
          processedCount: 3,
        ),
        const ScanEvent.complete(processedCount: 3),
      ]),
    );

    final progress = await repository.scanAll('request-2').toList();

    expect(progress.last.isComplete, isTrue);
    expect(progress.last.insertedCount, 2);
    expect(progress.last.failures.single.reason, '无法读取标签');
    final tracks = await repository.watchTracks(const TrackQuery()).first;
    expect(tracks.map((track) => track.id), [
      'track-fab096379bd8eb3636966d5649a975de',
      stableTrackIdForFile('media-store:3'),
    ]);
    final job = await database.libraryDao.readScanJob('request-2');
    expect(job!.processedCount, 3);
    expect(job.errorSummary, contains('无法读取标签'));
  });

  test('scan emits incremental progress and includes audio with unknown duration', () async {
    await database.saveSetting('import_filter_unplayable', 'false');
    final repository = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        ScanEvent.batch(items: [scannedAudio(durationMs: null)], processedCount: 1),
        const ScanEvent.complete(processedCount: 1),
      ]),
    );

    final progress = await repository.scanAll('request-3').toList();

    expect(progress.length, greaterThanOrEqualTo(2));
    expect(progress.first.insertedCount, 1);
    expect(progress.first.isComplete, isFalse);
    expect(progress.last.totalCount, isNull);
    final track = await repository
        .watchTracks(const TrackQuery())
        .first
        .then((tracks) => tracks.single);
    expect(track.durationMs, isNull);
  });

  test('min duration filter keeps boundary and unknown, reports summary counts', () async {
    await database.saveSetting('import_min_duration_seconds', '30');
    await database.saveSetting('import_filter_unplayable', 'false');
    final repository = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        ScanEvent.batch(
          items: [
            scannedAudio(externalId: '29', identityKey: 'd29', durationMs: 29000),
            scannedAudio(externalId: '30', identityKey: 'd30', durationMs: 30000),
            scannedAudio(externalId: '31', identityKey: 'd31', durationMs: 31000),
            scannedAudio(externalId: 'u', identityKey: 'du', durationMs: null),
          ],
          processedCount: 4,
          totalCount: 4,
        ),
        const ScanEvent.complete(processedCount: 4, totalCount: 4),
      ]),
    );

    final result = await repository.importSaf('filter-1', ['content://dir']).last;
    expect(result.insertedCount, 3);
    expect(result.filteredCount, 1);
    expect(result.unknownDurationCount, 1);
    final tracks = await repository.loadTracks(const TrackQuery());
    expect(tracks.map((t) => t.durationMs), unorderedEquals([30000, 31000, null]));

    await database.saveSetting('import_min_duration_seconds', '0');
    final unfiltered = await repository.importSaf('filter-0', ['content://dir']).last;
    expect(unfiltered.insertedCount, 4);
    expect(unfiltered.filteredCount, 0);
    expect(unfiltered.unknownDurationCount, 0);
    expect(await repository.loadTracks(const TrackQuery()), hasLength(4));
  });

  test('unplayable filter skips unknown duration by default and counts filtered', () async {
    final repository = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        ScanEvent.batch(
          items: [
            scannedAudio(externalId: 'u', identityKey: 'du', durationMs: null),
            scannedAudio(externalId: 'ok', identityKey: 'dok', durationMs: 60000),
          ],
          processedCount: 2,
        ),
        const ScanEvent.complete(processedCount: 2),
      ]),
    );

    final result = await repository.scanAll('filter-unplayable').last;
    expect(result.insertedCount, 1);
    expect(result.filteredCount, 1);
    expect(result.unknownDurationCount, 0);
    expect(result.filteredFileIds, ['media-store:u']);
    final tracks = await repository.loadTracks(const TrackQuery());
    expect(tracks.single.durationMs, 60000);
  });

  test('min duration filter never marks already imported short tracks offline', () async {
    final gateway = FakeGateway([
      ScanEvent.batch(
        items: [
          scannedAudio(externalId: '29', identityKey: 'short', durationMs: 29000),
          scannedAudio(externalId: '30', identityKey: 'long', durationMs: 30000),
        ],
        processedCount: 2,
      ),
      const ScanEvent.complete(processedCount: 2),
    ]);
    final library = DriftLibraryRepository(database: database, gateway: gateway);
    await library.scanAll('seed').last;
    await database.saveSetting('import_min_duration_seconds', '30');

    await library.scanAll('filtered-scan').last;
    final sources = DriftSourcesRepository(database: database, library: library);
    await sources.reconcile('filtered-reconcile', 'media-store').last;

    final tracks = await library.loadTracks(const TrackQuery());
    expect(tracks, hasLength(2));
    expect(tracks.map((t) => t.availability), everyElement('available'));
    final snapshots = await database.libraryDao.watchSources().first;
    expect(snapshots.single.status, 'online');
  });

  test('a native stream closing without completion still closes the scan job', () async {
    final repository = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        ScanEvent.batch(items: [scannedAudio()], processedCount: 1),
      ]),
    );

    final progress = await repository.scanAll('request-closed').toList();

    expect(progress.last.isComplete, isTrue);
    expect(progress.last.insertedCount, 1);
    expect((await database.libraryDao.readScanJob('request-closed'))!.status, 'completed');
  });

  test('cancelScan writes a cancelled terminal state without removing committed tracks', () async {
    final repository = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        ScanEvent.batch(items: [scannedAudio()], processedCount: 1),
      ]),
    );
    final subscription = repository.scanAll('request-cancel').listen((_) {});
    await repository.watchTracks(const TrackQuery()).firstWhere((tracks) => tracks.length == 1);

    await repository.cancelScan('request-cancel');
    await subscription.cancel();

    expect((await database.libraryDao.readScanJob('request-cancel'))!.status, 'cancelled');
    expect(
      await repository.watchTracks(const TrackQuery()).first.then((tracks) => tracks.length),
      1,
    );
  });

  test('revoking a source retains tracks and prefers a replacement primary file', () async {
    final repository = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        ScanEvent.batch(items: [scannedAudio()], processedCount: 1),
        const ScanEvent.complete(processedCount: 1),
      ]),
    );
    await repository.scanAll('request-primary').last;
    await repository.setSourceAvailability('media-store', 'revoked');
    expect(
      await repository
          .watchTracks(const TrackQuery())
          .first
          .then((tracks) => tracks.single.availability),
      'revoked',
    );

    final safRepository = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        ScanEvent.batch(
          items: [
            scannedAudio(
              sourceId: 'saf-source',
              sourceType: SourceType.saf,
              externalId: 'document-1',
            ),
          ],
          processedCount: 1,
        ),
        const ScanEvent.complete(processedCount: 1),
      ]),
    );
    await safRepository.scanAll('request-replacement').last;

    expect(
      await repository.watchTracks(const TrackQuery()).first.then((tracks) => tracks.single.uri),
      'content://saf-source/document-1',
    );
    expect(await repository.hasTracks(), isTrue);
  });

  test('retryFailures scans the supplied failed URIs through the dedicated path', () async {
    final repository = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        ScanEvent.batch(items: [scannedAudio()], processedCount: 1),
        const ScanEvent.complete(processedCount: 1),
      ]),
    );

    final result = await repository.retryFailures('retry-1', ['content://bad/1']).last;

    expect(result.insertedCount, 1);
    expect(result.isComplete, isTrue);
  });

  test('scanAll never takes the whole library offline during or after cancellation', () async {
    final first = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        ScanEvent.batch(items: [scannedAudio()], processedCount: 1),
        const ScanEvent.complete(processedCount: 1),
      ]),
    );
    await first.scanAll('seed').last;
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '2', identityKey: 'recording-2', title: '保留曲目'),
    );

    final slow = FakeGateway([])..scanHandler = (_) => const Stream<ScanEvent>.empty();
    final repository = DriftLibraryRepository(database: database, gateway: slow);
    final subscription = repository.scanAll('cancel-safe').listen((_) {});
    await repository.cancelScan('cancel-safe');
    await subscription.cancel();

    final tracks = await repository.loadTracks(const TrackQuery(limit: 10));
    expect(tracks, hasLength(2));
    expect(tracks.every((track) => track.availability == 'available'), isTrue);
    expect(
      (await database.libraryDao.findTrackDetail('track-fab096379bd8eb3636966d5649a975de'))!
          .sourceStatus,
      isNot('offline'),
    );
  });

  test('only an authoritative full completion marks unseen MediaStore files offline', () async {
    final seed = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        ScanEvent.batch(items: [scannedAudio()], processedCount: 1),
        const ScanEvent.complete(processedCount: 1),
      ]),
    );
    await seed.scanAll('seed').last;
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '2', identityKey: 'recording-2'),
    );
    final repository = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        ScanEvent.batch(items: [scannedAudio()], processedCount: 1),
        const ScanEvent.complete(processedCount: 1, totalCount: 1),
      ]),
    );
    await repository.scanAll('reconcile-success').last;

    final missing = await database.libraryDao.findTrackById(stableTrackIdForFile('media-store:2'));
    expect(missing!.availability, 'offline');
    expect(
      (await database.libraryDao.findTrackById('track-fab096379bd8eb3636966d5649a975de'))!
          .availability,
      'available',
    );
  });

  test('a closed native stream without a successful total never marks files offline', () async {
    final seed = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        ScanEvent.batch(items: [scannedAudio()], processedCount: 1),
        const ScanEvent.complete(processedCount: 1, totalCount: 1),
      ]),
    );
    await seed.scanAll('seed').last;
    final repository = DriftLibraryRepository(database: database, gateway: FakeGateway(const []));
    await repository.scanAll('platform-query-failed').last;
    expect(
      (await database.libraryDao.findTrackById('track-fab096379bd8eb3636966d5649a975de'))!
          .availability,
      'available',
    );
  });

  test('a native failure completion never marks the library offline', () async {
    final seed = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        ScanEvent.batch(items: [scannedAudio()], processedCount: 1),
        const ScanEvent.complete(processedCount: 1, totalCount: 1),
      ]),
    );
    await seed.scanAll('seed').last;
    final repository = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway(const [
        ScanEvent.complete(processedCount: 0, totalCount: 1, isSuccessful: false),
      ]),
    );
    await repository.scanAll('native-error').last;
    expect(
      (await database.libraryDao.findTrackById('track-fab096379bd8eb3636966d5649a975de'))!
          .availability,
      'available',
    );
  });

  test('a single failed file still counts as seen and remains available', () async {
    final seed = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        ScanEvent.batch(items: [scannedAudio()], processedCount: 1),
        const ScanEvent.complete(processedCount: 1, totalCount: 1),
      ]),
    );
    await seed.scanAll('seed').last;
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '2', identityKey: 'recording-2'),
    );
    final repository = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        ScanEvent.batch(items: [scannedAudio()], processedCount: 1, totalCount: 2),
        const ScanEvent.failure(
          processedCount: 2,
          totalCount: 2,
          failure: ScanFailure(
            uri: 'content://media-store/2',
            reason: '坏文件',
            fileId: 'media-store:2',
          ),
        ),
        const ScanEvent.complete(processedCount: 2, totalCount: 2),
      ]),
    );
    await repository.scanAll('bad-file-seen').last;
    expect(
      (await database.libraryDao.findTrackById(stableTrackIdForFile('media-store:2')))!
          .availability,
      'available',
    );
    expect((await database.libraryDao.readScanJob('bad-file-seen'))!.errorSummary, contains('坏文件'));
  });

  test('cancelling inside the offline transaction rolls every row back', () async {
    final seed = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        ScanEvent.batch(items: [scannedAudio()], processedCount: 1),
        const ScanEvent.complete(processedCount: 1, totalCount: 1),
      ]),
    );
    await seed.scanAll('seed').last;
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '2', identityKey: 'recording-2'),
    );
    var checks = 0;
    await expectLater(
      database.libraryDao.markUnseenFilesOffline('media-store', const {
        'media-store:1',
      }, isCancelled: () => ++checks > 1),
      throwsStateError,
    );
    final rows = await database.libraryDao.loadTracks(const TrackQuery());
    expect(rows.every((track) => track.availability == 'available'), isTrue);
  });

  test('post-commit cancellation compensation restores only changed files', () async {
    final seed = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        ScanEvent.batch(items: [scannedAudio()], processedCount: 1),
        const ScanEvent.complete(processedCount: 1, totalCount: 1),
      ]),
    );
    await seed.scanAll('seed').last;
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '2', identityKey: 'recording-2'),
    );
    final changed = await database.libraryDao.markUnseenFilesOffline('media-store', const {
      'media-store:1',
    });
    expect(changed, ['media-store:2']);
    await database.libraryDao.restoreFilesAvailable(changed);
    expect(
      (await database.libraryDao.findTrackById(stableTrackIdForFile('media-store:2')))!
          .availability,
      'available',
    );
    expect(
      (await database.libraryDao.findTrackById('track-fab096379bd8eb3636966d5649a975de'))!
          .availability,
      'available',
    );
    expect(
      (await database.libraryDao.findTrackDetail('track-fab096379bd8eb3636966d5649a975de'))!
          .sourceStatus,
      'online',
    );
  });
}
