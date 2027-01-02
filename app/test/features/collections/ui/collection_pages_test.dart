// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/collections/ui/favorites_page.dart';
import 'package:minusic/features/collections/ui/mine_page.dart';
import 'package:minusic/features/collections/ui/playlist_detail_page.dart';
import 'package:minusic/features/collections/ui/playlist_widgets.dart';
import 'package:minusic/features/collections/ui/recent_page.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/app_dialog.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/icons.dart';

import '../../../helpers/task5_page_harness.dart';
import '../../library/fixtures.dart';

void main() {
  testWidgets('mine cards show live collection counts', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await db.favoriteDao.setFavorite('track-fab096379bd8eb3636966d5649a975de', true);
    await db.historyDao.record(
      trackId: 'track-fab096379bd8eb3636966d5649a975de',
      playedAt: DateTime.now(),
      listenedMs: 30000,
    );
    await db.playlistDao.createPlaylist('通勤');
    await pumpTask5Page(tester, database: db, path: '/mine', page: const MinePage());

    expect(find.text('把喜欢的留在这里'), findsOneWidget);
    expect(find.text('收藏'), findsOneWidget);
    expect(find.text('最近播放'), findsOneWidget);
    expect(find.text('分类'), findsNothing);
    expect(find.text('流派'), findsNothing);
    expect(find.text('歌手'), findsOneWidget);
    expect(find.text('专辑'), findsOneWidget);
    expect(find.text('1 张'), findsOneWidget);
    expect(find.text('歌单'), findsOneWidget);
    expect(find.text('通勤'), findsOneWidget);
    expect(find.text('1 首'), findsOneWidget);
    expect(find.text('今日 1 首'), findsOneWidget);
    expect(find.byKey(const Key('favorites-play-now')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('favorites-play-now'))).height,
      greaterThanOrEqualTo(44),
    );
    expect(find.text('1 个 · 0 首'), findsOneWidget);
  });

  testWidgets('favorite removal keeps an offline row undoable', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await db.favoriteDao.setFavorite('track-fab096379bd8eb3636966d5649a975de', true);
    await db.libraryDao.setSourceAvailability('media-store', 'offline');
    await pumpTask5Page(tester, database: db, path: '/mine/favorites', page: const FavoritesPage());
    expect(find.text('夜航'), findsOneWidget);
    // Offline favorites stay listed (references preserved); availability
    // detail lives in the song menu, the Spotify row shows title/artist only.

    await tester.tap(find.byTooltip('取消收藏夜航'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('已取消收藏《夜航》'), findsOneWidget);
    expect(find.text('还没有收藏的歌曲。在歌曲菜单里点收藏。'), findsOneWidget);

    await tester.tap(find.text('撤销'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('夜航'), findsOneWidget);
    expect(await db.favoriteDao.isFavorite('track-fab096379bd8eb3636966d5649a975de'), isTrue);
  });

  testWidgets('favorites menu selects without long press and Back exits selection', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await db.favoriteDao.setFavorite('track-fab096379bd8eb3636966d5649a975de', true);
    await pumpTask5Page(tester, database: db, path: '/mine/favorites', page: const FavoritesPage());

    await tester.tap(find.byTooltip('更多歌曲操作'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('选择'));
    await tester.pumpAndSettle();
    expect(find.text('已选择 1 首'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('已选择 1 首'), findsNothing);
    expect(find.text('夜航'), findsOneWidget);
  });

  testWidgets('clearing recent history confirms and preserves favorites', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await db.favoriteDao.setFavorite('track-fab096379bd8eb3636966d5649a975de', true);
    await db.historyDao.record(
      trackId: 'track-fab096379bd8eb3636966d5649a975de',
      playedAt: DateTime.now(),
      listenedMs: 30000,
    );
    await pumpTask5Page(tester, database: db, path: '/mine/recent', page: const RecentPage());
    expect(find.text('夜航'), findsOneWidget);
    expect(tester.widget(find.byKey(const Key('recent-select'))), isA<UiIconButton>());
    expect(find.widgetWithText(UiButton, '播放全部'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is UiIconButton && w.tooltip == '更多歌曲操作'), findsWidgets);

    expect(find.text('清空最近播放'), findsNothing);
    await tester.tap(find.byKey(const Key('recent-select')));
    await tester.pump();
    expect(find.text('播放全部'), findsOneWidget);
    await pumpTask5Page(
      tester,
      database: db,
      path: '/settings/history',
      page: const HistoryManagementPage(),
    );
    await tester.tap(find.text('清空最近播放'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(AppDialog), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    await tester.tap(
      find.descendant(
        of: find.byType(AppDialog),
        matching: find.widgetWithText(UiButton, '清空最近播放'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('还没有播放记录'), findsOneWidget);
    expect(await db.favoriteDao.isFavorite('track-fab096379bd8eb3636966d5649a975de'), isTrue);
    expect(find.text('已清空最近播放记录'), findsOneWidget);
    expect(find.text('撤销'), findsNothing);
  });

  testWidgets('playlist detail removes one duplicate and restores it on undo', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    final id = await db.playlistDao.createPlaylist('通勤');
    await db.playlistDao.addTrack(id, 'track-fab096379bd8eb3636966d5649a975de');
    await db.playlistDao.addTrack(id, 'track-fab096379bd8eb3636966d5649a975de');
    await pumpTask5Page(
      tester,
      database: db,
      path: '/mine/playlists/$id',
      page: PlaylistDetailPage(playlistId: id),
    );
    expect(find.text('通勤'), findsOneWidget);
    expect(find.text('播放全部'), findsOneWidget);
    expect(await db.playlistDao.watchItems(id).first.then((items) => items.length), 2);

    await tester.tap(find.byTooltip('更多歌曲操作').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('移出歌单'));
    await tester.pumpAndSettle();
    expect(await db.playlistDao.watchItems(id).first.then((items) => items.length), 1);

    await tester.tap(find.text('撤销'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final restored = await db.playlistDao.watchItems(id).first;
    expect(restored, hasLength(2));
    expect(restored.map((item) => item.position), [0, 1]);
  });

  testWidgets('mine embeds zero-playlist empty state with create-first CTA', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await pumpTask5Page(tester, database: db, path: '/mine', page: const MinePage());
    expect(find.textContaining('还没有歌单'), findsOneWidget);
    expect(find.text('新建第一个歌单'), findsOneWidget);
    expect(find.byKey(const Key('mine-playlist-new')), findsOneWidget);
  });

  testWidgets('playlist item menu moves by id without dragging', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await db.libraryDao.upsertAudio(
      scannedAudio(externalId: '2', identityKey: 'track-2', title: '晚风'),
    );
    final id = await db.playlistDao.createPlaylist('通勤');
    final first = await db.playlistDao.addTrack(id, 'track-fab096379bd8eb3636966d5649a975de');
    await db.playlistDao.addTrack(id, stableTrackIdForFile('media-store:2'));
    await pumpTask5Page(
      tester,
      database: db,
      path: '/mine/playlists/$id',
      page: PlaylistDetailPage(playlistId: id),
    );

    await tester.tap(find.byTooltip('更多歌曲操作').first);
    await tester.pumpAndSettle();
    expect(find.text('上移'), findsOneWidget);
    expect(find.text('下移'), findsOneWidget);
    expect(find.text('关闭'), findsOneWidget);
    await tester.tap(find.text('下移'));
    await tester.pumpAndSettle();

    final items = await db.playlistDao.watchItems(id).first;
    expect(items.first.trackId, stableTrackIdForFile('media-store:2'));
    expect(items.last.itemId, first);
    expect(find.text('撤销'), findsNothing);
  });

  testWidgets('favorites loads beyond five hundred entries', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.transaction(() async {
      for (var i = 1; i <= 501; i += 1) {
        await db.libraryDao.upsertAudio(
          scannedAudio(externalId: '$i', identityKey: 'track-$i', title: 'Track $i'),
        );
        await db.favoriteDao.setFavorite(
          stableTrackIdForFile('media-store:$i'),
          true,
          now: DateTime(2026, 1, 1, 0, 0, i),
        );
      }
    });
    await pumpTask5Page(tester, database: db, path: '/mine/favorites', page: const FavoritesPage());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);
    final container = ProviderScope.containerOf(tester.element(find.byType(FavoritesPage)));
    expect(
      container.read(favoritesProvider).hasError,
      isFalse,
      reason: '${container.read(favoritesProvider)}',
    );
    expect(find.byType(CustomScrollView), findsWidgets);
    // Hero meta reflects the loaded favorite count before scrolling away.
    expect(find.textContaining('500 首'), findsWidgets);

    await _flingUntilText(tester, '加载更多');
    expect(find.text('加载更多'), findsOneWidget);
    await tester.tap(find.text('加载更多'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await _flingUntilText(tester, 'Track 1');
    expect(find.text('Track 1'), findsOneWidget);
  });

  testWidgets('recent loads beyond five hundred distinct tracks', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.transaction(() async {
      for (var i = 1; i <= 501; i += 1) {
        await db.libraryDao.upsertAudio(
          scannedAudio(externalId: '$i', identityKey: 'track-$i', title: 'Track $i'),
        );
        await db.historyDao.record(
          trackId: stableTrackIdForFile('media-store:$i'),
          playedAt: DateTime(2026, 1, 1, 0, 0, i),
          listenedMs: 30000,
        );
      }
    });
    await pumpTask5Page(tester, database: db, path: '/mine/recent', page: const RecentPage());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);

    await _flingUntilText(tester, '加载更多');
    expect(find.text('加载更多'), findsOneWidget);
    await tester.tap(find.text('加载更多'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await _flingUntilText(tester, 'Track 1');
    expect(find.text('Track 1'), findsOneWidget);
  });

  testWidgets('undo unfavorite keeps original addedAt order instead of jumping to top', (
    tester,
  ) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio(identityKey: 'old-track', title: '早收藏'));
    await db.libraryDao.upsertAudio(
      scannedAudio(externalId: '2', identityKey: 'new-track', title: '晚收藏'),
    );
    await db.favoriteDao.setFavorite(
      stableTrackIdForFile('media-store:1'),
      true,
      now: DateTime(2026, 1, 1),
    );
    await db.favoriteDao.setFavorite(
      stableTrackIdForFile('media-store:2'),
      true,
      now: DateTime(2026, 1, 2),
    );
    await pumpTask5Page(tester, database: db, path: '/mine/favorites', page: const FavoritesPage());
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byTooltip('取消收藏早收藏'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('撤销'));
    await tester.pump(const Duration(milliseconds: 200));

    final rows = await (db.select(db.favorites)).get();
    final restored = rows.firstWhere((r) => r.trackId == stableTrackIdForFile('media-store:1'));
    expect(restored.addedAt, DateTime(2026, 1, 1).millisecondsSinceEpoch);
    expect(
      tester.getTopLeft(find.text('晚收藏')).dy,
      lessThan(tester.getTopLeft(find.text('早收藏')).dy),
    );
  });
  testWidgets('playlist detail top bar search filters and more sheet acts', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio(title: '夜航'));
    await db.libraryDao.upsertAudio(
      scannedAudio(externalId: '2', identityKey: 'track-2', title: '晚风'),
    );
    final id = await db.playlistDao.createPlaylist('通勤');
    await db.playlistDao.addTrack(id, 'track-fab096379bd8eb3636966d5649a975de');
    await db.playlistDao.addTrack(id, stableTrackIdForFile('media-store:2'));
    await pumpTask5Page(
      tester,
      database: db,
      path: '/mine/playlists/$id',
      page: PlaylistDetailPage(playlistId: id),
    );
    // v1.13.3 top bar: back + search + more only.
    expect(find.byKey(const Key('playlist-detail-back')), findsOneWidget);
    expect(find.byKey(const Key('playlist-detail-search')), findsOneWidget);
    expect(find.byKey(const Key('playlist-detail-more')), findsOneWidget);
    expect(find.text('夜航'), findsOneWidget);
    expect(find.text('晚风'), findsOneWidget);

    await tester.tap(find.byKey(const Key('playlist-detail-search')));
    await tester.pumpAndSettle();
    expect(find.text('夜航'), findsNothing);
    await tester.enterText(find.byKey(const Key('playlist-detail-search-field')), '夜');
    await tester.pumpAndSettle();
    expect(find.text('夜航'), findsOneWidget);
    expect(find.text('晚风'), findsNothing);
    await tester.enterText(find.byKey(const Key('playlist-detail-search-field')), '不存在');
    await tester.pumpAndSettle();
    expect(find.text('本歌单没有匹配的歌曲'), findsOneWidget);
    await tester.tap(find.text('清除搜索'));
    await tester.pumpAndSettle();
    expect(find.text('晚风'), findsOneWidget);

    // More sheet carries rename / add songs / delete.
    await tester.tap(find.byKey(const Key('playlist-detail-more')));
    await tester.pumpAndSettle();
    expect(find.text('重命名'), findsOneWidget);
    expect(find.text('添加歌曲'), findsOneWidget);
    expect(find.text('删除歌单'), findsOneWidget);
    await tester.tap(find.text('添加歌曲'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('playlist-add-songs-search')), findsOneWidget);
    await tester.tap(find.text('晚风').last);
    await tester.pumpAndSettle();
    expect(await db.playlistDao.watchItems(id).first, hasLength(2));
    await tester.tap(find.text('添加 (1)'));
    await tester.pumpAndSettle();
    final items = await db.playlistDao.watchItems(id).first;
    expect(items, hasLength(3));
  });

  testWidgets('add songs tabs filter and preserve selection, with no menu affordance', (
    tester,
  ) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio(title: '夜航'));
    await db.libraryDao.upsertAudio(
      scannedAudio(externalId: '2', identityKey: 'track-2', title: '晚风'),
    );
    final id = await db.playlistDao.createPlaylist('通勤');
    await db.playlistDao.addTrack(id, stableTrackIdForFile('media-store:1'));
    await pumpTask5Page(
      tester,
      database: db,
      path: '/mine/playlists/$id',
      page: PlaylistDetailPage(playlistId: id),
    );
    await tester.pumpAndSettle();
    await db.favoriteDao.setFavorite(stableTrackIdForFile('media-store:2'), true);
    await db.historyDao.record(
      trackId: stableTrackIdForFile('media-store:1'),
      playedAt: DateTime.now(),
      listenedMs: 30000,
    );
    final menuIconFinder = find.byWidgetPredicate(
      (w) => w is MinusicIcon && w.icon == MinusicIcons.more,
    );
    expect(menuIconFinder, findsWidgets);

    await tester.tap(find.byKey(const Key('playlist-detail-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('添加歌曲'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('playlist-add-songs-search')), findsOneWidget);
    expect(menuIconFinder, findsNothing);
    expect(
      find.byWidgetPredicate((w) => w is MinusicIcon && w.icon == MinusicIcons.listPlus),
      findsNothing,
    );
    expect(find.text('所有音乐'), findsOneWidget);
    await tester.tap(find.text('收藏'));
    await tester.pumpAndSettle();
    expect(find.text('夜航'), findsNothing);
    await tester.tap(find.text('晚风'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('最近播放'));
    await tester.pumpAndSettle();
    expect(find.text('晚风'), findsNothing);
    expect(find.text('夜航'), findsOneWidget);
    expect(await db.playlistDao.watchItems(id).first, hasLength(1));
    await tester.tap(find.text('添加 (1)'));
    await tester.pumpAndSettle();
    final items = await db.playlistDao.watchItems(id).first;
    expect(items, hasLength(2));
    expect(items.last.trackId, stableTrackIdForFile('media-store:2'));
  });

  testWidgets('add songs page loads past the first 60 tracks', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    for (var i = 1; i <= 65; i++) {
      final label = i.toString().padLeft(2, '0');
      await db.libraryDao.upsertAudio(
        scannedAudio(externalId: '$i', identityKey: 'track-$i', title: '曲目$label'),
      );
    }
    final id = await db.playlistDao.createPlaylist('长歌单');
    await pumpTask5Page(
      tester,
      database: db,
      path: '/mine/playlists/$id',
      page: PlaylistDetailPage(playlistId: id),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('添加歌曲'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('playlist-add-songs-list')), findsOneWidget);
    expect(find.text('曲目65'), findsNothing);

    // Scrolling to the bottom triggers PagedTrackList.loadMore().
    for (var attempt = 0; attempt < 30; attempt++) {
      if (find.text('曲目65').evaluate().isNotEmpty) break;
      await tester.fling(
        find.byKey(const Key('playlist-add-songs-list')),
        const Offset(0, -3000),
        3000,
      );
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('曲目65'), findsOneWidget);

    await tester.ensureVisible(find.text('曲目65'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('曲目65'));
    await tester.pumpAndSettle();
    expect(find.text('所有音乐').hitTestable(), findsOneWidget);
    expect(find.byKey(const Key('playlist-add-songs-search')).hitTestable(), findsOneWidget);
    await tester.tap(find.text('添加 (1)'));
    await tester.pumpAndSettle();
    final items = await db.playlistDao.watchItems(id).first;
    expect(items, hasLength(1));
    expect(items.single.trackId, stableTrackIdForFile('media-store:65'));
  });

  test('formatPlaylistLastUsed localizes month-day and full dates for zh and en', () {
    final now = DateTime(2026, 12, 30, 15, 0);
    final sameDay = DateTime(2026, 12, 30, 9, 5);
    final sameYear = DateTime(2026, 6, 3, 10, 0);
    final otherYear = DateTime(2025, 6, 3, 10, 0);

    expect(formatPlaylistLastUsed(sameDay, now: now, localeTag: 'zh'), '09:05');
    expect(formatPlaylistLastUsed(sameYear, now: now, localeTag: 'zh'), '6月3日');
    expect(formatPlaylistLastUsed(otherYear, now: now, localeTag: 'zh'), '2025年6月3日');
    expect(
      formatPlaylistLastUsed(sameYear, now: now, localeTag: 'en'),
      DateFormat.MMMd('en').format(sameYear),
    );
    expect(formatPlaylistLastUsed(sameYear, now: now, localeTag: 'en'), 'Jun 3');
    expect(formatPlaylistLastUsed(otherYear, now: now, localeTag: 'en'), 'Jun 3, 2025');
  });

  testWidgets('recent group headers render English DateFormat when locale is en', (tester) async {
    final db = task5TestDatabase();
    await db.libraryDao.upsertAudio(scannedAudio());
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day - 5);
    await db.historyDao.record(
      trackId: 'track-fab096379bd8eb3636966d5649a975de',
      playedAt: day.add(const Duration(hours: 10)),
      listenedMs: 30000,
    );

    final router = GoRouter(
      initialLocation: '/mine/recent',
      routes: [GoRoute(path: '/mine/recent', builder: (_, _) => const HistoryManagementPage())],
    );
    final container = ProviderContainer(overrides: [appDatabaseProvider.overrideWithValue(db)]);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      router.dispose();
      container.dispose();
      await db.close();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.text(DateFormat.yMMMd('en').format(day)), findsOneWidget);
    expect(find.textContaining('年'), findsNothing);
  });

  testWidgets('playlist sheets omit top-right close X and close via handle or back', (
    tester,
  ) async {
    Future<void> settleBounded() async {
      await tester.pump();
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    final id = await db.playlistDao.createPlaylist('通勤');
    await db.playlistDao.addTrack(id, 'track-fab096379bd8eb3636966d5649a975de');
    await pumpTask5Page(
      tester,
      database: db,
      path: '/mine/playlists/$id',
      page: PlaylistDetailPage(playlistId: id),
    );
    await settleBounded();

    void expectNoHeaderCloseButton(Finder titleFinder) {
      final headerRow = find.ancestor(of: titleFinder, matching: find.byType(Row)).first;
      expect(find.descendant(of: headerRow, matching: find.byType(IconButton)), findsNothing);
      expect(find.descendant(of: headerRow, matching: find.byType(UiIconButton)), findsNothing);
      expect(
        find.descendant(
          of: headerRow,
          matching: find.byWidgetPredicate((w) => w is MinusicIcon && w.icon == MinusicIcons.close),
        ),
        findsNothing,
      );
    }

    // 1) Playlist more sheet: closes by tapping the drag handle.
    await tester.tap(find.byKey(const Key('playlist-detail-more')));
    await settleBounded();
    final moreSheetTitle = find.byWidgetPredicate(
      (w) => w is Text && w.data == '通勤' && w.style?.fontWeight == FontWeight.w600,
    );
    expect(moreSheetTitle, findsOneWidget);
    expectNoHeaderCloseButton(moreSheetTitle);
    expect(find.byTooltip('关闭'), findsNothing);
    expect(find.text('重命名'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('向下拖动或点按关闭面板'));
    await settleBounded();
    expect(find.text('重命名'), findsNothing);

    // 2) Item menu sheet: bottom 关闭 action row kept, header X removed.
    await tester.tap(find.byTooltip('更多歌曲操作').first);
    await settleBounded();
    final itemSheetTitle = find.byWidgetPredicate(
      (w) => w is Text && w.data == '更多歌曲操作' && w.style?.fontWeight == FontWeight.w600,
    );
    expect(itemSheetTitle, findsOneWidget);
    expectNoHeaderCloseButton(itemSheetTitle);
    expect(find.text('关闭'), findsOneWidget);
    expect(find.byTooltip('关闭'), findsNothing);
    await tester.binding.handlePopRoute();
    await settleBounded();
    expect(find.text('上移'), findsNothing);

    // 3) Add songs page: header X removed, input clear button kept and working.
    await tester.tap(find.byKey(const Key('playlist-detail-more')));
    await settleBounded();
    await tester.tap(find.text('添加歌曲'));
    await settleBounded();
    final addSheetTitle = find.byWidgetPredicate(
      (w) => w is Text && w.data == '添加歌曲' && w.style?.fontWeight == FontWeight.w600,
    );
    expect(addSheetTitle, findsOneWidget);
    final toolbar = find.ancestor(of: addSheetTitle, matching: find.byType(NavigationToolbar));
    expect(toolbar, findsOneWidget);
    expect(find.descendant(of: toolbar, matching: find.byType(IconButton)), findsNothing);
    expect(find.descendant(of: toolbar, matching: find.byType(UiIconButton)), findsOneWidget);
    expect(
      find.descendant(
        of: toolbar,
        matching: find.byWidgetPredicate((w) => w is MinusicIcon && w.icon == MinusicIcons.back),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: toolbar,
        matching: find.byWidgetPredicate((w) => w is MinusicIcon && w.icon == MinusicIcons.close),
      ),
      findsNothing,
    );
    expect(find.byTooltip('关闭'), findsNothing);

    await tester.enterText(find.byKey(const Key('playlist-add-songs-search')), '夜');
    await settleBounded();
    expect(find.byTooltip('清除搜索'), findsOneWidget);
    await tester.tap(find.byTooltip('清除搜索'));
    await settleBounded();
    final searchField = tester.widget<TextField>(
      find.byKey(const Key('playlist-add-songs-search')),
    );
    expect(searchField.controller!.text, isEmpty);

    await tester.binding.handlePopRoute();
    await settleBounded();
    expect(find.byKey(const Key('playlist-add-songs-search')), findsNothing);
  });
}

Future<void> _flingUntilText(WidgetTester tester, String text) async {
  for (var attempt = 0; attempt < 100; attempt += 1) {
    if (find.text(text).evaluate().isNotEmpty) return;
    final scrollable = find.byType(Scrollable).first;
    await tester.fling(scrollable, const Offset(0, -5000), 10000);
    await tester.pump();
  }
  fail('Did not reach $text after scrolling the collection');
}
