// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/library/ui/artist_detail_page.dart';

import '../../../helpers/task5_page_harness.dart';
import '../../library/fixtures.dart';

void main() {
  testWidgets('artist detail: 124dp avatar, cover rows, play-all 40dp, no duration', (
    tester,
  ) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await db.libraryDao.upsertAudio(scannedAudio(externalId: '2', identityKey: 'r2', title: '晚风'));
    await pumpTask5Page(
      tester,
      database: db,
      path: '/library/artists/x',
      page: const ArtistDetailPage(artistId: 'artist-林一'),
    );

    // 124dp circular avatar (ClipOval wraps cover or placeholder).
    final avatar = tester.getSize(find.byType(ClipOval).first);
    expect(avatar.width, 124);
    expect(avatar.height, 124);
    // Play-all capsule height 40dp (SizedBox wrapping FilledButton).
    final playAll = tester.getSize(find.widgetWithText(FilledButton, '播放全部'));
    expect(playAll.height, 40);
    expect(playAll.width, 132);
    expect(tester.getSize(find.byKey(const Key('detail-play-target'))).height, 48);
    // Cover rows (46dp, radius 6), no track numbers for artist detail.
    expect(find.byKey(const Key('detail-track-number-1')), findsNothing);
    expect(find.text('夜航'), findsOneWidget);
    expect(find.text('晚风'), findsOneWidget);
  });

  testWidgets('artist detail multi-select enters and confirms exit', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await pumpTask5Page(
      tester,
      database: db,
      path: '/library/artists/x',
      page: const ArtistDetailPage(artistId: 'artist-林一'),
    );

    await tester.tap(find.byTooltip('选择'));
    await tester.pump();
    expect(find.byKey(const Key('detail-float-bar')), findsOneWidget);
    await tester.tap(find.text('夜航'));
    await tester.pump();
    expect(find.text('已选择 1 首'), findsOneWidget);
    await tester.tap(find.byKey(const Key('detail-confirm-selection')));
    await tester.pump();
    expect(find.byKey(const Key('detail-float-bar')), findsNothing);
  });
}
