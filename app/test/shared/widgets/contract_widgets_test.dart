// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/app_dialog.dart';
import 'package:minusic/shared/widgets/app_list_row.dart';
import 'package:minusic/shared/widgets/app_message_overlay.dart';
import 'package:minusic/shared/widgets/confirm_dialog.dart';

Widget _app(Widget home) => MaterialApp(
  theme: AppTheme.light,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  locale: const Locale('zh'),
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

void main() {
  testWidgets('AppListRow/AppCheckRow/AppRadioRow are not bare Material tiles', (tester) async {
    var checked = false;
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: Column(
            children: [
              AppListRow(title: const Text('行'), onTap: () {}),
              AppCheckRow(label: '分类', value: checked, onChanged: (v) => checked = v ?? false),
              AppRadioRow<int>(value: 1, groupValue: 1, onChanged: (_) {}, title: const Text('排序')),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(ListTile), findsNothing);
    expect(find.byType(CheckboxListTile), findsNothing);
    expect(find.byType(RadioListTile<int>), findsNothing);
    await tester.tap(find.text('分类'));
    expect(checked, isTrue);
  });

  testWidgets('confirm dialog uses contract AppDialog, not AlertDialog', (tester) async {
    bool? result;
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showConfirmDialog(
                  context,
                  title: '删除歌单？',
                  message: '不删除原音频。',
                  confirmLabel: '删除',
                  danger: true,
                );
              },
              child: const Text('打开'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(find.byType(AppDialog), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('overlay message shows without in-flow banner and auto-dismisses', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: _app(const Scaffold(body: Stack(children: [Text('页面'), AppMessageOverlay()]))),
      ),
    );
    container.read(undoControllerProvider.notifier).pushMessage('已加入歌单', tone: UndoTone.success);
    await tester.pump();
    expect(find.text('已加入歌单'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('已加入歌单'), findsNothing);
  });
}
