// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/ui/albums_page.dart';
import 'package:minusic/features/library/ui/artists_page.dart';
import 'package:minusic/shared/widgets/browse_cards.dart';
import 'package:minusic/shared/widgets/bottom_clearance.dart';
import 'package:minusic/ui/icons.dart';

import '../../../helpers/task5_page_harness.dart';
import '../../library/fixtures.dart';

void main() {
  testWidgets('artist search clears before closing and restores grid', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await pumpTask5Page(tester, database: db, path: '/library/artists', page: const ArtistsPage());
    await tester.tap(
      find.byWidgetPredicate((w) => w is MinusicIcon && w.icon == MinusicIcons.search),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ArtistBrowseItem), findsNothing);
    await tester.enterText(find.byType(TextField), '林');
    await tester.pumpAndSettle();
    expect(find.text('林一'), findsOneWidget);
    await tester.tap(find.byTooltip('清除搜索'));
    await tester.pumpAndSettle();
    expect(find.byType(ArtistBrowseItem), findsNothing);
    await tester.tap(find.byTooltip('清除搜索'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.text('林一'), findsOneWidget);
  });
  testWidgets('artists B gallery: 3 columns, 84dp circle, name + count, search entry', (
    tester,
  ) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await pumpTask5Page(tester, database: db, path: '/library/artists', page: const ArtistsPage());

    // Grid uses three columns with 12dp gaps.
    final grid = tester.widget<SliverGrid>(
      find.descendant(of: find.byType(CustomScrollView), matching: find.byType(SliverGrid)).first,
    );
    final delegate = grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 3);
    expect(delegate.crossAxisSpacing, 12);
    expect(delegate.mainAxisSpacing, 22);

    // 84dp circular cover placeholder (vinyl token) and centered name + count.
    final placeholder = tester.widget<Container>(
      find.descendant(of: find.byType(ArtistBrowseItem), matching: find.byType(Container)).first,
    );
    final decoration = placeholder.decoration as BoxDecoration;
    expect(decoration.shape, BoxShape.circle);
    final coverSize = tester.getSize(
      find.descendant(of: find.byType(ArtistBrowseItem), matching: find.byType(Container)).first,
    );
    expect(coverSize.width, 84);
    expect(coverSize.height, 84);
    expect(find.text('林一'), findsOneWidget);
    expect(find.text('1 首'), findsWidgets);
    // Search entry in the top bar, no route marker text.
    expect(
      find.byWidgetPredicate((w) => w is MinusicIcon && w.icon == MinusicIcons.search),
      findsOneWidget,
    );
    expect(find.text('/artists'), findsNothing);

    // Trailing clearance keeps the last grid row above the floating mini disc.
    final scrollContext = tester.element(find.byType(CustomScrollView));
    final expectedBottom = bottomContentInset(scrollContext, discVisible: true);
    expect(expectedBottom, greaterThanOrEqualTo(112));
    expect(
      find.byWidgetPredicate((w) => w is SizedBox && w.height == expectedBottom),
      findsWidgets,
    );
  });

  testWidgets('artists drops to 2 columns at 2.0x text scale', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await pumpTask5Page(
      tester,
      database: db,
      path: '/library/artists',
      page: const ArtistsPage(),
      textScale: 2,
    );
    final grid = tester.widget<SliverGrid>(
      find.descendant(of: find.byType(CustomScrollView), matching: find.byType(SliverGrid)).first,
    );
    final delegate = grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('albums B gallery: 2 columns, 18dp corner radius, meta line', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await pumpTask5Page(tester, database: db, path: '/library/albums', page: const AlbumsPage());

    final grid = tester.widget<SliverGrid>(
      find.descendant(of: find.byType(CustomScrollView), matching: find.byType(SliverGrid)).first,
    );
    final delegate = grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 2);
    expect(delegate.crossAxisSpacing, 14);
    expect(delegate.mainAxisSpacing, 22);

    // 18dp rounded square cover placeholder (never a circle): the vinyl
    // placeholder container carries the 18dp radius when no artwork exists.
    final placeholder = tester.widget<Container>(
      find.descendant(of: find.byType(AlbumBrowseItem), matching: find.byType(Container)).first,
    );
    final decoration = placeholder.decoration as BoxDecoration;
    expect(decoration.borderRadius, BorderRadius.circular(18));
    expect(find.text('测试专辑'), findsOneWidget);
    expect(find.textContaining('· 1 首'), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is MinusicIcon && w.icon == MinusicIcons.search),
      findsOneWidget,
    );
    expect(find.text('/albums'), findsNothing);
  });

  testWidgets('albums drops to single column at 2.0x text scale', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    await pumpTask5Page(
      tester,
      database: db,
      path: '/library/albums',
      page: const AlbumsPage(),
      textScale: 2,
    );
    final grid = tester.widget<SliverGrid>(
      find.descendant(of: find.byType(CustomScrollView), matching: find.byType(SliverGrid)).first,
    );
    final delegate = grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('artist item exposes centered name and count geometry', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: ArtistBrowseItem(
            title: '周杰伦',
            trackCountLabel: '12 首',
            semanticLabel: '周杰伦，12 首',
            onTap: () {},
          ),
        ),
      ),
    );
    expect(find.text('周杰伦'), findsOneWidget);
    expect(find.text('12 首'), findsOneWidget);
    final cover = tester.getSize(
      find.descendant(of: find.byType(ArtistBrowseItem), matching: find.byType(Container)).first,
    );
    expect(cover.width, 84);
  });
}
