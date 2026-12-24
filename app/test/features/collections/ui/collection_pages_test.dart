import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/collections/ui/favorites_page.dart';
import 'package:minusic/features/collections/ui/mine_page.dart';
import 'package:minusic/features/collections/ui/playlist_detail_page.dart';
import 'package:minusic/features/collections/ui/playlists_page.dart';
import 'package:minusic/features/collections/ui/recent_page.dart';
import '../../../helpers/task5_page_harness.dart';
import '../../library/fixtures.dart';

void main() {
  testWidgets('mine cards show live collection counts', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await db.favoriteDao.setFavorite('recording-1', true);
    await db.historyDao.record(trackId: 'recording-1', playedAt: DateTime.now(), listenedMs: 30000);
    await db.playlistDao.createPlaylist('通勤');
    await pumpTask5Page(tester, database: db, path: '/mine', page: const MinePage());

    expect(find.text('收藏'), findsOneWidget);
    expect(find.text('最近播放'), findsOneWidget);
    expect(find.text('歌单'), findsOneWidget);
    expect(find.text('1 首'), findsNWidgets(2));
    expect(find.text('1 个'), findsOneWidget);
  });

  testWidgets('favorite removal keeps an offline row undoable', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await db.favoriteDao.setFavorite('recording-1', true);
    await db.libraryDao.setSourceAvailability('media-store', 'offline');
    await pumpTask5Page(tester, database: db, path: '/mine/favorites', page: const FavoritesPage());
    expect(find.text('夜航'), findsOneWidget);
    expect(find.text('来源已离线'), findsWidgets);

    await tester.tap(find.byTooltip('取消收藏夜航'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('已取消收藏《夜航》'), findsOneWidget);
    expect(find.text('还没有收藏的歌曲。在歌曲菜单里点收藏。'), findsOneWidget);

    await tester.tap(find.text('撤销'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('夜航'), findsOneWidget);
    expect(await db.favoriteDao.isFavorite('recording-1'), isTrue);
  });

  testWidgets('clearing recent history confirms and preserves favorites', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await db.favoriteDao.setFavorite('recording-1', true);
    await db.historyDao.record(trackId: 'recording-1', playedAt: DateTime.now(), listenedMs: 30000);
    await pumpTask5Page(tester, database: db, path: '/mine/recent', page: const RecentPage());
    expect(find.text('夜航'), findsOneWidget);

    await tester.tap(find.text('清空最近播放'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(TextButton, '清空最近播放'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('还没有播放记录'), findsOneWidget);
    expect(await db.favoriteDao.isFavorite('recording-1'), isTrue);
    expect(find.text('已清空最近播放记录'), findsOneWidget);
    expect(find.text('撤销'), findsNothing);
  });

  testWidgets('playlist detail removes one duplicate and restores it on undo', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    final id = await db.playlistDao.createPlaylist('通勤');
    await db.playlistDao.addTrack(id, 'recording-1');
    await db.playlistDao.addTrack(id, 'recording-1');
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

  testWidgets('playlists empty state has a concrete next action', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await pumpTask5Page(tester, database: db, path: '/mine/playlists', page: const PlaylistsPage());
    expect(find.textContaining('还没有歌单'), findsOneWidget);
    expect(find.text('新建歌单'), findsOneWidget);
  });
}
