import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/settings/ui/settings_page.dart';
import 'package:minusic/l10n/app_localizations.dart';

Future<void> _pump(WidgetTester tester, {double textScale = 1}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: const Scaffold(body: SettingsPage()),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('settings lists appearance, backup and about in that order', (tester) async {
    await _pump(tester);
    expect(find.text('外观'), findsOneWidget);
    expect(find.text('本地备份与恢复'), findsOneWidget);
    expect(find.text('关于'), findsOneWidget);

    final appearance = tester.getTopLeft(find.text('外观')).dy;
    final backup = tester.getTopLeft(find.text('本地备份与恢复')).dy;
    final about = tester.getTopLeft(find.text('关于')).dy;
    expect(appearance < backup && backup < about, isTrue);
  });

  testWidgets('settings has no source, filter, background or reduced-motion toggles', (
    tester,
  ) async {
    await _pump(tester);
    for (final forbidden in ['来源扫描', '30 秒', '后台播放', '减少动态', '深色模式', '专辑']) {
      expect(find.textContaining(forbidden), findsNothing, reason: forbidden);
    }
  });

  testWidgets('settings is scrollable and has labelled controls at 2x text', (tester) async {
    await _pump(tester, textScale: 2);
    expect(tester.takeException(), isNull);
    expect(find.byType(ListView), findsOneWidget);
    final semantics = tester.getSemantics(find.text('本地备份与恢复'));
    expect(semantics.label, isNotEmpty);
    expect(tester.getSize(find.text('本地备份与恢复')).height, greaterThan(0));
  });
}
