// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/app_bottom_sheet.dart';
import 'package:minusic/shared/widgets/app_dialog.dart';
import 'package:minusic/shared/widgets/app_list_row.dart';
import 'package:minusic/shared/widgets/app_message_overlay.dart';
import 'package:minusic/shared/widgets/browse_cards.dart';
import 'package:minusic/shared/widgets/confirm_dialog.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/icons.dart';

Widget _app(Widget home) => MaterialApp(
  theme: AppTheme.light,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  locale: const Locale('zh'),
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

void main() {
  testWidgets('dialog stacks large labels and keeps both actions accessible', (tester) async {
    var confirmed = false;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(2)),
            child: AppDialog(
              title: '恢复',
              actions: [
                AppDialogAction(label: '返回', onPressed: () {}),
                AppDialogAction(
                  label: '确认恢复备份数据',
                  primary: true,
                  onPressed: () => confirmed = true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(
      tester.getTopLeft(find.text('确认恢复备份数据')).dy,
      greaterThan(tester.getBottomLeft(find.text('返回')).dy),
    );
    await tester.tap(find.text('确认恢复备份数据'));
    expect(confirmed, isTrue);
    expect(tester.takeException(), isNull);
  });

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

  testWidgets('AppSheetActionRow and browse placeholders render MinusicIcons only', (tester) async {
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: Column(
            children: [
              const AppSheetActionRow(icon: MinusicIcons.listMusic, label: '播放列表'),
              ArtistBrowseItem(
                title: '歌手甲',
                trackCountLabel: '3 首',
                semanticLabel: '歌手甲，3 首',
                onTap: () {},
              ),
              SizedBox(
                width: 120,
                child: AlbumBrowseItem(
                  title: '专辑甲',
                  metaLabel: '歌手甲 · 3 首',
                  semanticLabel: '专辑甲',
                  onTap: () {},
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(Icon), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is MinusicIcon && widget.icon == MinusicIcons.listMusic,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is MinusicIcon && widget.icon == MinusicIcons.user && widget.size == 36,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is MinusicIcon && widget.icon == MinusicIcons.disc && widget.size == 44,
      ),
      findsOneWidget,
    );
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

  // Regression (batch D review F1): a failed undo re-queues as a warning
  // and must keep a working 撤销 retry button.
  testWidgets('warning overlay keeps undo retry after a failed revert', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: _app(
          const Scaffold(
            body: Stack(fit: StackFit.expand, children: [Text('页面'), AppMessageOverlay()]),
          ),
        ),
      ),
    );
    var attempts = 0;
    container
        .read(undoControllerProvider.notifier)
        .push(
          UndoAction(
            message: '已取消收藏《夜航》',
            revert: () async {
              attempts += 1;
              if (attempts == 1) throw StateError('revert failed');
            },
          ),
        );
    await tester.pump();
    expect(find.text('撤销'), findsOneWidget);
    await tester.ensureVisible(find.text('撤销'));
    await tester.tap(find.widgetWithText(UiButton, '撤销'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(attempts, 1);
    // Warning state still offers the retry.
    expect(find.text('已取消收藏《夜航》'), findsOneWidget);
    expect(find.text('撤销'), findsOneWidget);
    await tester.ensureVisible(find.text('撤销'));
    await tester.tap(find.widgetWithText(UiButton, '撤销'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(attempts, 2);
    expect(find.text('已取消收藏《夜航》'), findsNothing);
  });
}
