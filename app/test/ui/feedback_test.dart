// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/ui/feedback.dart';

import 'helpers.dart';

void main() {
  group('UiToastHost', () {
    testWidgets('shows bottom toast for success tone', (tester) async {
      final key = GlobalKey<UiToastHostState>();
      await tester.pumpWidget(wrapWithTheme(UiToastHost(key: key)));
      key.currentState!.show(const UiToast(message: '已收藏'));
      await tester.pump();
      expect(find.text('已收藏'), findsOneWidget);
    });

    testWidgets('shows important toast at top', (tester) async {
      final key = GlobalKey<UiToastHostState>();
      await tester.pumpWidget(wrapWithTheme(UiToastHost(key: key)));
      key.currentState!.show(const UiToast(message: '解码失败', tone: UiToastTone.important));
      await tester.pump();
      expect(find.text('解码失败'), findsOneWidget);
      // Important toast has a close button.
      expect(findMinusicIcon('close'), findsOneWidget);
    });

    testWidgets('dismissBottom removes toast', (tester) async {
      final key = GlobalKey<UiToastHostState>();
      await tester.pumpWidget(wrapWithTheme(UiToastHost(key: key)));
      key.currentState!.show(const UiToast(message: 'test'));
      await tester.pump();
      expect(find.text('test'), findsOneWidget);

      key.currentState!.dismissBottom();
      await tester.pump();
      expect(find.text('test'), findsNothing);
    });

    testWidgets('dismissImportant removes important toast', (tester) async {
      final key = GlobalKey<UiToastHostState>();
      await tester.pumpWidget(wrapWithTheme(UiToastHost(key: key)));
      key.currentState!.show(const UiToast(message: 'error', tone: UiToastTone.important));
      await tester.pump();
      expect(find.text('error'), findsOneWidget);

      key.currentState!.dismissImportant();
      await tester.pump();
      expect(find.text('error'), findsNothing);
    });

    testWidgets('new toast replaces old in same slot', (tester) async {
      final key = GlobalKey<UiToastHostState>();
      await tester.pumpWidget(wrapWithTheme(UiToastHost(key: key)));
      key.currentState!.show(const UiToast(message: 'first'));
      await tester.pump();
      key.currentState!.show(const UiToast(message: 'second'));
      await tester.pump();
      expect(find.text('first'), findsNothing);
      expect(find.text('second'), findsOneWidget);
    });

    testWidgets('bottom and important coexist', (tester) async {
      final key = GlobalKey<UiToastHostState>();
      await tester.pumpWidget(wrapWithTheme(UiToastHost(key: key)));
      key.currentState!.show(const UiToast(message: 'bottom'));
      key.currentState!.show(const UiToast(message: 'top', tone: UiToastTone.important));
      await tester.pump();
      expect(find.text('bottom'), findsOneWidget);
      expect(find.text('top'), findsOneWidget);
    });
  });

  group('UiInlineFeedback', () {
    testWidgets('renders text', (tester) async {
      await tester.pumpWidget(wrapWithTheme(const UiInlineFeedback(text: '扫描完成')));
      expect(find.text('扫描完成'), findsOneWidget);
    });

    testWidgets('warning tone shows danger icon', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(const UiInlineFeedback(text: '错误', tone: UiInlineTone.warning)),
      );
      expect(findMinusicIcon('alert'), findsOneWidget);
    });

    testWidgets('success tone shows check icon', (tester) async {
      await tester.pumpWidget(wrapWithTheme(const UiInlineFeedback(text: '成功')));
      expect(findMinusicIcon('check'), findsOneWidget);
    });

    testWidgets('dismiss button fires', (tester) async {
      var dismissed = false;
      await tester.pumpWidget(
        wrapWithTheme(UiInlineFeedback(text: 'test', onDismiss: () => dismissed = true)),
      );
      await tester.tap(findMinusicIcon('close'));
      expect(dismissed, isTrue);
    });

    testWidgets('action button fires', (tester) async {
      var actioned = false;
      await tester.pumpWidget(
        wrapWithTheme(
          UiInlineFeedback(text: 'test', actionLabel: '查看', onAction: () => actioned = true),
        ),
      );
      await tester.tap(find.text('查看'));
      expect(actioned, isTrue);
    });
  });
}
