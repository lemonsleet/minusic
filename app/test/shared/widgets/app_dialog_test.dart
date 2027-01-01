import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/app_dialog.dart';
import 'package:minusic/shared/widgets/app_message_overlay.dart';
import 'package:minusic/features/collections/data/collections_failure.dart';
import 'package:minusic/features/collections/ui/playlist_widgets.dart';

Widget _dialogApp(ProviderContainer container) {
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      theme: AppTheme.light,
      locale: const Locale('zh'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => Stack(
        fit: StackFit.expand,
        children: [child ?? const SizedBox.shrink(), const AppMessageOverlay()],
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => showAppDialog<void>(
                context: context,
                builder: (dialogContext) => AppDialog(
                  title: '测试弹窗',
                  actions: [
                    AppDialogAction(
                      label: '关闭弹窗',
                      onPressed: () => Navigator.of(dialogContext).pop(),
                    ),
                  ],
                ),
              ),
              child: const Text('打开弹窗'),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('playlist name dialog locks barrier while busy and clears error on edit', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    var attempts = 0;
    final firstSubmit = Completer<String>();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showPlaylistNameDialog<String>(
                  context,
                  title: '新建歌单',
                  confirmLabel: '创建',
                  onSubmit: (name) {
                    attempts++;
                    if (attempts == 1) return firstSubmit.future;
                    return Future.value('new-id');
                  },
                ),
                child: const Text('打开名称框'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开名称框'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '通勤');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, '创建'));
    await tester.pump();

    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.text('新建歌单'), findsOneWidget);

    firstSubmit.completeError(const CollectionsFailure('name_taken'));
    await tester.pumpAndSettle();
    final errorText = AppLocalizations.of(tester.element(find.byType(TextField)))!
        .playlistNameTaken;
    expect(find.text(errorText), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, '创建')).onPressed, isNull);

    await tester.enterText(find.byType(TextField), '夜行通勤');
    await tester.pump();
    expect(find.text(errorText), findsNothing);
    expect(
      tester.widget<FilledButton>(find.widgetWithText(FilledButton, '创建')).onPressed,
      isNotNull,
    );

    await tester.tap(find.widgetWithText(FilledButton, '创建'));
    await tester.pumpAndSettle();
    expect(find.text('新建歌单'), findsNothing);
    expect(attempts, 2);
  });

  testWidgets('dialog suppresses bottom toast without replaying it and top stays above', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(_dialogApp(container));
    final notifier = container.read(undoControllerProvider.notifier);

    notifier.pushMessage('弹窗前底部消息', tone: UndoTone.success);
    await tester.pumpAndSettle();
    expect(find.text('弹窗前底部消息'), findsOneWidget);

    await tester.tap(find.text('打开弹窗'));
    await tester.pumpAndSettle();
    expect(find.text('测试弹窗'), findsOneWidget);
    expect(find.text('弹窗前底部消息'), findsNothing);

    notifier.pushMessage('弹窗期间底部普通消息', tone: UndoTone.success);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('弹窗期间底部普通消息'), findsNothing);

    notifier.pushMessage('弹窗期间顶部异常', tone: UndoTone.warning);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('弹窗期间顶部异常'), findsOneWidget);

    await tester.tap(find.text('关闭弹窗'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('测试弹窗'), findsNothing);
    expect(find.text('弹窗期间底部普通消息'), findsNothing);
    expect(find.text('弹窗前底部消息'), findsNothing);
    expect(find.text('弹窗期间顶部异常'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('busyListenable blocks barrier dismissal and AppDialog busy locks back', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final busy = ValueNotifier<bool>(true);
    addTearDown(busy.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showAppDialog<void>(
                  context: context,
                  busyListenable: busy,
                  builder: (dialogContext) => ValueListenableBuilder<bool>(
                    valueListenable: busy,
                    builder: (context, value, child) => AppDialog(
                      busy: value,
                      title: '忙态弹窗',
                      actions: [
                        AppDialogAction(
                          label: '取消',
                          onPressed: () => Navigator.of(dialogContext).pop(),
                        ),
                      ],
                    ),
                  ),
                ),
                child: const Text('打开'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.text('忙态弹窗'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(find.text('忙态弹窗'), findsOneWidget);

    busy.value = false;
    await tester.pump();
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.text('忙态弹窗'), findsNothing);
  });
}
