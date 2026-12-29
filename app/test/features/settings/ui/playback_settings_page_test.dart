import 'package:drift/native.dart';
// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';
import 'package:minusic/features/settings/ui/playback_settings_page.dart';
import 'package:minusic/l10n/app_localizations.dart';

Future<AppDatabase> _pump(WidgetTester tester, {double width = 390, double scale = 1}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = AppDatabase.forTest(NativeDatabase.memory());
  addTearDown(db.close);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
      child: MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('zh'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: const Scaffold(body: PlaybackSettingsPage()),
        ),
      ),
    ),
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  return db;
}

void main() {
  testWidgets('general defaults, five transitions, sound; sliders collapse when off', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('打开应用后自动播放'), findsOneWidget);
    expect(find.text('自动跳过错误音乐'), findsOneWidget);
    expect(find.text('允许自动获取歌词'), findsOneWidget);
    // Lyrics fields hidden while off; only transition slider visible.
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(Slider), findsOneWidget);
    for (final name in ['节奏融合', '自然衔接', '淡入淡出', '无缝播放', '关闭']) {
      expect(find.text(name, skipOffstage: false), findsWidgets, reason: name);
    }
    await tester.scrollUntilVisible(
      find.text('唱片底噪', skipOffstage: false),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(find.text('播放淡入淡出'), findsOneWidget);
    expect(find.textContaining('暂未生效'), findsWidgets);
    expect(find.text('待接入'), findsOneWidget, reason: 'rhythm fusion corner badge');
    final badgeOpacity = tester
        .widgetList<Opacity>(find.byType(Opacity))
        .any((o) => o.opacity == 0.55);
    expect(badgeOpacity, isTrue, reason: 'rhythm fusion card greyed');
    expect(tester.takeException(), isNull);
  });

  testWidgets('toggles and transition selection persist; lyrics fields expand', (tester) async {
    final db = await _pump(tester);
    final repo = DriftAppSettingsRepository(db);
    // Turn auto-lyrics on (third switch).
    await tester.tap(find.byType(Switch).at(2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('lyrics.lemonsleet.com'), findsOneWidget);
    // Select 关闭 transition: slider disappears.
    await tester.scrollUntilVisible(
      find.text('关闭', skipOffstage: false),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    await tester.tap(find.text('关闭').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final settings = (await tester.runAsync(() => repo.watch().first))!;
    expect(settings.autoLyrics, isTrue);
    expect(settings.transition, TransitionChoice.off);
  });

  for (final width in [360.0, 480.0]) {
    testWidgets('playback settings fits 2x text at $width dp', (tester) async {
      await _pump(tester, width: width, scale: 2);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('唱片底噪', skipOffstage: false),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
}
