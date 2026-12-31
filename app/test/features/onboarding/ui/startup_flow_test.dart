import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/app.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/library_repository.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/onboarding/data/permission_repository.dart';
import 'package:minusic/features/onboarding/ui/permission_controller.dart';

class FakePermissionRepository implements AudioPermissionRepository {
  FakePermissionRepository(this.initial, {this.afterRequest});

  AudioPermissionStatus initial;
  final AudioPermissionStatus? afterRequest;
  var requests = 0;

  @override
  Future<PermissionSnapshot> status() async => PermissionSnapshot(initial);

  @override
  Future<PermissionSnapshot> request() async {
    requests += 1;
    return PermissionSnapshot(afterRequest ?? initial);
  }

  @override
  Future<bool> openSystemSettings() async => true;
}

class FakeLibraryRepository extends LibraryRepository {
  final scanController = StreamController<ScanProgress>.broadcast();
  final tracksController = StreamController<List<Track>>.broadcast();
  final changesController = StreamController<String>.broadcast();
  var scanCalls = 0;
  final requestIds = <String>[];
  var existingTracks = false;
  List<String>? importedUris;
  var cancelCalls = 0;
  final availability = <String, String>{};

  @override
  Stream<ScanProgress> scanAll(String requestId) {
    scanCalls += 1;
    requestIds.add(requestId);
    return scanController.stream;
  }

  @override
  Stream<ScanProgress> importSaf(String requestId, List<String> uris) {
    importedUris = uris;
    return scanAll(requestId);
  }

  @override
  Stream<List<Track>> watchTracks(TrackQuery query) => tracksController.stream;

  @override
  Future<bool> hasTracks() async => existingTracks;

  @override
  Stream<String> watchChanges() => changesController.stream;

  @override
  Future<List<String>> pickAudioFiles() async => const ['content://saf/one'];

  @override
  Future<String?> pickAudioDirectory() async => 'content://saf/tree';

  @override
  Future<void> cancelScan(String requestId) async {
    cancelCalls += 1;
  }

  @override
  Future<void> setSourceAvailability(String sourceId, String status) async {
    availability[sourceId] = status;
  }
}

