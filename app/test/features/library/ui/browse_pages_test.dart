// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/library/ui/artists_page.dart';
import 'package:minusic/features/library/ui/genres_page.dart';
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
    expect(find.text('2 首'), findsOneWidget);
    expect(find.text('另一位'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('genres shows mapped counts and the unclassified view', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio(genres: ['Classical', 'Jazz']));
    await db.libraryDao.upsertAudio(
      scannedAudio(externalId: '2', identityKey: 'r2', title: 'B', genres: ['Jazz']),
    );
    await db.libraryDao.upsertAudio(
      scannedAudio(externalId: '3', identityKey: 'r3', title: 'C', genres: ['Trip Hop']),
    );
    await pumpTask5Page(tester, database: db, path: '/library/genres', page: const GenresPage());

    expect(find.text('古典'), findsOneWidget);
    expect(find.text('爵士'), findsOneWidget);
    expect(find.text('未分类'), findsOneWidget);
    expect(find.text('2 首'), findsOneWidget);
    expect(find.text('1 首'), findsNWidgets(2));
  });

  testWidgets('search keeps initial state then groups matching tracks', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio(title: '夜航', genres: ['Classical']));
    await pumpTask5Page(tester, database: db, path: '/library/search', page: const SearchPage());
    expect(find.text('输入关键词开始搜索'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '夜');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    // Scope chip + section title both read 歌曲.
    expect(find.text('歌曲'), findsNWidgets(2));
    expect(find.text('夜航'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '不存在的歌曲');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.textContaining('没有找到匹配'), findsOneWidget);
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

    await tester.fling(find.byType(ListView).last, const Offset(0, -10000), 10000);
    await tester.pumpAndSettle();
    expect(find.text('加载更多'), findsOneWidget);
    await tester.tap(find.text('加载更多'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.fling(find.byType(ListView).last, const Offset(0, -10000), 10000);
    await tester.pumpAndSettle();
    expect(find.text('Song 61'), findsOneWidget);
  });

  testWidgets('track info exposes raw genres, source and format', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio(genres: ['Pop', '独立']));
    await pumpTask5Page(
      tester,
      database: db,
      path: '/library/tracks/recording-1',
      page: const TrackInfoPage(trackId: 'recording-1'),
    );

    expect(find.text('夜航'), findsOneWidget);
    expect(find.text('Pop、独立'), findsOneWidget);
    expect(find.textContaining('audio/mpeg'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('查看来源与重连'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.text('查看来源与重连'), findsOneWidget);
    expect(find.text('编辑分类'), findsOneWidget);
    // Song actions live on this page now; no menu popup anywhere.
    expect(find.text('下一首播放'), findsOneWidget);
    expect(find.text('添加到队列'), findsOneWidget);
    expect(find.text('加入歌单'), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('library long press enters selection and Android Back exits it first', (
    tester,
  ) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await pumpTask5Page(tester, database: db, path: '/library', page: const LibraryPage());

    // v1.10.0 home: sticky search entry, no sort row, no song menu.
    expect(find.text('搜索歌曲、歌手或分类'), findsOneWidget);
    expect(find.byIcon(Icons.sort), findsNothing);
    expect(find.byIcon(Icons.more_horiz), findsNothing);
    await tester.longPress(find.text('夜航'));
    await tester.pumpAndSettle();
    expect(find.text('已选择 1 首'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('已选择 1 首'), findsNothing);
    expect(find.text('夜航'), findsOneWidget);
  });

  testWidgets('filtered list Android Back closes multi-select before navigation', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await pumpTask5Page(
      tester,
      database: db,
      path: '/library/genres/preset',
      page: const FilteredTracksPage(title: '分类', params: TrackListParams(), emptyMessage: '空'),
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
