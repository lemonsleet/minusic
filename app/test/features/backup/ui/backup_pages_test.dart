import 'dart:async';

import 'package:drift/native.dart';
// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/backup/data/backup_file_gateway.dart';
import 'package:minusic/features/backup/data/method_channel_backup_file_gateway.dart';
import 'package:minusic/features/backup/domain/backup_codec.dart';
import 'package:minusic/features/backup/domain/backup_models.dart';
import 'package:minusic/features/backup/ui/backup_page.dart';
import 'package:minusic/features/backup/ui/backup_providers.dart';
import 'package:minusic/features/backup/ui/restore_page.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/settings/ui/about_page.dart';
import 'package:minusic/features/settings/ui/settings_page.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/ui/icons.dart';

import '../../library/fixtures.dart';

class _Gateway implements BackupFileGateway {
  var cancel = false;
  var cancelCreate = false;
  Object? createError;
  Object? pickError;
  final docs = <String, String>{};
  String? pickedUri;
  Future<void> Function()? onCreate;
  @override
  Future<String?> pickDocument() async {
    if (pickError != null) throw pickError!;
    if (cancel) return null;
    return pickedUri;
  }

  @override
  Future<String> readDocument(String uri) async => docs[uri]!;

  @override
  Future<String?> createDocument(String fileName, String contents) async {
    await onCreate?.call();
    if (createError != null) throw createError!;
    if (cancelCreate) return null;
    docs[fileName] = contents;
    return fileName;
  }
}

