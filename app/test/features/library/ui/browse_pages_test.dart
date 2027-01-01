import 'package:minusic/shared/widgets/app_list_row.dart';
// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/library/ui/artists_page.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/features/library/ui/filtered_tracks_page.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/search_page.dart';
import 'package:minusic/features/library/ui/sources_page.dart';
import 'package:minusic/features/library/ui/track_info_page.dart';

import '../../../helpers/task5_page_harness.dart';
import '../../library/fixtures.dart';

void main() {
  testWidgets('artists shows distinct track counts and survives 2x text', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await db.libraryDao.upsertAudio(scannedAudio(externalId: '2', identityKey: 'r2', title: '晚风'));
    await db.libraryDao.upsertAudio(
      scannedAudio(externalId: '3', identityKey: 'r3', artist: '另一位', title: '远星'),
    );
    await pumpTask5Page(
      tester,
      database: db,
      path: '/library/artists',
      page: const ArtistsPage(),
      textScale: 2,
    );

    expect(find.text('林一'), findsOneWidget);
    // B gallery grid (2026-12-29): each artist shows its track-count subline.
    expect(find.text('2 首'), findsOneWidget);
    expect(find.text('另一位'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('search switches scopes and aligns song selection controls', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio(title: '夜航'));
    await db.playlistDao.createPlaylist('夜航歌单');
    await pumpTask5Page(tester, database: db, path: '/library/search', page: const SearchPage());
    expect(find.text('全部'), findsNothing);
    expect(find.text('分类'), findsNothing);
    for (final chip in ['歌曲', '歌手', '歌单', '专辑', '选择']) {
      expect(find.text(chip), findsWidgets, reason: chip);
    }

    await tester.tap(find.text('专辑'));
    await tester.pumpAndSettle();
    expect(find.text('测试专辑'), findsOneWidget);
    await tester.tap(find.text('歌曲'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '夜');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('夜航'), findsOneWidget);
    expect(find.text('夜航歌单'), findsNothing);
    final hold = await tester.startGesture(tester.getCenter(find.text('夜航')));
    await tester.pump(const Duration(milliseconds: 449));
    expect(find.text('已选择 1 首'), findsNothing);
    await tester.pump(const Duration(milliseconds: 1));
    await hold.up();
    await tester.pumpAndSettle();
    expect(find.text('已选择 1 首'), findsOneWidget);
    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('选择'));
    await tester.pumpAndSettle();
    expect(find.text('歌手'), findsNothing);
    final boxes = find.byType(AppCheckbox);
    expect(boxes, findsNWidgets(2));
    expect(tester.getCenter(boxes.first).dx, tester.getCenter(boxes.last).dx);
    await tester.tap(find.text('全选'));
    await tester.pumpAndSettle();
    expect(find.text('已选择 1 首'), findsOneWidget);
    expect(find.text('删除'), findsOneWidget);
    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();
    expect(find.text('从曲库移除 1 首歌曲？'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '夜航');
    await tester.pumpAndSettle();
    expect(find.text('已选择 0 首'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '夜');
    await tester.pumpAndSettle();
    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('歌单'));
    await tester.pumpAndSettle();
    expect(find.text('夜航歌单'), findsOneWidget);
    await tester.tap(find.text('歌曲'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('清除搜索'), findsOneWidget);
    expect(find.byTooltip('关闭'), findsNothing);

    await tester.enterText(find.byType(TextField), '不存在的歌曲');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.textContaining('没有找到「不存在的歌曲」'), findsOneWidget);
  });

  testWidgets('sources keeps revoked tracks visible and offers recovery', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await db.libraryDao.setSourceAvailability('media-store', 'revoked');
    await pumpTask5Page(tester, database: db, path: '/library/sources', page: const SourcesPage());

    expect(find.text('设备音频'), findsOneWidget);
    expect(find.textContaining('授权已撤销'), findsOneWidget);
    expect(find.text('添加文件'), findsOneWidget);
    expect(find.text('添加目录'), findsOneWidget);
  });

  testWidgets('search exposes results beyond the first keyset page', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.transaction(() async {
      for (var i = 1; i <= 61; i += 1) {
        await db.libraryDao.upsertAudio(
          scannedAudio(externalId: '$i', identityKey: 'track-$i', title: 'Song $i'),
        );
      }
    });
    await pumpTask5Page(tester, database: db, path: '/library/search', page: const SearchPage());
    await tester.enterText(find.byType(TextField), 'Song');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    await tester.fling(find.byType(CustomScrollView).first, const Offset(0, -10000), 10000);
    await tester.pumpAndSettle();
    expect(find.text('加载更多'), findsOneWidget);
    await tester.tap(find.text('加载更多'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.fling(find.byType(CustomScrollView).first, const Offset(0, -10000), 10000);
    await tester.pumpAndSettle();
    expect(find.text('Song 61'), findsOneWidget);
  });

  testWidgets('track info exposes source and format, no genre fields', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await pumpTask5Page(
      tester,
      database: db,
      path: '/library/tracks/track-fab096379bd8eb3636966d5649a975de',
      page: const TrackInfoPage(trackId: 'track-fab096379bd8eb3636966d5649a975de'),
    );

    expect(find.text('夜航'), findsOneWidget);
    expect(find.textContaining('流派'), findsNothing);
    expect(find.textContaining('audio/mpeg'), findsOneWidget);
    expect(find.text('查看来源与重连'), findsOneWidget);
    expect(find.text('编辑分类'), findsNothing);
  });

  testWidgets('library menu enters selection and Android Back exits it first', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await pumpTask5Page(tester, database: db, path: '/library', page: const LibraryPage());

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

  testWidgets('library home matches V5 geometry and multi-select flow', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await db.libraryDao.upsertAudio(scannedAudio(externalId: '2', identityKey: 'r2', title: '晚风'));
    await pumpTask5Page(tester, database: db, path: '/library', page: const LibraryPage());

    final searchRect = tester.getRect(find.byKey(librarySearchKey));
    expect(searchRect.left, 22);
    expect(searchRect.width, 346);
    expect(searchRect.top, 79);
    expect(searchRect.height, 52);

    final firstRow = tester.getRect(
      find.byKey(const ValueKey('library-track-track-fab096379bd8eb3636966d5649a975de')),
    );
    expect(firstRow.top, 143);
    expect(firstRow.left, 22);
    expect(firstRow.height, 78);
    expect(tester.getTopLeft(find.text('夜航')).dx, closeTo(90, 0.5));

    await tester.tap(find.byTooltip('多选歌曲'));
    await tester.pumpAndSettle();
    expect(find.text('已选择 0 首'), findsOneWidget);
    expect(find.byKey(libraryMultiSelectBarKey), findsOneWidget);
    expect(find.text('删除'), findsOneWidget);
    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();
    expect(find.text('同时删除本地歌曲文件'), findsNothing);

    await tester.tap(find.text('全选'));
    await tester.pumpAndSettle();
    expect(find.text('已选择 2 首'), findsOneWidget);
    await tester.tap(find.text('取消全选'));
    await tester.pumpAndSettle();
    expect(find.text('已选择 0 首'), findsOneWidget);

    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();
    expect(find.text('已选择 0 首'), findsNothing);
    expect(find.text('Minusic'), findsOneWidget);
    expect(find.byKey(librarySearchKey), findsOneWidget);
  });

  testWidgets('filtered list Android Back closes multi-select before navigation', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await pumpTask5Page(
      tester,
      database: db,
      path: '/library/artists/artist',
      page: const FilteredTracksPage(title: '歌手', params: TrackListParams(), emptyMessage: '空'),
    );

    await tester.longPress(find.text('夜航'));
    await tester.pumpAndSettle();
    expect(find.text('已选择 1 首'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('已选择 1 首'), findsNothing);
    expect(find.text('夜航'), findsOneWidget);
  });
}
