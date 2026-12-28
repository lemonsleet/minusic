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
    // 120dp circle grid: no track-count subline (DESIGN list-card contract).
    expect(find.text('2 首'), findsNothing);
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
    await tester.scrollUntilVisible(find.text('爵士'), 200);
    expect(find.text('爵士'), findsOneWidget);
    expect(find.text('2 首去重歌曲'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('未分类'), 200);
    expect(find.text('未分类'), findsOneWidget);
    expect(find.text('1 首去重歌曲'), findsWidgets);
  });

  testWidgets('search keeps initial state then groups matching tracks', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio(title: '夜航', genres: ['Classical']));
    await db.playlistDao.createPlaylist('夜航歌单');
    await pumpTask5Page(tester, database: db, path: '/library/search', page: const SearchPage());
    // Six scope chips: 全部/歌曲/歌手/分类/歌单/多选.
    for (final chip in ['全部', '歌曲', '歌手', '分类', '歌单', '多选']) {
      expect(find.text(chip), findsWidgets, reason: chip);
    }

    await tester.enterText(find.byType(TextField), '夜');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('夜航'), findsOneWidget);
    expect(find.text('夜航歌单'), findsOneWidget);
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

  testWidgets('track info exposes raw genres, source and format', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio(genres: ['Pop', '独立']));
    await pumpTask5Page(
      tester,
      database: db,
      path: '/library/tracks/track-fab096379bd8eb3636966d5649a975de',
      page: const TrackInfoPage(trackId: 'track-fab096379bd8eb3636966d5649a975de'),
    );

    expect(find.text('夜航'), findsOneWidget);
    expect(find.text('Pop、独立'), findsOneWidget);
    expect(find.textContaining('audio/mpeg'), findsOneWidget);
    expect(find.text('查看来源与重连'), findsOneWidget);
    expect(find.text('编辑分类'), findsOneWidget);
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
