// ignore_for_file: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/ui/artist_detail_page.dart';
import 'package:minusic/features/library/ui/artists_page.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/genres_page.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/features/library/ui/search_page.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/overlay/app_overlay_host.dart';
import 'package:minusic/shared/overlay/toast_widgets.dart';
import 'package:minusic/shared/widgets/browse_cards.dart';
import 'package:minusic/shared/widgets/search_bar_shell.dart';
import 'package:minusic/shared/widgets/track_actions_sheet.dart';
import 'package:minusic/shared/widgets/track_tile.dart';

import '../../../helpers/fake_playback_engine.dart';
import '../fixtures.dart' show scannedAudio;

Future<void> settleFrames(WidgetTester tester, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  testWidgets('library to search keeps search box geometry invariant at rest and when stuck', (
    tester,
  ) async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    for (var i = 0; i < 30; i++) {
      await db.libraryDao.upsertAudio(
        scannedAudio(externalId: 'ext-$i', identityKey: 'k$i', title: 'Song $i'),
      );
    }
    final engine = FakePlaybackEngine();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    final router = GoRouter(
      initialLocation: '/library',
      routes: [
        GoRoute(
          path: '/library',
          builder: (_, _) => const Scaffold(body: LibraryPage()),
        ),
        GoRoute(
          path: '/library/search',
          builder: (_, state) => Scaffold(
            body: SearchPage(
              initialScrollOffset: state.extra is double ? state.extra as double : 0,
            ),
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          playbackEngineProvider.overrideWith((ref) async => engine),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (context, child) => AppOverlayHost(child: child ?? const SizedBox.shrink()),
        ),
      ),
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      router.dispose();
      engine.dispose();
      await db.close();
      tester.view.reset();
    });
    await settleFrames(tester);

    final rectBefore = tester.getRect(find.byKey(librarySearchKey));
    expect(rectBefore.height, 52);
    expect(rectBefore.width, closeTo(354, 0.5));
    expect(rectBefore.left, closeTo(18, 0.5));
    await tester.tap(find.byKey(librarySearchKey));
    await settleFrames(tester);
    final searchShellRect = tester.getRect(find.byKey(searchShellKey));
    expect(searchShellRect.height, 52);
    expect(searchShellRect.left, closeTo(rectBefore.left, 1));
    expect(searchShellRect.width, closeTo(rectBefore.width, 1));
    expect(searchShellRect.top, closeTo(rectBefore.top, 1));
    expect(find.byKey(sharedSearchBackKey), findsOneWidget);

    await tester.tap(find.byTooltip('返回音乐库'));
    await settleFrames(tester);
    expect(find.byKey(librarySearchKey), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -400));
    await settleFrames(tester);
    final stuckLibRect = tester.getRect(find.byKey(librarySearchKey));
    await tester.tap(find.byKey(librarySearchKey));
    await settleFrames(tester);
    final searchShellStuck = tester.getRect(find.byKey(searchShellKey));
    expect(searchShellStuck.top, closeTo(stuckLibRect.top, 1));
    expect(searchShellStuck.left, closeTo(stuckLibRect.left, 1));
    expect(searchShellStuck.width, closeTo(stuckLibRect.width, 1));
  });

  Future<void> pumpRouterPage(WidgetTester tester, AppDatabase db, Widget page, String path) async {
    final engine = FakePlaybackEngine();
    final router = GoRouter(
      initialLocation: path,
      routes: [
        GoRoute(
          path: path,
          builder: (_, _) => Scaffold(body: page),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          playbackEngineProvider.overrideWith((ref) async => engine),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (context, child) => AppOverlayHost(child: child ?? const SizedBox.shrink()),
        ),
      ),
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      router.dispose();
      engine.dispose();
    });
  }

  testWidgets('scope chips disable multi in artist scope', (tester) async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await pumpRouterPage(tester, db, const SearchPage(), '/library/search');
    await settleFrames(tester);
    await tester.tap(find.text('歌手').first);
    await settleFrames(tester, 4);
    expect(find.text('多选'), findsOneWidget);
    bool multiSelectedBefore() {
      final s = tester
          .widgetList<Semantics>(
            find.ancestor(of: find.text('多选'), matching: find.byType(Semantics)),
          )
          .where((w) => w.properties.button == true)
          .map((w) => w.properties.selected)
          .whereType<bool>();
      return s.isNotEmpty && s.first;
    }

    expect(multiSelectedBefore(), isFalse);
    await tester.tap(find.text('多选'));
    await settleFrames(tester, 4);
    expect(multiSelectedBefore(), isFalse, reason: '歌手范围下多选禁用，点按不会进入多选');
  });

  testWidgets('CategoryCoverCard is 88dp with 60dp collage and ArtistsPage fits 2x', (
    tester,
  ) async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio(genres: ['Pop']));
    await pumpRouterPage(tester, db, const GenresPage(), '/library/genres');
    await settleFrames(tester);
    expect(tester.getSize(find.byType(CategoryCoverCard).first).height, 88);
    expect(tester.getSize(find.byType(CoverCollage).first), const Size(60, 60));

    await pumpRouterPage(
      tester,
      db,
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: const ArtistsPage(),
      ),
      '/library/artists',
    );
    await settleFrames(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('song menu toggles favorite and queue in place without closing or toast', (
    tester,
  ) async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    await db.libraryDao.upsertAudio(scannedAudio());
    final engine = FakePlaybackEngine();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          playbackEngineProvider.overrideWith((ref) async => engine),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showTrackActionsSheet(
                  context,
                  data: const TrackTileData(
                    trackId: 'recording-1',
                    title: '夜航',
                    artistName: '林一',
                    availability: 'available',
                  ),
                  params: const TrackListParams(),
                ),
                child: const Text('open-menu'),
              ),
            ),
          ),
        ),
      ),
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      engine.dispose();
      await db.close();
    });
    Future<void> stepPump() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    await tester.tap(find.text('open-menu'));
    await stepPump();

    await tester.tap(find.text('收藏').first);
    await stepPump();
    expect(await db.favoriteDao.isFavorite('recording-1'), isTrue);
    expect(find.byKey(menuFavoriteKey), findsOneWidget);
    expect(find.text('取消收藏'), findsOneWidget);
    expect(find.byKey(messageToastCardKey), findsNothing);
    expect(find.text('撤销'), findsNothing);

    await tester.tap(find.text('下一首播放'));
    await stepPump();
    expect(engine.commands.where((c) => c.startsWith('queueNext:')).length, 1);
    expect(find.text('已设为下一首'), findsOneWidget);
    await tester.tap(find.text('下一首播放'));
    await stepPump();
    expect(engine.commands.where((c) => c.startsWith('undoQueue:')).length, 1);
    expect(find.byKey(menuPlayNextKey), findsOneWidget);

    await tester.tap(find.text('添加到队列'));
    await stepPump();
    expect(find.text('已加入'), findsOneWidget);
    await tester.tap(find.text('添加到队列'));
    await stepPump();
    expect(find.text('已加入'), findsNothing);
    expect(find.byKey(menuQueueAddKey), findsOneWidget);
    expect(find.byKey(messageToastCardKey), findsNothing);
  });

  testWidgets(
    'immersive detail hero 44%, inline batch 0-disabled, empty query search shows nothing',
    (tester) async {
      final db = AppDatabase.forTest(NativeDatabase.memory());
      addTearDown(db.close);
      await db.libraryDao.upsertAudio(
        scannedAudio(
          externalId: '1',
          identityKey: 't1',
          title: '夜航',
          artist: '林一',
          albumName: '夜航集',
        ),
      );
      final artists = await db.libraryDao.watchArtists().first;
      final artistId = artists.firstWhere((a) => a.name == '林一').id;
      final engine = FakePlaybackEngine();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      final router = GoRouter(
        initialLocation: '/library/artists/a1',
        routes: [
          GoRoute(
            path: '/library/artists/a1',
            builder: (_, _) => ArtistDetailPage(artistId: artistId),
          ),
          GoRoute(
            path: '/library/player',
            builder: (_, _) => const Scaffold(body: Text('player-page')),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            playbackEngineProvider.overrideWith((ref) async => engine),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            locale: const Locale('zh'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 100));
        router.dispose();
        engine.dispose();
        tester.view.reset();
      });
      await settleFrames(tester);
      final heroRect = tester.getRect(find.byKey(artistHeroKey));
      expect(heroRect.top, closeTo(0, 0.5));
      expect(heroRect.height, closeTo(844 * 0.44, 0.5));

      await tester.tap(find.byKey(artistBatchButtonKey));
      await tester.pump();
      expect(find.byKey(const Key('immersive-batch-panel')), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.widgetWithText(FilledButton, '加入歌单')).onPressed,
        isNull,
      );
      expect(
        tester.widget<FilledButton>(find.widgetWithText(FilledButton, '加入播放列表')).onPressed,
        isNull,
      );

      await tester.tap(find.byKey(const Key('immersive-search-open')));
      await settleFrames(tester, 4);
      expect(find.byKey(artistHeroKey), findsNothing);
      expect(find.byKey(artistPlayAllKey), findsNothing);
      expect(find.text('取消'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '夜航');
      await settleFrames(tester, 3);
      expect(find.text('夜航'), findsNWidgets(2));
      await tester.binding.handlePopRoute();
      await settleFrames(tester, 4);
      expect(find.byKey(artistHeroKey), findsOneWidget);
    },
  );
  testWidgets('keyboard inset changes do not drift search box position', (tester) async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await pumpRouterPage(tester, db, const SearchPage(), '/library/search');
    await settleFrames(tester);
    final before = tester.getRect(find.byKey(searchShellKey));
    tester.view.viewInsets = const FakeViewPadding(bottom: 600);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final withKeyboard = tester.getRect(find.byKey(searchShellKey));
    tester.view.resetViewInsets();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final afterKeyboard = tester.getRect(find.byKey(searchShellKey));
    expect(withKeyboard.top, closeTo(before.top, 0.5));
    expect(afterKeyboard.top, closeTo(before.top, 0.5));
    expect(find.text('搜索'), findsWidgets);
  });
}
