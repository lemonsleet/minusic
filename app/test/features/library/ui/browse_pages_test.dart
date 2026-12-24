import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/library/ui/artists_page.dart';
import 'package:minusic/features/library/ui/genres_page.dart';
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
    expect(find.text('歌曲'), findsOneWidget);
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
    expect(find.text('查看来源与重连'), findsOneWidget);
    expect(find.text('编辑分类'), findsOneWidget);
  });
}
