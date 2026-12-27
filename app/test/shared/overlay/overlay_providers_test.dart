// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/shared/overlay/overlay_providers.dart';

void main() {
  testWidgets('message toast 3s and 4.5s durations', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(messageToastProvider.notifier).show('A');
    await tester.pump(const Duration(milliseconds: 2900));
    expect(container.read(messageToastProvider)?.message, 'A');
    await tester.pump(const Duration(milliseconds: 300));
    expect(container.read(messageToastProvider), isNull);

    container.read(messageToastProvider.notifier).show('B', actionLabel: '查看');
    await tester.pump(const Duration(milliseconds: 4200));
    expect(container.read(messageToastProvider)?.message, 'B');
    await tester.pump(const Duration(milliseconds: 500));
    expect(container.read(messageToastProvider), isNull);
  });

  testWidgets('new message replaces old and old timer cannot clear new one', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(messageToastProvider.notifier).show('first');
    await tester.pump(const Duration(seconds: 2));
    container.read(messageToastProvider.notifier).show('second');
    await tester.pump(const Duration(milliseconds: 1200));
    expect(container.read(messageToastProvider)?.message, 'second');
    await tester.pump(const Duration(milliseconds: 1950));
    expect(container.read(messageToastProvider), isNull);
  });

  testWidgets('pause resume and lifecycle hold remaining time', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final n = container.read(messageToastProvider.notifier);
    n.show('x');
    await tester.pump(const Duration(seconds: 2));
    n.pause();
    await tester.pump(const Duration(seconds: 10));
    expect(container.read(messageToastProvider), isNotNull);
    n.resume();
    await tester.pump(const Duration(milliseconds: 800));
    expect(container.read(messageToastProvider), isNotNull);
    await tester.pump(const Duration(milliseconds: 300));
    expect(container.read(messageToastProvider), isNull);

    n.show('lifecycle');
    n.pauseForLifecycle();
    n.resume();
    await tester.pump(const Duration(seconds: 5));
    expect(container.read(messageToastProvider), isNotNull);
    n.resumeFromLifecycle();
    await tester.pump(const Duration(milliseconds: 3100));
    expect(container.read(messageToastProvider), isNull);
  });

  testWidgets('active dialog suppresses message without replay', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(activeDialogCountProvider.notifier).increment();
    container.read(messageToastProvider.notifier).show('m');
    expect(container.read(messageToastProvider), isNull);
    container.read(activeDialogCountProvider.notifier).decrement();
    await tester.pump(const Duration(seconds: 5));
    expect(container.read(messageToastProvider), isNull);
  });

  testWidgets('important alert dedup manual dismiss and resolve cycle', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final n = container.read(importantAlertProvider.notifier);
    n.show(const ImportantAlertData(dedupKey: 'k', title: 't1'));
    n.show(const ImportantAlertData(dedupKey: 'k', title: 't2'));
    expect(container.read(importantAlertProvider)?.title, 't1');
    await tester.pump(const Duration(seconds: 60));
    expect(container.read(importantAlertProvider), isNotNull);
    n.dismiss();
    expect(container.read(importantAlertProvider), isNull);
    n.show(const ImportantAlertData(dedupKey: 'k', title: 't3'));
    expect(container.read(importantAlertProvider), isNull);
    n.resolve('k');
    n.show(const ImportantAlertData(dedupKey: 'k', title: 't4'));
    expect(container.read(importantAlertProvider)?.title, 't4');
  });

  testWidgets('container dispose cancels timers cleanly', (tester) async {
    final container = ProviderContainer();
    container.read(messageToastProvider.notifier).show('x');
    container.dispose();
    await tester.pump(const Duration(seconds: 5));
  });

  test('settings matcher and bottom formula with safe area and keyboard', () {
    expect(isSettingsLocation('/library/settings'), isTrue);
    expect(isSettingsLocation('/mine/settings/backup'), isTrue);
    expect(isSettingsLocation('/settings'), isTrue);
    expect(isSettingsLocation('/library/settingsabc'), isFalse);
    expect(isSettingsLocation('/mine'), isFalse);
    expect(computeMessageBottom(baseBottom: 124, viewPaddingBottom: 16, viewInsetsBottom: 0), 140);
    expect(
      computeMessageBottom(baseBottom: 124, viewPaddingBottom: 16, viewInsetsBottom: 300),
      308,
    );
  });

  testWidgets('showBatchResultFeedback routes failed to top and success to bottom', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => Row(
                children: [
                  TextButton(
                    onPressed: () => showBatchResultFeedback(
                      ref,
                      title: '批量失败',
                      message: '部分失败详情',
                      failedCount: 1,
                    ),
                    child: const Text('fail'),
                  ),
                  TextButton(
                    onPressed: () => showBatchResultFeedback(
                      ref,
                      title: '批量成功',
                      message: '全部成功详情',
                      failedCount: 0,
                    ),
                    child: const Text('ok'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('fail'));
    await tester.pump();
    final container = ProviderScope.containerOf(tester.element(find.text('fail')));
    expect(container.read(importantAlertProvider)?.message, '部分失败详情');
    expect(container.read(messageToastProvider), isNull);
    await tester.tap(find.text('ok'));
    await tester.pump();
    expect(container.read(messageToastProvider)?.message, '全部成功详情');
  });
}
