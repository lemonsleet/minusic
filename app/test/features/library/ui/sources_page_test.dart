import 'package:drift/native.dart';
// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/library_repository.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/library/ui/sources_page.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/app_message_overlay.dart';
import 'package:minusic/ui/ui.dart';

class _FakeLibraryRepository extends LibraryRepository {
  _FakeLibraryRepository({this.directoryUri, this.importEvents = const []});

  final String? directoryUri;
  final List<ScanProgress> importEvents;
  List<String>? importedUris;

  @override
  Future<String?> pickAudioDirectory() async => directoryUri;

  @override
  Future<List<String>> pickAudioFiles() async => const ['content://media/audio/1'];

  @override
  Stream<ScanProgress> importSaf(String requestId, List<String> uris) {
    importedUris = uris;
    return Stream.fromIterable(importEvents);
  }

  @override
  Stream<ScanProgress> scanAll(String requestId) => const Stream.empty();

  @override
  Stream<List<Track>> watchTracks(TrackQuery query) => const Stream.empty();

  @override
  Future<void> cancelScan(String requestId) async {}

  @override
  Future<void> setSourceAvailability(String sourceId, String status) async {}

  @override
  Future<bool> hasTracks() async => false;

  @override
  Stream<String> watchChanges() => const Stream.empty();
}

Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 20; i += 1) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pumpSources(
  WidgetTester tester, {
  required AppDatabase database,
  required LibraryRepository repository,
  List<ScanFailure> failures = const [],
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: '/library/sources',
    routes: [
      GoRoute(
        path: '/library/sources',
        builder: (context, state) => const Scaffold(body: SourcesPage()),
      ),
    ],
  );
  addTearDown(router.dispose);
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(database),
      libraryRepositoryProvider.overrideWithValue(repository),
      scanFailuresProvider.overrideWith((ref) async => failures),
    ],
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    await tester.pump();
  });
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: AppTheme.light,
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        locale: const Locale('zh'),
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => Stack(children: [child!, const AppMessageOverlay()]),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('renders V5 import controls and persists minimum duration slider', (tester) async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    addTearDown(db.close);
    await _pumpSources(tester, database: db, repository: _FakeLibraryRepository());

    for (final text in [
      '管理音乐',
      '手动导入',
      '包含子文件夹中的音乐',
      '选择文件夹',
      '导入过滤',
      '最短时长',
      '不过滤',
      '0 秒',
      '120 秒',
      '适用于自动扫描、文件夹导入和单独添加的音频。',
      '来源与扫描',
      '系统媒体库',
      '单独添加音频文件',
      '重新连接',
      '过滤无法播放歌曲',
      '跳过无法读取时长或损坏的音频文件',
      '失败明细',
      '添加文件',
      '添加目录',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }

    final sliderRect = tester.getRect(find.byType(UiSlider));
    await tester.tapAt(Offset(sliderRect.left + sliderRect.width * 0.25, sliderRect.center.dy));
    await _pumpFrames(tester);

    expect(find.text('30 秒'), findsOneWidget);
    expect(await db.readSetting('import_min_duration_seconds'), '30');

    await tester.tapAt(Offset(sliderRect.left + 1, sliderRect.center.dy));
    await _pumpFrames(tester);
    expect(find.text('不过滤'), findsOneWidget);
    expect(await db.readSetting('import_min_duration_seconds'), '0');

    final switchFinder = find.byType(UiSwitch);
    await tester.ensureVisible(switchFinder);
    await _pumpFrames(tester);
    expect(tester.widget<UiSwitch>(switchFinder).value, isTrue);
    await tester.tap(switchFinder);
    await _pumpFrames(tester);
    expect(await db.readSetting('import_filter_unplayable'), 'false');
    expect(tester.widget<UiSwitch>(switchFinder).value, isFalse);
  });

  testWidgets('folder import updates subtitle and shows summary message', (tester) async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    addTearDown(db.close);
    await DriftAppSettingsRepository(db).saveImportMinDurationSeconds(30);
    final repository = _FakeLibraryRepository(
      directoryUri:
          'content://com.android.externalstorage.documents/tree/primary%3AMusic%2FTestDir',
      importEvents: const [
        ScanProgress(
          requestId: 'req-1',
          processedCount: 11,
          insertedCount: 8,
          filteredCount: 2,
          unknownDurationCount: 1,
          totalCount: 11,
          isComplete: true,
          isSuccessful: true,
          failures: [],
        ),
      ],
    );
    await _pumpSources(tester, database: db, repository: repository);

    await tester.tap(find.text('选择文件夹'));
    await _pumpFrames(tester);

    expect(find.text('TestDir · 可导入 8 首 · 过滤 2 首 · 时长未知 1 首'), findsWidgets);
    expect(repository.importedUris, [
      'content://com.android.externalstorage.documents/tree/primary%3AMusic%2FTestDir',
    ]);
    await tester.pump(const Duration(seconds: 4));
    await _pumpFrames(tester);
  });

  testWidgets('failure details shows toast without sheet when empty', (tester) async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    addTearDown(db.close);
    await _pumpSources(tester, database: db, repository: _FakeLibraryRepository());

    final button = find.text('失败明细');
    await tester.ensureVisible(button);
    await _pumpFrames(tester);
    await tester.tap(button);
    await _pumpFrames(tester);

    expect(find.byType(UiSheet), findsNothing);
    expect(find.text('暂无导入失败记录'), findsOneWidget);

    await tester.pump(const Duration(seconds: 6));
    await _pumpFrames(tester);
    expect(find.text('暂无导入失败记录'), findsNothing);
  });

  testWidgets('failure details opens sheet when failures exist', (tester) async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    addTearDown(db.close);
    await _pumpSources(
      tester,
      database: db,
      repository: _FakeLibraryRepository(),
      failures: const [ScanFailure(uri: 'content://media/audio/99', reason: '无法读取文件')],
    );

    final button = find.text('失败明细');
    await tester.ensureVisible(button);
    await _pumpFrames(tester);
    await tester.tap(button);
    await _pumpFrames(tester);

    expect(find.byType(UiSheet), findsOneWidget);
    expect(find.text('无法读取文件'), findsOneWidget);

    await tester.tapAt(const Offset(20, 20));
    await _pumpFrames(tester);
    expect(find.byType(UiSheet), findsNothing);
  });
}
