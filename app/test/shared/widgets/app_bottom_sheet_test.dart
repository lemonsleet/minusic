// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/shared/widgets/sort_sheet.dart';
import 'package:minusic/shared/widgets/app_bottom_sheet.dart';
import 'package:minusic/ui/icons.dart';

Widget _app(Widget home) => MaterialApp(
  theme: AppTheme.light,
  locale: const Locale('zh'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

Future<void> _openListSheet(WidgetTester tester, {int itemCount = 12}) async {
  await tester.pumpWidget(
    _app(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showAppBottomSheet<void>(
              context: context,
              builder: (sheetContext) => SizedBox(
                height: 520,
                child: Column(
                  children: [
                    const Padding(padding: EdgeInsets.all(12), child: Text('歌曲菜单')),
                    Expanded(
                      child: ListView(
                        children: [
                          for (var i = 0; i < itemCount; i++)
                            AppSheetActionRow(
                              icon: MinusicIcons.edit,
                              label: '菜单项 $i',
                              onTap: () {},
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sheet row places icon immediately left of text and dragging row closes sheet', (
    tester,
  ) async {
    await _openListSheet(tester);
    expect(find.text('菜单项 0'), findsOneWidget);

    final rowIcon = find.byWidgetPredicate(
      (widget) => widget is MinusicIcon && widget.icon == MinusicIcons.edit,
    );
    expect(rowIcon, findsWidgets);
    final iconBoxFinder = find
        .byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.constraints?.maxWidth == 40 &&
              widget.constraints?.maxHeight == 40,
        )
        .first;
    final iconRect = tester.getRect(iconBoxFinder);
    final labelRect = tester.getRect(find.text('菜单项 0'));
    expect(iconRect.right, lessThanOrEqualTo(labelRect.left));
    expect(labelRect.left - iconRect.right, inInclusiveRange(8, 20));

    await tester.drag(find.text('菜单项 0'), const Offset(0, 380));
    await tester.pumpAndSettle();
    expect(find.text('菜单项 0'), findsNothing);
  });

  testWidgets('scrolling a non-top list does not dismiss; pulling again at top closes', (
    tester,
  ) async {
    await _openListSheet(tester, itemCount: 40);
    final listFinder = find.byType(ListView);
    await tester.drag(listFinder, const Offset(0, -360));
    await tester.pumpAndSettle();
    final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    expect(position.pixels, greaterThan(100));
    final pixelsBefore = position.pixels;
    final listRect = tester.getRect(listFinder);

    await tester.dragFrom(Offset(listRect.center.dx, listRect.top + 90), const Offset(0, 120));
    await tester.pumpAndSettle();
    expect(find.text('歌曲菜单'), findsOneWidget);
    expect(position.pixels, lessThan(pixelsBefore));

    await tester.fling(listFinder, const Offset(0, 2400), 3200);
    await tester.pumpAndSettle();
    expect(position.pixels, lessThanOrEqualTo(1));

    await tester.dragFrom(Offset(listRect.center.dx, listRect.top + 90), const Offset(0, 390));
    await tester.pumpAndSettle();
    expect(find.text('歌曲菜单'), findsNothing);
  });

  testWidgets('panel header drag and close button alternative both work without tap interference', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showAppBottomSheet<void>(
                context: context,
                builder: (sheetContext) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const Expanded(child: Text('非滚动面板')),
                          IconButton(
                            onPressed: () => Navigator.of(sheetContext).pop(),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      AppSheetActionRow(
                        icon: MinusicIcons.edit,
                        label: '点按操作',
                        onTap: () => taps++,
                      ),
                    ],
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('点按操作'));
    await tester.pump();
    expect(taps, 1);
    expect(find.text('非滚动面板'), findsOneWidget);

    await tester.drag(find.text('非滚动面板'), const Offset(0, 240));
    await tester.pumpAndSettle();
    expect(find.text('非滚动面板'), findsNothing);
  });

  testWidgets('sort sheet rows pair left icon with label and close on content pull down', (
    tester,
  ) async {
    TrackSort? chosen;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                chosen = await showSortSheet(context, current: TrackSort.title);
              },
              child: const Text('open-sort'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open-sort'));
    await tester.pumpAndSettle();
    final artistIcon = find.byWidgetPredicate(
      (widget) => widget is MinusicIcon && widget.icon == MinusicIcons.user,
    );
    expect(artistIcon, findsOneWidget);
    expect(
      find.descendant(of: find.byType(AppBottomSheet), matching: find.byType(IconButton)),
      findsNothing,
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is MinusicIcon && widget.icon == MinusicIcons.close,
      ),
      findsNothing,
    );
    final iconRect = tester.getRect(artistIcon);
    final labelRect = tester.getRect(find.text('按歌手'));
    expect(iconRect.right, lessThan(labelRect.left));
    expect(labelRect.left - iconRect.right, lessThan(16));
    await tester.drag(find.text('按歌手'), const Offset(0, 280));
    await tester.pumpAndSettle();
    expect(find.text('按歌手'), findsNothing);
    expect(chosen, isNull);
  });

  testWidgets('sort sheet has no header close button and closes via system back or mask', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showSortSheet(context, current: TrackSort.title),
              child: const Text('open-sort-close-paths'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open-sort-close-paths'));
    await tester.pumpAndSettle();
    expect(find.text('按歌手'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(AppBottomSheet), matching: find.byType(IconButton)),
      findsNothing,
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('按歌手'), findsNothing);

    await tester.tap(find.text('open-sort-close-paths'));
    await tester.pumpAndSettle();
    expect(find.text('按歌手'), findsOneWidget);
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.text('按歌手'), findsNothing);
  });

  testWidgets('pull beyond slop on action row cancels tap and snaps sheet back open', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showAppBottomSheet<void>(
                context: context,
                builder: (_) => SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('动作面板'),
                      AppSheetActionRow(
                        icon: MinusicIcons.heart,
                        label: '可点按行',
                        onTap: () => taps++,
                      ),
                    ],
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final beforeTop = tester.getTopLeft(find.text('动作面板')).dy;
    await tester.drag(find.text('可点按行'), const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(taps, 0);
    expect(find.text('动作面板'), findsOneWidget);
    expect(tester.getTopLeft(find.text('动作面板')).dy, closeTo(beforeTop, 1));
    await tester.tap(find.text('可点按行'));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets(
    'continuous pull from non-top list hands off to sheet overscroll and snaps back under threshold',
    (tester) async {
      await _openListSheet(tester, itemCount: 40);
      final listFinder = find.byType(ListView);
      await tester.drag(listFinder, const Offset(0, -350));
      await tester.pumpAndSettle();
      final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      final pixels = position.pixels;
      expect(pixels, greaterThan(100));
      final rect = tester.getRect(listFinder);
      final beforeTop = tester.getTopLeft(find.text('歌曲菜单')).dy;
      final gesture = await tester.startGesture(Offset(rect.center.dx, rect.top + 80));
      final step = (pixels + 70) / 8;
      for (var i = 0; i < 8; i++) {
        await gesture.moveBy(Offset(0, step));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.text('歌曲菜单'), findsOneWidget);
      expect(position.pixels, closeTo(0, 1));
      expect(tester.getTopLeft(find.text('歌曲菜单')).dy, closeTo(beforeTop, 1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('second finger during sheet pull is ignored and route pop mid-pull cleans up', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showAppBottomSheet<void>(
                context: context,
                builder: (_) => SafeArea(
                  top: false,
                  child: const SizedBox(height: 320, child: Center(child: Text('可中断面板'))),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final target = tester.getCenter(find.text('可中断面板'));
    final g1 = await tester.startGesture(target);
    await g1.moveBy(const Offset(0, 120));
    await tester.pump();
    final g2 = await tester.startGesture(target + const Offset(60, 0));
    await g2.moveBy(const Offset(0, 90));
    await tester.pump();
    await g1.moveBy(const Offset(0, 30));
    await tester.pump();
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await g1.moveBy(const Offset(0, 25));
    await g1.up();
    await g2.up();
    await tester.pumpAndSettle();
    expect(find.text('可中断面板'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
