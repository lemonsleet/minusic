// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/ui/feedback.dart';

import 'helpers.dart';

import 'package:flutter/gestures.dart';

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
      // Important toast sits at viewPadding.top + importantToastTopOffset (0 + 64).
      expect(tester.getTopLeft(find.byType(UiToastCard)).dy, 64);
      // Important toast has a close button.
      expect(findMinusicIcon('close'), findsOneWidget);
    });

    testWidgets('important toast auto-closes after 5s and replaces reset timer', (tester) async {
      final key = GlobalKey<UiToastHostState>();
      await tester.pumpWidget(wrapWithTheme(UiToastHost(key: key)));
      key.currentState!.show(const UiToast(message: '首条警告', tone: UiToastTone.important));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 3000));
      key.currentState!.show(const UiToast(message: '替换警告', tone: UiToastTone.important));
      await tester.pump();
      expect(find.text('首条警告'), findsNothing);
      await tester.pump(const Duration(milliseconds: 4900));
      expect(find.text('替换警告'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      expect(find.text('替换警告'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('important toast with action closes after 6s or custom autoDismissAfter', (
      tester,
    ) async {
      final key = GlobalKey<UiToastHostState>();
      await tester.pumpWidget(wrapWithTheme(UiToastHost(key: key)));
      key.currentState!.show(
        const UiToast(message: '动作警告', tone: UiToastTone.important, actionLabel: '查看'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 5200));
      expect(find.text('动作警告'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pump();
      expect(find.text('动作警告'), findsNothing);

      key.currentState!.show(
        const UiToast(
          message: '自定义时长',
          tone: UiToastTone.important,
          autoDismissAfter: Duration(seconds: 2),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 2100));
      expect(find.text('自定义时长'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('important toast pauses auto-close on mouse hover and resumes on exit', (
      tester,
    ) async {
      final key = GlobalKey<UiToastHostState>();
      await tester.pumpWidget(wrapWithTheme(UiToastHost(key: key)));
      key.currentState!.show(const UiToast(message: '悬停警告', tone: UiToastTone.important));
      await tester.pump();

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: tester.getCenter(find.text('悬停警告')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 8));
      expect(find.text('悬停警告'), findsOneWidget);

      await mouse.moveTo(const Offset(0, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 5100));
      await tester.pump();
      expect(find.text('悬停警告'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('important toast closes via horizontal swipe both ways or close X', (tester) async {
      final key = GlobalKey<UiToastHostState>();
      await tester.pumpWidget(wrapWithTheme(UiToastHost(key: key)));

      key.currentState!.show(const UiToast(message: '左滑', tone: UiToastTone.important));
      await tester.pump();
      await tester.drag(find.text('左滑'), const Offset(-90, 0));
      await tester.pump();
      expect(find.text('左滑'), findsNothing);

      key.currentState!.show(const UiToast(message: '右滑', tone: UiToastTone.important));
      await tester.pump();
      await tester.drag(find.text('右滑'), const Offset(90, 0));
      await tester.pump();
      expect(find.text('右滑'), findsNothing);

      key.currentState!.show(const UiToast(message: '叉关', tone: UiToastTone.important));
      await tester.pump();
      await tester.tap(findMinusicIcon('close'));
      await tester.pump();
      expect(find.text('叉关'), findsNothing);
      expect(tester.takeException(), isNull);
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
