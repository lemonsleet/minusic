import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/library_platform_gateway.dart';
import 'package:minusic/features/library/data/library_repository.dart';
import 'package:minusic/features/library/ui/library_controller.dart';

import '../fixtures.dart';

class UnusedGateway extends LibraryPlatformGateway {
  @override
  Stream<ScanEvent> scanAll(String requestId) => const Stream.empty();
  @override
  Stream<ScanEvent> importSaf(String requestId, List<String> uris) => const Stream.empty();
  @override
  Future<List<String>> pickAudioFiles() async => const [];
  @override
  Future<String?> pickAudioDirectory() async => null;
  @override
  Future<void> cancelScan(String requestId) async {}
  @override
  Stream<String> watchChanges() => const Stream.empty();
}

class ControllableRepository extends LibraryRepository {
  final scans = <String, StreamController<ScanProgress>>{};
  var scanCalls = 0;
  var cancelCalls = 0;
  List<String>? importedUris;
  Completer<void>? cancelCompleter;
  Completer<List<String>>? pickCompleter;

  @override
  Stream<ScanProgress> scanAll(String requestId) {
    scanCalls += 1;
    return (scans[requestId] = StreamController()).stream;
  }

  @override
  Stream<ScanProgress> importSaf(String requestId, List<String> uris) {
    importedUris = uris;
    return scanAll(requestId);
  }

  @override
  Future<void> cancelScan(String requestId) async {
    cancelCalls += 1;
    await cancelCompleter?.future;
  }

  @override
  Stream<List<Track>> watchTracks(TrackQuery query) => const Stream.empty();
  @override
  Future<List<String>> pickAudioFiles() => pickCompleter?.future ?? Future.value(const []);
  @override
  Future<String?> pickAudioDirectory() async => null;
  @override
  Future<void> setSourceAvailability(String sourceId, String status) async {}
  @override
  Future<bool> hasTracks() async => false;
  @override
  Stream<String> watchChanges() => const Stream.empty();
}

