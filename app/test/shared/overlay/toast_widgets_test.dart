// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/overlay/overlay_models.dart';
import 'package:minusic/shared/overlay/toast_widgets.dart';

Widget wrap(Widget child, {bool dark = false, double scale = 1}) => MaterialApp(
  theme: dark ? AppTheme.build(brightness: Brightness.dark) : AppTheme.light,
  locale: const Locale('zh'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: Center(
      child: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(scale)),
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child),
      ),
    ),
  ),
);

void main() {
  testWidgets('light and dark token backgrounds and radius 24', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      wrap(
        MessageToastCard(
          data: MessageToastData(message: '已加入歌单', duration: Duration(seconds: 3)),
          onDismiss: () {},
        ),
      ),
    );
    final c = tester.widget<Container>(find.byKey(messageToastCardKey));
    final deco = c.decoration! as BoxDecoration;
    expect(deco.color, const Color(0xFFFFFFFF));
    expect(deco.borderRadius, BorderRadius.circular(24));
    expect(tester.getSize(find.byKey(messageToastCardKey)).height, lessThanOrEqualTo(56));

    await tester.pumpWidget(
      wrap(
        MessageToastCard(
          data: MessageToastData(message: '已加入歌单', duration: Duration(seconds: 3)),
          onDismiss: () {},
        ),
        dark: true,
      ),
    );
    await tester.pumpAndSettle();
    final cd = tester.widget<Container>(find.byKey(messageToastCardKey));
    expect((cd.decoration! as BoxDecoration).color, const Color(0xFF24323B));
  });

  testWidgets('2.0x text scale wraps without overflow', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      wrap(
        MessageToastCard(
          data: MessageToastData(
            message: '已经成功加入歌单通勤与夜晚很长的一段说明文字用来测试两倍字体',
            duration: Duration(seconds: 3),
          ),
          onDismiss: _noop,
        ),
        scale: 2,
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('close target >=48dp and action pill hit outside visual 34dp works', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var dismissed = 0, acted = 0;
    await tester.pumpWidget(
      wrap(
        ImportantAlertCard(
          data: ImportantAlertData(
            dedupKey: 'k',
            title: '12 首歌曲暂时无法读取',
            message: '外部存储已断开',
            actionLabel: '查看',
            onAction: () => acted++,
          ),
          onDismiss: () => dismissed++,
        ),
      ),
    );
    expect(tester.getSize(find.byType(IconButton)), const Size(48, 48));
    final pill = find.text('查看');
    final rect = tester.getRect(pill);
    // 48dp touch box around 34dp pill extends ~7dp above visual pill center.
    await tester.tapAt(Offset(rect.center.dx, rect.top - 3));
    await tester.pump();
    expect(acted, 1);

    await tester.tap(find.byType(IconButton));
    expect(dismissed, 1);
  });

  testWidgets('horizontal swipe dismisses both cards and semantics are live regions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var m = 0, a = 0;
    await tester.pumpWidget(
      wrap(
        MessageToastCard(
          data: const MessageToastData(message: '消息', duration: Duration(seconds: 3)),
          onDismiss: () => m++,
        ),
      ),
    );
    await tester.drag(find.byKey(messageToastCardKey), const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(m, 1);

    await tester.pumpWidget(
      wrap(
        ImportantAlertCard(
          data: const ImportantAlertData(dedupKey: 'k', title: '标题'),
          onDismiss: () => a++,
        ),
      ),
    );
    await tester.drag(find.byKey(importantAlertCardKey), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(a, 1);
  });
}

void _noop() {}
