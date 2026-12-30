// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/app_message_overlay.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';
import 'package:minusic/ui/icons.dart';
import 'package:flutter/gestures.dart';

Finder _closeIconFinder() =>
    find.byWidgetPredicate((widget) => widget is MinusicIcon && widget.icon == MinusicIcons.close);

Widget _overlayApp(ProviderContainer container, {double topPadding = 24}) {
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      theme: AppTheme.light,
      locale: const Locale('zh'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(viewPadding: EdgeInsets.only(top: topPadding)),
          child: const Scaffold(
            body: Stack(fit: StackFit.expand, children: [Text('页面标题'), AppMessageOverlay()]),
          ),
        ),
      ),
    ),
  );
}

Widget _bannerApp({required String text, VoidCallback? onDismiss, Duration? autoDismissAfter}) {
  return MaterialApp(
    theme: AppTheme.light,
    locale: const Locale('zh'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: Center(
        child: InlineFeedbackBanner(
          text: text,
          onDismiss: onDismiss,
          autoDismissAfter: autoDismissAfter,
        ),
      ),
    ),
  );
}

void main() {
  group('AppMessageOverlay warning card', () {
    testWidgets('positioned at viewPadding.top + 64 and auto-closes after 5s', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(_overlayApp(container, topPadding: 28));
      container.read(undoControllerProvider.notifier).pushMessage('扫描失败', tone: UndoTone.warning);
      await tester.pump();

      expect(find.text('扫描失败'), findsOneWidget);
      final positioned = find
          .ancestor(of: find.text('扫描失败'), matching: find.byType(Positioned))
          .first;
      expect(tester.getTopLeft(positioned).dy, 28 + 64);
      // Opaque elevated card surface (alpha == 1).
      final cardContainer = tester
          .widgetList<Container>(
            find.ancestor(of: find.text('扫描失败'), matching: find.byType(Container)),
          )
          .firstWhere((c) => c.decoration is BoxDecoration);
      expect((cardContainer.decoration! as BoxDecoration).color!.a, 1.0);

      await tester.pump(const Duration(milliseconds: 4900));
      expect(find.text('扫描失败'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      expect(find.text('扫描失败'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('warning with action auto-closes after 6s and timer resets on replacement', (
      tester,
    ) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(_overlayApp(container));
      container
          .read(undoControllerProvider.notifier)
          .push(
            UndoAction(message: '带动作警告', tone: UndoTone.warning, viewLabel: '查看', onView: () {}),
          );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 5200));
      expect(find.text('带动作警告'), findsOneWidget);

      // Replacement resets the full 6s countdown for the new card.
      container
          .read(undoControllerProvider.notifier)
          .push(UndoAction(message: '新警告', tone: UndoTone.warning, revert: () async {}));
      await tester.pump();
      expect(find.text('带动作警告'), findsNothing);
      await tester.pump(const Duration(milliseconds: 5500));
      expect(find.text('新警告'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      expect(find.text('新警告'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('pauses while pointer held and resumes remaining on release', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(_overlayApp(container));
      container.read(undoControllerProvider.notifier).pushMessage('长按暂停', tone: UndoTone.warning);
      await tester.pump();

      final gesture = await tester.startGesture(tester.getCenter(find.text('长按暂停')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('长按暂停'), findsOneWidget);

      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 4900));
      expect(find.text('长按暂停'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      expect(find.text('长按暂停'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('pauses while hovered by mouse and resumes on hover exit', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(_overlayApp(container));
      container.read(undoControllerProvider.notifier).pushMessage('悬停暂停', tone: UndoTone.warning);
      await tester.pump();

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: tester.getCenter(find.text('悬停暂停')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('悬停暂停'), findsOneWidget);

      await mouse.moveTo(const Offset(1, 1));
      await tester.pump();
      await tester.pump(const Duration(seconds: 5, milliseconds: 200));
      await tester.pump();
      expect(find.text('悬停暂停'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('swipe left 90dp closes and swipe right 90dp closes', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(_overlayApp(container));
      final notifier = container.read(undoControllerProvider.notifier);

      notifier.pushMessage('左滑关闭', tone: UndoTone.warning);
      await tester.pump();
      await tester.drag(find.text('左滑关闭'), const Offset(-90, 0));
      await tester.pump();
      expect(find.text('左滑关闭'), findsNothing);

      notifier.pushMessage('右滑关闭', tone: UndoTone.warning);
      await tester.pump();
      await tester.drag(find.text('右滑关闭'), const Offset(90, 0));
      await tester.pump();
      expect(find.text('右滑关闭'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('short 30dp swipe springs back and card stays', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(_overlayApp(container));
      container.read(undoControllerProvider.notifier).pushMessage('短滑回弹', tone: UndoTone.warning);
      await tester.pump();

      final messageFinder = find.text('短滑回弹');
      final initialCenter = tester.getCenter(messageFinder);
      final gesture = await tester.startGesture(initialCenter);
      await gesture.moveBy(const Offset(30, 0));
      await tester.pump(const Duration(milliseconds: 100));
      // Mid-drag tracking translates the card by dx.
      expect(tester.getCenter(messageFinder).dx, greaterThan(initialCenter.dx + 5));
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      expect(tester.getCenter(messageFinder).dx, closeTo(initialCenter.dx, 1.0));
      expect(find.text('短滑回弹'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping X closes immediately and external clear cancels timer', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(_overlayApp(container));
      final notifier = container.read(undoControllerProvider.notifier);

      notifier.pushMessage('点叉关闭', tone: UndoTone.warning);
      await tester.pump();
      expect(_closeIconFinder(), findsOneWidget);
      await tester.tap(_closeIconFinder());
      await tester.pump();
      expect(find.text('点叉关闭'), findsNothing);

      notifier.pushMessage('外部清除', tone: UndoTone.warning);
      await tester.pump();
      notifier.clear();
      await tester.pump();
      expect(find.text('外部清除'), findsNothing);
      await tester.pump(const Duration(seconds: 10));
      expect(tester.takeException(), isNull);
    });
  });

  group('AppMessageOverlay bottom toast', () {
    testWidgets('uses MinusicIcons.circleCheck 18 and swipes either direction', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(_overlayApp(container));
      final notifier = container.read(undoControllerProvider.notifier);

      notifier.push(UndoAction(message: '已收藏', revert: () async {}));
      await tester.pump();
      expect(find.text('已收藏'), findsOneWidget);
      final icon = tester.widget<MinusicIcon>(
        find.byWidgetPredicate((w) => w is MinusicIcon && w.icon == MinusicIcons.circleCheck),
      );
      expect(icon.size, 18);
      await tester.drag(find.text('已收藏'), const Offset(90, 0));
      await tester.pump();
      expect(find.text('已收藏'), findsNothing);

      notifier.pushMessage('底部左滑', tone: UndoTone.success);
      await tester.pump();
      await tester.drag(find.text('底部左滑'), const Offset(-90, 0));
      await tester.pump();
      expect(find.text('底部左滑'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('InlineFeedbackBanner auto close and swipe', () {
    testWidgets('without onDismiss stays persistent and shows no close icon', (tester) async {
      await tester.pumpWidget(_bannerApp(text: '常驻状态'));
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('常驻状态'), findsOneWidget);
      expect(_closeIconFinder(), findsNothing);
    });

    testWidgets('with onDismiss auto-closes once after 5s', (tester) async {
      var calls = 0;
      await tester.pumpWidget(_bannerApp(text: '自动关闭', onDismiss: () => calls++));
      await tester.pump(const Duration(milliseconds: 4900));
      expect(calls, 0);
      await tester.pump(const Duration(milliseconds: 200));
      expect(calls, 1);
      // Even if parent keeps it mounted it must not fire again.
      await tester.pump(const Duration(seconds: 6));
      expect(calls, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('pauses on hold and resumes remaining after release', (tester) async {
      var calls = 0;
      await tester.pumpWidget(_bannerApp(text: '按住横幅', onDismiss: () => calls++));
      final gesture = await tester.startGesture(tester.getCenter(find.text('按住横幅')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 8));
      expect(calls, 0);
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 4900));
      expect(calls, 0);
      await tester.pump(const Duration(milliseconds: 200));
      expect(calls, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('resets timer when text changes', (tester) async {
      var calls = 0;
      await tester.pumpWidget(_bannerApp(text: '第一条', onDismiss: () => calls++));
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(_bannerApp(text: '第二条', onDismiss: () => calls++));
      await tester.pump(const Duration(seconds: 3));
      expect(calls, 0);
      await tester.pump(const Duration(seconds: 2, milliseconds: 200));
      expect(calls, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('swipes left or right to dismiss, short swipe springs back, X closes', (
      tester,
    ) async {
      var leftCalls = 0;
      await tester.pumpWidget(_bannerApp(text: '横幅左滑', onDismiss: () => leftCalls++));
      await tester.drag(find.text('横幅左滑'), const Offset(-90, 0));
      await tester.pump();
      expect(leftCalls, 1);

      var rightCalls = 0;
      await tester.pumpWidget(_bannerApp(text: '横幅右滑', onDismiss: () => rightCalls++));
      await tester.pump();
      await tester.drag(find.text('横幅右滑'), const Offset(90, 0));
      await tester.pump();
      expect(rightCalls, 1);

      var shortCalls = 0;
      await tester.pumpWidget(_bannerApp(text: '横幅短滑', onDismiss: () => shortCalls++));
      await tester.pump();
      final g = await tester.startGesture(tester.getCenter(find.text('横幅短滑')));
      await g.moveBy(const Offset(30, 0));
      await tester.pump(const Duration(milliseconds: 100));
      await g.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      expect(shortCalls, 0);
      expect(find.text('横幅短滑'), findsOneWidget);

      await tester.tap(_closeIconFinder());
      await tester.pump();
      expect(shortCalls, 1);
      expect(tester.takeException(), isNull);
    });
  });
}