void main() {
  test('keyset pagination reaches all tracks and de-duplicates inserted rows', () async {
    final database = AppDatabase.forTest(NativeDatabase.memory());
    addTearDown(database.close);
    for (var index = 0; index < 105; index += 1) {
      await database.libraryDao.upsertAudio(
        scannedAudio(
          externalId: '$index',
          identityKey: 'track-$index',
          title: 'Song ${index.toString().padLeft(3, '0')}',
        ),
      );
    }
    final repository = DriftLibraryRepository(database: database, gateway: UnusedGateway());
    final container = ProviderContainer(
      overrides: [libraryRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final controller = container.read(tracksProvider.notifier);

    await controller.refresh();
    expect(container.read(tracksProvider), isA<AsyncData<List<Track>>>());
    expect(container.read(tracksProvider).value, hasLength(100));
    await controller.loadMore();
    expect(container.read(tracksProvider).value, hasLength(105));

    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: 'first', identityKey: 'track-first', title: 'A first'),
    );
    await controller.refresh();
    final tracks = container.read(tracksProvider).value!;
    expect(tracks, hasLength(106));
    expect(tracks.map((track) => track.id).toSet(), hasLength(106));
    expect(tracks.first.id, stableTrackIdForFile('media-store:first'));
  });

  test('a duplicate scan request coalesces instead of cancelling active work', () async {
    final repository = ControllableRepository()..cancelCompleter = Completer<void>();
    final container = ProviderContainer(
      overrides: [libraryRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final controller = container.read(libraryControllerProvider.notifier);
    await controller.scanAll();

    final replacement = controller.scanAll();
    await Future<void>.delayed(Duration.zero);
    expect(repository.scanCalls, 1);

    repository.cancelCompleter?.complete();
    await replacement;
    expect(repository.scanCalls, 1);
    expect(repository.cancelCalls, 0);
  });

  test('disposing the provider cancels the active native scan', () async {
    final repository = ControllableRepository();
    final container = ProviderContainer(
      overrides: [libraryRepositoryProvider.overrideWithValue(repository)],
    );
    final controller = container.read(libraryControllerProvider.notifier);
    await controller.scanAll();

    container.dispose();
    await Future<void>.delayed(Duration.zero);

    expect(repository.cancelCalls, 1);
  });

  test('retryFailures retries only the URIs listed by the current failure summary', () async {
    final repository = ControllableRepository();
    final container = ProviderContainer(
      overrides: [libraryRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final controller = container.read(libraryControllerProvider.notifier);
    await controller.scanAll();
    repository.scans.values.single.add(
      const ScanProgress(
        requestId: 'scan-failed',
        processedCount: 3,
        insertedCount: 1,
        failures: [
          ScanFailure(uri: 'content://bad/1', reason: '坏文件'),
          ScanFailure(uri: 'content://bad/2', reason: '无权限'),
        ],
      ),
    );
    await Future<void>.delayed(Duration.zero);

    await controller.retryFailures();

    expect(repository.importedUris, ['content://bad/1', 'content://bad/2']);
  });

  test('a stream error clears active state and preserves failures for retry', () async {
    final repository = ControllableRepository();
    final container = ProviderContainer(
      overrides: [libraryRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final controller = container.read(libraryControllerProvider.notifier);
    await controller.scanAll();
    repository.scans.values.single.add(
      const ScanProgress(
        requestId: 'scan-failed',
        processedCount: 2,
        insertedCount: 1,
        failures: [ScanFailure(uri: 'content://bad/1', reason: '坏文件')],
      ),
    );
    await Future<void>.delayed(Duration.zero);
    repository.scans.values.single.addError(StateError('boom'));
    await Future<void>.delayed(Duration.zero);

    await controller.retryFailures();
    expect(repository.importedUris, ['content://bad/1']);

    await controller.scanAll();
    expect(repository.scanCalls, 3);
  });

  test('a valid picker import starts importSaf without a competing operation', () async {
    final repository = ControllableRepository();
    final container = ProviderContainer(
      overrides: [libraryRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final controller = container.read(libraryControllerProvider.notifier);
    repository.pickCompleter = Completer<List<String>>()..complete(const ['content://saf/ok']);
    await controller.importFiles();
    expect(repository.importedUris, ['content://saf/ok']);
    expect(repository.scanCalls, 1);
  });

  test('a valid picker import still starts after cancelling a previous scan', () async {
    final repository = ControllableRepository();
    final container = ProviderContainer(
      overrides: [libraryRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final controller = container.read(libraryControllerProvider.notifier);
    await controller.scanAll();
    repository.pickCompleter = Completer<List<String>>()..complete(const ['content://saf/ok']);
    await controller.importFiles();
    expect(repository.importedUris, ['content://saf/ok']);
    expect(repository.scanCalls, 2);
    expect(repository.cancelCalls, 1);
  });

  test('a queued picker is rechecked after waiting for the previous cancellation', () async {
    final repository = ControllableRepository()..cancelCompleter = Completer<void>();
    final container = ProviderContainer(
      overrides: [libraryRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final controller = container.read(libraryControllerProvider.notifier);
    await controller.scanAll();

    repository.pickCompleter = Completer<List<String>>()..complete(const ['content://saf/queued']);
    final importFuture = controller.importFiles();
    await Future<void>.delayed(Duration.zero);
    await controller.importDirectory();
    repository.cancelCompleter!.complete();
    await importFuture;

    expect(repository.importedUris, isNull);
    expect(repository.scanCalls, 1);
  });

  test('an older picker result cannot replace a newer MediaStore scan', () async {
    final repository = ControllableRepository();
    final container = ProviderContainer(
      overrides: [libraryRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final controller = container.read(libraryControllerProvider.notifier);
    final pick = Completer<List<String>>();
    repository.pickCompleter = pick;
    final importFuture = controller.importFiles();

    await controller.scanAll();
    pick.complete(const ['content://saf/late']);
    await importFuture;

    expect(repository.importedUris, isNull);
    expect(repository.scanCalls, 1);
  });
}
