// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/library/ui/artist_detail_page.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/tokens.dart';

import '../../../helpers/task5_page_harness.dart';
import '../../library/fixtures.dart';

void main() {
  testWidgets('artist detail: 124dp avatar, cover rows, play-all 38dp visual, no duration', (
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
    // Play-all capsule 132x38 visual inside a 132x48 touch target.
    final playAllButton = find.widgetWithText(UiButton, '播放全部');
    final playAll = tester.getSize(playAllButton);
    expect(playAll.height, 48);
    expect(playAll.width, 132);
    final playAllVisual = tester.getSize(
      find.descendant(of: playAllButton, matching: find.byType(AnimatedContainer)),
    );
    expect(playAllVisual.height, 38);
    expect(tester.getSize(find.byKey(const Key('detail-play-target'))).height, 48);
    final playAllContext = tester.element(playAllButton);
    expect(
      (tester.widget<AnimatedContainer>(
        find.descendant(of: playAllButton, matching: find.byType(AnimatedContainer)),
      )).decoration,
      isA<ShapeDecoration>().having(
        (d) => d.color,
        'color',
        UiColors.accentButtonFill(playAllContext),
      ),
    );
    final playAllLabel = tester.widget<Text>(
      find.descendant(of: playAllButton, matching: find.byType(Text)),
    );
    expect(playAllLabel.style!.color, UiColors.onAccentButton(playAllContext));
    final playAllIcon = tester.widget<MinusicIcon>(
      find.descendant(of: playAllButton, matching: find.byType(MinusicIcon)),
    );
    expect(playAllIcon.color, playAllLabel.style!.color);
    for (final tooltip in ['返回', '搜索', '更多歌曲操作']) {
      expect(
        find.byWidgetPredicate((w) => w is UiIconButton && w.tooltip == tooltip),
        findsWidgets,
      );
    }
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
    expect(find.widgetWithText(UiButton, '全选'), findsOneWidget);
    expect(tester.widget(find.byKey(const Key('detail-confirm-selection'))), isA<UiIconButton>());
    await tester.tap(find.text('夜航'));
    await tester.pump();
    expect(find.text('已选择 1 首'), findsOneWidget);
    await tester.tap(find.byKey(const Key('detail-confirm-selection')));
    await tester.pump();
    expect(find.byKey(const Key('detail-float-bar')), findsNothing);
  });
}