Future<ProviderContainer> _pumpRoute(
  WidgetTester tester,
  AppDatabase db,
  _Gateway gateway,
  String initialLocation, {
  double width = 390,
  double textScale = 1,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/mine/settings',
        builder: (context, state) => const Scaffold(body: SettingsPage()),
        routes: [
          GoRoute(
            path: 'backup',
            builder: (context, state) => const Scaffold(body: BackupPage()),
          ),
          GoRoute(
            path: 'restore',
            builder: (context, state) => const Scaffold(body: RestorePage()),
          ),
          GoRoute(
            path: 'about',
            builder: (context, state) => const Scaffold(body: AboutPage()),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      backupFileGatewayProvider.overrideWithValue(gateway),
    ],
  );
  addTearDown(container.dispose);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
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
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  return container;
}

void main() {
  late AppDatabase db;
  late _Gateway gateway;

  setUp(() async {
    db = AppDatabase.forTest(NativeDatabase.memory());
    gateway = _Gateway();
  });
  tearDown(() async => db.close());

  testWidgets('export writes the document and shows inline success', (tester) async {
    await _pumpRoute(tester, db, gateway, '/mine/settings/backup');
    await tester.tap(find.text('导出备份'));
    await tester.pumpAndSettle();
    expect(gateway.docs.keys.where((k) => k.startsWith('minusic-')), isNotEmpty);
    expect(find.text('已导出备份'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is MinusicIcon && widget.icon == MinusicIcons.upload,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is MinusicIcon && widget.icon == MinusicIcons.download,
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.upload_outlined), findsNothing);
    expect(find.byIcon(Icons.download_outlined), findsNothing);
  });

  testWidgets('export cancel, generic failure and typed SAF failures show inline feedback', (
    tester,
  ) async {
    gateway.cancelCreate = true;
    await _pumpRoute(tester, db, gateway, '/mine/settings/backup');
    await tester.tap(find.text('导出备份'));
    await tester.pumpAndSettle();
    expect(find.text('已取消'), findsOneWidget);

    gateway.cancelCreate = false;
    gateway.createError = StateError('disk full');
    await tester.tap(find.text('导出备份'));
    await tester.pumpAndSettle();
    expect(find.text('备份失败，请重试'), findsOneWidget);

    gateway.createError = const BackupDocumentFailure('picker_active', 'busy');
    await tester.tap(find.text('导出备份'));
    await tester.pumpAndSettle();
    expect(find.text('已有文件选择器打开，请先完成或关闭它'), findsOneWidget);

    gateway.createError = const BackupDocumentFailure('backup_io_error', 'no space');
    await tester.tap(find.text('导出备份'));
    await tester.pumpAndSettle();
    expect(find.text('备份读写失败，请检查存储空间与来源权限'), findsOneWidget);
  });

  testWidgets(
    'restore previews all categories and returns to Settings with safety URI and refreshed providers',
    (tester) async {
      await db.libraryDao.upsertAudio(scannedAudio());
      await db.favoriteDao.setFavorite('track-fab096379bd8eb3636966d5649a975de', true);
      await db.libraryDao.setSourceAvailability('media-store', 'revoked');
      final artifact = await dbIntoArtifact(db);
      gateway.docs['good.json'] = artifact;

      await db.delete(db.favorites).go();
      expect(await db.favoriteDao.isFavorite('track-fab096379bd8eb3636966d5649a975de'), isFalse);

      final container = await _pumpRoute(tester, db, gateway, '/mine/settings/restore');
      // Warm cached future providers before restore so we prove invalidation works.
      final countSub = container.listen(favoriteCountProvider, (_, _) {}, fireImmediately: true);
      addTearDown(countSub.close);
      await tester.runAsync(() => pumpEventQueue());
      expect(container.read(favoriteCountProvider).value, 0);

      gateway.pickedUri = 'good.json';
      await tester.tap(find.text('选择备份文件'));
      await tester.pumpAndSettle();
      expect(find.text('恢复预览'), findsOneWidget);
      expect(find.textContaining('收藏: 备份 1 / 当前 0'), findsOneWidget);
      expect(find.textContaining('歌单条目: 备份'), findsOneWidget);
      expect(find.textContaining('设置: 备份'), findsOneWidget);
      expect(find.textContaining('部分来源需要重新授权'), findsOneWidget);
      expect(
        tester.getSize(find.widgetWithText(FilledButton, '先备份当前数据并继续')).height,
        greaterThanOrEqualTo(48),
      );

      await tester.tap(find.text('先备份当前数据并继续'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, '备份并恢复'));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsPage), findsOneWidget);
      expect(find.byType(RestorePage), findsNothing);
      expect(find.textContaining('已恢复，原数据已安全备份'), findsOneWidget);
      expect(find.textContaining('.safety.json'), findsOneWidget);
      expect(find.textContaining('部分来源需要重新授权'), findsOneWidget);
      expect(await db.favoriteDao.isFavorite('track-fab096379bd8eb3636966d5649a975de'), isTrue);
      await tester.runAsync(() => pumpEventQueue());
      expect(await container.read(favoriteCountProvider.future), 1);
    },
  );

  testWidgets('valid A then invalid B or cancel clears old preview and prevents confirming A', (
    tester,
  ) async {
    await db.libraryDao.upsertAudio(scannedAudio());
    final artifact = await dbIntoArtifact(db);
    gateway.docs['good.json'] = artifact;
    gateway.docs['bad.json'] = '{broken';
    await _pumpRoute(tester, db, gateway, '/mine/settings/restore');
    expect(
      find.byWidgetPredicate(
        (widget) => widget is MinusicIcon && widget.icon == MinusicIcons.folderOpen,
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.folder_open_outlined), findsNothing);

    gateway.pickedUri = 'good.json';
    await tester.tap(find.text('选择备份文件'));
    await tester.pumpAndSettle();
    expect(find.text('恢复预览'), findsOneWidget);

    gateway.pickedUri = 'bad.json';
    await tester.tap(find.text('选择备份文件'));
    await tester.pumpAndSettle();
    expect(find.text('备份文件格式无效或版本不受支持'), findsOneWidget);
    expect(find.text('恢复预览'), findsNothing);
    expect(find.text('先备份当前数据并继续'), findsNothing);

    gateway.pickedUri = 'good.json';
    await tester.tap(find.text('选择备份文件'));
    await tester.pumpAndSettle();
    expect(find.text('恢复预览'), findsOneWidget);

    gateway.cancel = true;
    await tester.tap(find.text('选择备份文件'));
    await tester.pumpAndSettle();
    expect(find.text('已取消'), findsOneWidget);
    expect(find.text('先备份当前数据并继续'), findsNothing);
  });

  testWidgets('unresolved track references block replacement in the UI', (tester) async {
    final foreign = BackupCodec.encode(
      BackupPayload(
        createdAt: DateTime.utc(2026, 12, 24),
        favorites: const [FavoriteBackup(trackId: 'ghost-id', addedAtMs: 1)],
        playlists: const [],
        playlistItems: const [],
        history: const [],
        settings: const [],
      ),
    );
    gateway.docs['ghost.json'] = foreign;
    gateway.pickedUri = 'ghost.json';
    await _pumpRoute(tester, db, gateway, '/mine/settings/restore');
    await tester.tap(find.text('选择备份文件'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ghost-id'), findsOneWidget);
    expect(find.text('先备份当前数据并继续'), findsNothing);
  });

  testWidgets(
    'safety backup failure and concurrent write failures keep data and show specific reasons',
    (tester) async {
      await db.libraryDao.upsertAudio(scannedAudio());
      final emptyPayload = BackupCodec.encode(
        BackupPayload(
          createdAt: DateTime.utc(2026, 12, 24),
          favorites: const [],
          playlists: const [],
          playlistItems: const [],
          history: const [],
          settings: const [],
        ),
      );
      gateway.docs['empty.json'] = emptyPayload;
      gateway.pickedUri = 'empty.json';
      await db.favoriteDao.setFavorite('track-fab096379bd8eb3636966d5649a975de', true);
      await _pumpRoute(tester, db, gateway, '/mine/settings/restore');
      await tester.tap(find.text('选择备份文件'));
      await tester.pumpAndSettle();

      gateway.cancelCreate = true;
      await tester.tap(find.text('先备份当前数据并继续'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, '备份并恢复'));
      await tester.pumpAndSettle();
      expect(find.text('已取消安全备份，未修改任何数据'), findsOneWidget);
      expect(await db.favoriteDao.isFavorite('track-fab096379bd8eb3636966d5649a975de'), isTrue);

      gateway.cancelCreate = false;
      gateway.createError = const BackupDocumentFailure('picker_active', 'busy');
      await tester.tap(find.text('先备份当前数据并继续'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, '备份并恢复'));
      await tester.pumpAndSettle();
      expect(find.text('已有文件选择器打开，请先完成或关闭它；当前数据未改动'), findsOneWidget);
      expect(await db.favoriteDao.isFavorite('track-fab096379bd8eb3636966d5649a975de'), isTrue);
      gateway.createError = null;

      gateway.onCreate = () async {
        await db.historyDao.record(
          trackId: 'track-fab096379bd8eb3636966d5649a975de',
          playedAt: DateTime(2026, 1, 1),
          listenedMs: 30000,
        );
      };
      await tester.tap(find.text('先备份当前数据并继续'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, '备份并恢复'));
      await tester.pumpAndSettle();
      expect(find.text('恢复未完成，已回滚'), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, '查看详情'));
      await tester.pumpAndSettle();
      expect(find.textContaining('恢复期间当前数据发生变化'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, '知道了'));
      await tester.pumpAndSettle();
      expect(find.text('恢复未完成，已回滚'), findsNothing);
      expect(await db.favoriteDao.isFavorite('track-fab096379bd8eb3636966d5649a975de'), isTrue);
      expect(await db.select(db.playHistory).get(), hasLength(1));
    },
  );

  testWidgets('D3 summary dialog cancel keeps preview and never starts restore', (tester) async {
    await db.libraryDao.upsertAudio(scannedAudio());
    final artifact = await dbIntoArtifact(db);
    gateway.docs['good.json'] = artifact;
    gateway.pickedUri = 'good.json';
    await _pumpRoute(tester, db, gateway, '/mine/settings/restore');
    await tester.tap(find.text('选择备份文件'));
    await tester.pumpAndSettle();

    final docsBefore = Map<String, String>.from(gateway.docs);
    await tester.tap(find.text('先备份当前数据并继续'));
    await tester.pumpAndSettle();
    expect(find.text('用备份覆盖当前数据？'), findsOneWidget);
    expect(find.textContaining('歌单：'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, '再想想'));
    await tester.pumpAndSettle();
    expect(find.text('用备份覆盖当前数据？'), findsNothing);
    expect(find.byType(RestorePage), findsOneWidget);
    expect(find.text('恢复预览'), findsOneWidget);
    expect(gateway.docs.length, docsBefore.length);
    expect(find.textContaining('已恢复'), findsNothing);
  });

  testWidgets('keyboard Enter activates export and controls have 48dp targets at 2x text', (
    tester,
  ) async {
    await _pumpRoute(tester, db, gateway, '/mine/settings/backup', width: 360, textScale: 2);
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(BackButton)).width, greaterThanOrEqualTo(48));
    expect(tester.getSize(find.byType(BackButton)).height, greaterThanOrEqualTo(48));
    final exportButton = find
        .ancestor(of: find.text('导出备份'), matching: find.byWidgetPredicate((w) => w is FilledButton))
        .first;
    await tester.ensureVisible(exportButton);
    await tester.pump();
    expect(tester.getSize(exportButton).height, greaterThanOrEqualTo(48));

    // Real keyboard traversal: Tab once focuses BackButton, Tab again export.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final focusedContext = tester.binding.focusManager.primaryFocus?.context;
    expect(
      focusedContext != null &&
          find
              .descendant(of: find.byWidget(focusedContext.widget), matching: find.text('导出备份'))
              .evaluate()
              .isNotEmpty,
      isTrue,
      reason: 'Expected second Tab stop to focus the export button, got $focusedContext',
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(gateway.docs.keys.where((k) => k.startsWith('minusic-')), isNotEmpty);
  });

  testWidgets(
    'commit finishing after RestorePage is unmounted still refreshes providers and records result',
    (tester) async {
      await db.libraryDao.upsertAudio(scannedAudio());
      await db.favoriteDao.setFavorite('track-fab096379bd8eb3636966d5649a975de', true);
      gateway.docs['good.json'] = await dbIntoArtifact(db);
      await db.delete(db.favorites).go();

      final container = await _pumpRoute(tester, db, gateway, '/mine/settings/restore');
      final countSub = container.listen(favoriteCountProvider, (_, _) {}, fireImmediately: true);
      addTearDown(countSub.close);
      await tester.runAsync(() => pumpEventQueue());
      expect(container.read(favoriteCountProvider).value, 0);

      final started = Completer<void>();
      final release = Completer<void>();
      gateway.onCreate = () async {
        if (!started.isCompleted) started.complete();
        await release.future;
      };

      gateway.pickedUri = 'good.json';
      await tester.tap(find.text('选择备份文件'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('先备份当前数据并继续'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, '备份并恢复'));
      await tester.pump();
      await tester.runAsync(() => started.future);

      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 100));
      });
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            locale: const Locale('zh'),
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: SettingsPage()),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(RestorePage), findsNothing);

      release.complete();
      await tester.runAsync(() => pumpEventQueue());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(await db.favoriteDao.isFavorite('track-fab096379bd8eb3636966d5649a975de'), isTrue);
      expect(container.read(lastRestoreResultProvider), isNull);
      expect(find.textContaining('已恢复，原数据已安全备份'), findsOneWidget);
      await tester.runAsync(() => pumpEventQueue());
      await tester.pump();
      expect(await container.read(favoriteCountProvider.future), 1);
    },
  );

  testWidgets('a later failed attempt never re-shows the previous success banner on Settings', (
    tester,
  ) async {
    await db.libraryDao.upsertAudio(scannedAudio());
    await db.favoriteDao.setFavorite('track-fab096379bd8eb3636966d5649a975de', true);
    gateway.docs['good.json'] = await dbIntoArtifact(db);
    await db.delete(db.favorites).go();

    final container = await _pumpRoute(tester, db, gateway, '/mine/settings/restore');
    gateway.pickedUri = 'good.json';
    await tester.tap(find.text('选择备份文件'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('先备份当前数据并继续'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '备份并恢复'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.textContaining('已恢复，原数据已安全备份'), findsOneWidget);

    final router = GoRouter.of(tester.element(find.byType(SettingsPage)));
    router.go('/mine/settings/restore');
    await tester.pumpAndSettle();
    expect(find.byType(RestorePage), findsOneWidget);
    expect(container.read(lastRestoreResultProvider), isNull);

    gateway.pickedUri = 'good.json';
    await tester.tap(find.text('选择备份文件'));
    await tester.pumpAndSettle();
    gateway.createError = const BackupDocumentFailure('backup_io_error', 'disk full');
    await tester.tap(find.text('先备份当前数据并继续'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '备份并恢复'));
    await tester.pumpAndSettle();
    expect(find.byType(RestorePage), findsOneWidget);
    expect(find.text('备份读写失败，请检查存储空间与来源权限；当前数据未改动'), findsOneWidget);
    expect(container.read(lastRestoreResultProvider), isNull);

    router.go('/mine/settings');
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.textContaining('已恢复，原数据已安全备份'), findsNothing);
  });

  for (final width in [360.0, 390.0, 480.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('restore fits ${width}dp at ${scale}x with 48dp controls and no overflow', (
        tester,
      ) async {
        await db.libraryDao.upsertAudio(scannedAudio());
        await db.favoriteDao.setFavorite('track-fab096379bd8eb3636966d5649a975de', true);
        gateway.docs['good.json'] = await dbIntoArtifact(db);
        await _pumpRoute(
          tester,
          db,
          gateway,
          '/mine/settings/restore',
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        expect(tester.getSize(find.byType(BackButton)).height, greaterThanOrEqualTo(48));
        expect(tester.getSize(find.byType(BackButton)).width, greaterThanOrEqualTo(48));

        final pickButton = find
            .ancestor(
              of: find.text('选择备份文件'),
              matching: find.byWidgetPredicate((w) => w is FilledButton),
            )
            .first;
        await tester.ensureVisible(pickButton);
        await tester.pump();
        expect(tester.getSize(pickButton).height, greaterThanOrEqualTo(48));

        gateway.pickedUri = 'good.json';
        await tester.tap(pickButton);
        await tester.pumpAndSettle();
        expect(find.text('恢复预览'), findsOneWidget);
        expect(find.textContaining('手动分类'), findsNothing);
        expect(tester.takeException(), isNull);

        final confirm = find
            .ancestor(
              of: find.text('先备份当前数据并继续'),
              matching: find.byWidgetPredicate((w) => w is FilledButton),
            )
            .first;
        await tester.ensureVisible(confirm);
        await tester.pump();
        expect(tester.getSize(confirm).height, greaterThanOrEqualTo(48));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('restore pick button supports Tab and Enter keyboard activation', (tester) async {
    await db.libraryDao.upsertAudio(scannedAudio());
    gateway.docs['good.json'] = await dbIntoArtifact(db);
    gateway.pickedUri = 'good.json';
    await _pumpRoute(tester, db, gateway, '/mine/settings/restore', width: 360, textScale: 2);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final focusedContext = tester.binding.focusManager.primaryFocus?.context;
    expect(
      focusedContext != null &&
          find
              .descendant(of: find.byWidget(focusedContext.widget), matching: find.text('选择备份文件'))
              .evaluate()
              .isNotEmpty,
      isTrue,
      reason: 'Expected second Tab stop to focus pick button',
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('恢复预览'), findsOneWidget);
  });
}

Future<String> dbIntoArtifact(AppDatabase db) async {
  final rows = await db.select(db.favorites).get();
  final payload = BackupPayload(
    createdAt: DateTime.utc(2026, 12, 24, 10),
    favorites: [for (final r in rows) FavoriteBackup(trackId: r.trackId, addedAtMs: r.addedAt)],
    playlists: const [],
    playlistItems: const [],
    history: const [],
    settings: const [SettingBackup(key: 'appearance', value: 'light')],
  );
  return BackupCodec.encode(payload);
}