Future<void> pumpGate(
  WidgetTester tester,
  FakePermissionRepository permission,
  FakeLibraryRepository library,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        audioPermissionRepositoryProvider.overrideWithValue(permission),
        libraryRepositoryProvider.overrideWithValue(library),
      ],
      child: const MinusicApp(localeOverride: Locale('zh')),
    ),
  );
  await tester.pump();
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('granting startup permission immediately scans and shows library', (tester) async {
    final permission = FakePermissionRepository(
      AudioPermissionStatus.undetermined,
      afterRequest: AudioPermissionStatus.granted,
    );
    final library = FakeLibraryRepository();
    addTearDown(library.scanController.close);
    addTearDown(library.tracksController.close);

    await pumpGate(tester, permission, library);
    await tester.pump();

    expect(permission.requests, 1);
    expect(library.scanCalls, 1);
    expect(find.text('Minusic'), findsOneWidget);
  });

  testWidgets('denial shows recovery choices without starting a MediaStore scan', (tester) async {
    final permission = FakePermissionRepository(
      AudioPermissionStatus.undetermined,
      afterRequest: AudioPermissionStatus.denied,
    );
    final library = FakeLibraryRepository();
    addTearDown(library.scanController.close);
    addTearDown(library.tracksController.close);

    await pumpGate(tester, permission, library);
    await tester.pump();

    expect(library.scanCalls, 0);
    expect(find.text('允许访问音频'), findsOneWidget);
    expect(find.text('手动选择文件'), findsOneWidget);
    expect(find.text('选择目录'), findsOneWidget);
  });

  testWidgets('library renders tracks incrementally and exposes failure details', (tester) async {
    final permission = FakePermissionRepository(AudioPermissionStatus.granted);
    final library = FakeLibraryRepository();
    addTearDown(library.scanController.close);
    addTearDown(library.tracksController.close);

    await pumpGate(tester, permission, library);
    await tester.pump();
    library.tracksController.add(const [
      Track(
        id: 'track-1',
        title: '第一首',
        artistName: '歌手',
        uri: 'content://track/1',
        availability: 'available',
      ),
    ]);
    library.scanController.add(
      ScanProgress(
        requestId: library.requestIds.single,
        processedCount: 2,
        insertedCount: 1,
        failures: [ScanFailure(uri: 'content://bad', reason: '标签损坏')],
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('第一首'), findsOneWidget);
    expect(find.textContaining('1 个文件未导入'), findsOneWidget);

    await tester.tap(find.text('查看详情'));
    await tester.pumpAndSettle();
    expect(find.text('标签损坏'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
    await tester.tap(find.text('重试'));
    await tester.pump();
    expect(library.importedUris, ['content://bad']);
  });

  testWidgets('MediaStore changes trigger reconciliation after startup', (tester) async {
    final permission = FakePermissionRepository(AudioPermissionStatus.granted);
    final library = FakeLibraryRepository();
    addTearDown(library.scanController.close);
    addTearDown(library.tracksController.close);
    addTearDown(library.changesController.close);

    await pumpGate(tester, permission, library);
    await tester.pump();
    expect(library.scanCalls, 1);

    library.scanController.add(
      ScanProgress(
        requestId: library.requestIds.single,
        processedCount: 1,
        insertedCount: 1,
        failures: const [],
        isComplete: true,
        isSuccessful: true,
      ),
    );
    await tester.pump();
    library.changesController.add('mediaStoreChanged');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();

    expect(library.cancelCalls, 1);
    expect(library.scanCalls, 2);
  });

  testWidgets('cold start reuses an existing index with permission', (tester) async {
    final library = FakeLibraryRepository()..existingTracks = true;
    addTearDown(library.scanController.close);
    addTearDown(library.tracksController.close);
    addTearDown(library.changesController.close);
    await pumpGate(tester, FakePermissionRepository(AudioPermissionStatus.granted), library);
    await tester.pump();
    expect(library.scanCalls, 0);
    expect(find.text('Minusic'), findsOneWidget);
  });

  testWidgets('resuming does not trigger a full MediaStore rescan', (tester) async {
    final permission = FakePermissionRepository(AudioPermissionStatus.granted);
    final library = FakeLibraryRepository();
    addTearDown(library.scanController.close);
    addTearDown(library.tracksController.close);

    await pumpGate(tester, permission, library);
    await tester.pump();
    expect(library.scanCalls, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();
    expect(library.scanCalls, 1);
    expect(library.cancelCalls, 0);
  });

  testWidgets('denied restart still opens an existing manually imported library', (tester) async {
    final permission = FakePermissionRepository(AudioPermissionStatus.denied);
    final library = FakeLibraryRepository()..existingTracks = true;
    addTearDown(library.scanController.close);
    addTearDown(library.tracksController.close);

    await pumpGate(tester, permission, library);
    await tester.pump();

    expect(find.text('Minusic'), findsOneWidget);
    expect(library.scanCalls, 0);
  });

  testWidgets('returning from SAF picker does not cancel import while still denied', (
    tester,
  ) async {
    final permission = FakePermissionRepository(AudioPermissionStatus.denied);
    final library = FakeLibraryRepository();
    addTearDown(library.scanController.close);
    addTearDown(library.tracksController.close);

    await pumpGate(tester, permission, library);
    await tester.pump();
    final container = ProviderScope.containerOf(tester.element(find.byType(MinusicApp)));
    await container.read(libraryControllerProvider.notifier).importFiles();
    expect(library.scanCalls, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(library.cancelCalls, 0);
    expect(library.scanCalls, 1);
  });

  testWidgets('revocation cancels native work and marks sources revoked', (tester) async {
    final permission = FakePermissionRepository(AudioPermissionStatus.granted);
    final library = FakeLibraryRepository();
    addTearDown(library.scanController.close);
    addTearDown(library.tracksController.close);

    await pumpGate(tester, permission, library);
    await tester.pump();
    permission.initial = AudioPermissionStatus.denied;
    final container = ProviderScope.containerOf(tester.element(find.byType(MinusicApp)));
    await container.read(permissionControllerProvider.notifier).refreshFromSystem();
    await tester.pump();

    expect(library.cancelCalls, 1);
    expect(library.availability['media-store'], 'revoked');
  });
}
