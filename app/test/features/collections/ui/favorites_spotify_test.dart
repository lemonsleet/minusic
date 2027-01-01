// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/collections/ui/favorites_page.dart';

import '../../../helpers/task5_page_harness.dart';
import '../../library/fixtures.dart';

void main() {
  testWidgets('favorites Spotify template: 160dp heart tile, playlist meta, no route/duration', (
    tester,
  ) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await db.favoriteDao.setFavorite('track-fab096379bd8eb3636966d5649a975de', true);
    await pumpTask5Page(tester, database: db, path: '/mine/favorites', page: const FavoritesPage());

    // 160dp heart tile.
    final tile = tester.getSize(find.byKey(const Key('favorites-hero-tile')));
    expect(tile.width, 160);
    expect(tile.height, 160);
    // Playlist meta line.
    expect(find.text('歌单 · 1 首'), findsOneWidget);
    // No route marker, no duration text on rows.
    expect(find.text('/favorites'), findsNothing);
    expect(find.text('夜航'), findsOneWidget);
  });

  testWidgets('favorites multi-select float bar offers unfavorite as third action', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await db.favoriteDao.setFavorite('track-fab096379bd8eb3636966d5649a975de', true);
    await pumpTask5Page(tester, database: db, path: '/mine/favorites', page: const FavoritesPage());

    await tester.tap(find.byTooltip('选择'));
    await tester.pump();
    // Float bar: 加入播放列表 / 加入歌单 / 取消收藏 / 删除.
    expect(find.text('加入播放列表'), findsOneWidget);
    expect(find.text('加入歌单'), findsOneWidget);
    expect(find.text('取消收藏'), findsOneWidget);
    expect(find.text('删除'), findsOneWidget);
    // 0 selected: count hidden.
    expect(find.byKey(const Key('detail-selected-count')), findsNothing);
  });

  testWidgets('favorites batch unfavorite exits selection and updates list', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await db.favoriteDao.setFavorite('track-fab096379bd8eb3636966d5649a975de', true);
    await pumpTask5Page(tester, database: db, path: '/mine/favorites', page: const FavoritesPage());

    await tester.tap(find.byTooltip('选择'));
    await tester.pump();
    await tester.tap(find.text('夜航'));
    await tester.pump();
    expect(find.text('已选择 1 首'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('取消收藏'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    // Selection exits and favorite removed.
    expect(find.byKey(const Key('detail-float-bar')), findsNothing);
    expect(await db.favoriteDao.isFavorite('track-fab096379bd8eb3636966d5649a975de'), isFalse);
    expect(find.text('还没有收藏的歌曲。在歌曲菜单里点收藏。'), findsOneWidget);
  });
}
