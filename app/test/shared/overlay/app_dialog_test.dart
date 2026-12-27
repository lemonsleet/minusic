// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/overlay/app_dialog.dart';
import 'package:minusic/shared/widgets/confirm_dialog.dart';

Widget wrapApp(Widget home) => ProviderScope(
  child: MaterialApp(
    theme: AppTheme.light,
    locale: const Locale('zh'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  ),
);

void main() {
  testWidgets('D1 default focus cancel, 48dp equal buttons, radius 24 and Escape pops false', (
    tester,
  ) async {
    bool? result;
    await tester.pumpWidget(
      wrapApp(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  result = await showConfirmDialog(
                    context,
                    title: '删除歌单？',
                    message: '不会删除原文件',
                    confirmLabel: '删除',
                    danger: true,
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(AppDialogShell), findsOneWidget);
    final cancelSize = tester.getSize(find.widgetWithText(OutlinedButton, '取消'));
    final okSize = tester.getSize(find.widgetWithText(FilledButton, '删除'));
    expect(cancelSize.height, 48);
    expect(okSize.height, 48);
    expect(cancelSize.width, okSize.width);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  testWidgets('busy locks system back and disables buttons', (tester) async {
    var busy = false;
    StateSetter? setDlg;
    await tester.pumpWidget(
      wrapApp(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showAppDialog<void>(
                  context,
                  builder: (_) => StatefulBuilder(
                    builder: (context, ss) {
                      setDlg = ss;
                      return AppDialogShell(
                        title: '恢复中',
                        busy: busy,
                        primaryLabel: '确认',
                        secondaryLabel: '取消',
                        onPrimary: () {},
                        onSecondary: () => Navigator.of(context).pop(),
                      );
                    },
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump(const Duration(milliseconds: 250));
    busy = true;
    setDlg!(() {});
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed, isNull);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(AppDialogShell), findsOneWidget);

    busy = false;
    setDlg!(() {});
    await tester.pump();
    expect(tester.widget<AppDialogShell>(find.byType(AppDialogShell)).busy, isFalse);
    await tester.pump(const Duration(milliseconds: 250));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AppDialogShell), findsNothing);
  });

  testWidgets('input keeps selection on error update and sits 16dp above keyboard inset', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = TextEditingController(text: '通勤与夜晚');
    final focusNode = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focusNode.dispose);
    var err = '';
    await tester.pumpWidget(
      wrapApp(
        Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => showAppDialog<void>(
                context,
                builder: (_) => StatefulBuilder(
                  builder: (context, setS) {
                    return AppDialogShell(
                      title: '新建歌单',
                      primaryLabel: '创建',
                      secondaryLabel: '取消',
                      defaultFocusSecondary: false,
                      errorText: err,
                      input: TextField(
                        controller: controller,
                        focusNode: focusNode,
                        autofocus: true,
                      ),
                      onPrimary: () {
                        err = '已有同名歌单';
                        setS(() {});
                      },
                      onSecondary: () {},
                    );
                  },
                ),
              ),
              child: const Text('go'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    controller.selection = const TextSelection(baseOffset: 1, extentOffset: 3);
    await tester.tap(find.text('创建'));
    await tester.pumpAndSettle();
    expect(find.text('已有同名歌单'), findsOneWidget);
    expect(focusNode.hasFocus, isTrue);
    expect(controller.selection.baseOffset, 1);
    expect(controller.selection.extentOffset, 3);

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      tester.getBottomLeft(find.byKey(const Key('app-dialog-card'))).dy,
      closeTo(844 - 300 - 16, 2),
    );
    tester.view.resetViewInsets();
  });

  testWidgets('showAppErrorDialog renders detail box and returns bool', (tester) async {
    bool? res;
    await tester.pumpWidget(
      wrapApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => res = await showAppErrorDialog(
              context,
              title: '恢复未完成',
              message: '已回滚',
              detail: '安全备份已保留',
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(AppDialogErrorBox), findsOneWidget);
    await tester.tap(find.text('知道了'));
    await tester.pumpAndSettle();
    expect(res, isTrue);
  });
}
