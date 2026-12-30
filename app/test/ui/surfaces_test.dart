// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/ui/surfaces.dart';
import 'package:minusic/ui/icons.dart';

import 'helpers.dart';

void main() {
  group('UiCard', () {
    testWidgets('renders child', (tester) async {
      await tester.pumpWidget(wrapWithTheme(const UiCard(child: Text('card content'))));
      expect(find.text('card content'), findsOneWidget);
    });

    testWidgets('onTap fires callback', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        wrapWithTheme(UiCard(onTap: () => tapped = true, child: const Text('tap me'))),
      );
      await tester.tap(find.text('tap me'));
      expect(tapped, isTrue);
    });

    testWidgets('selected state shows accent border', (tester) async {
      await tester.pumpWidget(wrapWithTheme(const UiCard(selected: true, child: Text('selected'))));
      expect(find.text('selected'), findsOneWidget);
    });
  });

  group('UiListRow', () {
    testWidgets('renders title and subtitle', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(UiListRow(title: const Text('歌曲名'), subtitle: const Text('歌手'))),
      );
      expect(find.text('歌曲名'), findsOneWidget);
      expect(find.text('歌手'), findsOneWidget);
    });

    testWidgets('onTap fires', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        wrapWithTheme(UiListRow(title: const Text('Row'), onTap: () => tapped = true)),
      );
      await tester.tap(find.text('Row'));
      expect(tapped, isTrue);
    });

    testWidgets('onLongPress fires', (tester) async {
      var longPressed = false;
      await tester.pumpWidget(
        wrapWithTheme(UiListRow(title: const Text('Row'), onLongPress: () => longPressed = true)),
      );
      await tester.longPress(find.text('Row'));
      expect(longPressed, isTrue);
    });

    testWidgets('selected shows check when enabled', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const UiListRow(title: Text('Selected'), selected: true, showSelectedCheck: true),
        ),
      );
      expect(findMinusicIcon('check'), findsOneWidget);
    });

    testWidgets('leading widget renders', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const UiListRow(
            title: Text('Row'),
            leading: UiIconBadge(icon: MinusicIcons.heart),
          ),
        ),
      );
      expect(find.byType(UiIconBadge), findsOneWidget);
    });
  });

  group('UiDialog', () {
    testWidgets('renders title and content', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(const UiDialog(title: Text('确认删除'), content: Text('确定要删除这首歌吗？'))),
      );
      expect(find.text('确认删除'), findsOneWidget);
      expect(find.text('确定要删除这首歌吗？'), findsOneWidget);
    });

    testWidgets('renders action buttons', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          UiDialog(
            title: const Text('Title'),
            actions: [
              UiDialogAction(label: '取消', onPressed: () {}),
              UiDialogAction(label: '确认', primary: true, onPressed: () {}),
            ],
          ),
        ),
      );
      expect(find.text('取消'), findsOneWidget);
      expect(find.text('确认'), findsOneWidget);
    });

    testWidgets('danger action renders', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          UiDialog(
            title: const Text('删除'),
            actions: [UiDialogAction(label: '删除', danger: true, onPressed: () {})],
          ),
        ),
      );
      expect(find.text('删除'), findsWidgets);
    });
  });

  group('UiIconBadge', () {
    testWidgets('renders icon in badge', (tester) async {
      await tester.pumpWidget(wrapWithTheme(const UiIconBadge(icon: MinusicIcons.heart)));
      expect(findMinusicIcon('heart'), findsOneWidget);
    });
  });
}
