// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/overlay/app_overlay_host.dart';
import 'package:minusic/shared/overlay/app_dialog.dart';
import 'package:minusic/shared/overlay/overlay_providers.dart';
import 'package:minusic/shared/overlay/toast_widgets.dart';

void main() {
  testWidgets('dual channels coexist, zero list shift and non-card tap passthrough', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    var taps = 0;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AppOverlayHost(
            location: '/library',
            child: Scaffold(
              body: Column(
                children: [
                  const SizedBox(height: 120),
                  const Text('列表首行'),
                  TextButton(onPressed: () => taps++, child: const Text('页面按钮')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final beforeTop = tester.getTopLeft(find.text('列表首行')).dy;
    container
        .read(importantAlertProvider.notifier)
        .show(const ImportantAlertData(dedupKey: 'a', title: '顶部提示'));
    container.read(messageToastProvider.notifier).show('底部消息');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(messageToastCardKey), findsOneWidget);
    expect(find.byKey(importantAlertCardKey), findsOneWidget);
    expect(tester.getTopLeft(find.text('列表首行')).dy, beforeTop);
    expect(
      tester
          .getRect(find.byKey(messageToastCardKey))
          .overlaps(tester.getRect(find.byKey(importantAlertCardKey))),
      isFalse,
    );
    await tester.tap(find.text('页面按钮'));
    expect(taps, 1);
    await tester.tap(
      find.descendant(of: find.byKey(importantAlertCardKey), matching: find.byType(IconButton)),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(importantAlertCardKey), findsNothing);
    expect(find.byKey(messageToastCardKey), findsOneWidget);
  });

  testWidgets('top alert renders above modal route while message toast is suppressed', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => showAppDialog<void>(
                  ctx,
                  builder: (_) => const Material(child: Center(child: Text('模态框'))),
                ),
                child: const Text('弹模态'),
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light,
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (context, child) =>
              AppOverlayHost(location: '/library', child: child ?? const SizedBox.shrink()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('弹模态'));
    await tester.pumpAndSettle();
    container
        .read(importantAlertProvider.notifier)
        .show(const ImportantAlertData(dedupKey: 'a', title: '顶部异常'));
    container.read(messageToastProvider.notifier).show('底部消息');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(importantAlertCardKey), findsOneWidget);
    expect(find.byKey(messageToastCardKey), findsNothing);
    await tester.tap(
      find.descendant(of: find.byKey(importantAlertCardKey), matching: find.byType(IconButton)),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(importantAlertCardKey), findsNothing);
    Navigator.of(tester.element(find.text('模态框'))).pop();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    expect(find.byKey(messageToastCardKey), findsNothing);
  });

  testWidgets('settings bottom and keyboard offset use safe area', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.view.viewPadding = const FakeViewPadding(bottom: 16);
    tester.view.padding = const FakeViewPadding(bottom: 16);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AppOverlayHost(location: '/mine/settings', child: const Scaffold()),
        ),
      ),
    );
    tester.view.padding = const FakeViewPadding(bottom: 16);
    container.read(messageToastProvider.notifier).show('设置页消息');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(844 - tester.getBottomLeft(find.byKey(messageToastCardKey)).dy, closeTo(48, 1));

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(844 - tester.getBottomLeft(find.byKey(messageToastCardKey)).dy, closeTo(308, 1));
    tester.view.resetViewInsets();
  });
}
