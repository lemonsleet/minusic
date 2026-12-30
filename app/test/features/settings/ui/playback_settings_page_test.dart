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
import 'package:minusic/features/settings/ui/settings_widgets.dart';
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

Finder _switchIn(String title) => find.descendant(
  of: find.widgetWithText(SettingsSwitchRow, title),
  matching: find.byType(Switch),
);

Finder _sliderWithLabel(String label) => find.descendant(
  of: find.widgetWithText(SettingsSliderRow, label),
  matching: find.byType(Slider),
);

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
  await tester.pump();
}

Future<void> _tapSwitch(WidgetTester tester, String title) async {
  final finder = _switchIn(title);
  await _scrollTo(tester, finder);
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _selectTransition(WidgetTester tester, String name) async {
  await _scrollTo(tester, find.text(name));
  await tester.tap(find.text(name).first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _dragSlider(WidgetTester tester, String label, double value) async {
  final finder = _sliderWithLabel(label);
  await _scrollTo(tester, finder);
  final slider = tester.widget<Slider>(finder);
  slider.onChanged!(value);
  await tester.pump();
  slider.onChangeEnd!(value);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

Future<AppSettings> _readSettings(WidgetTester tester, AppDatabase db) async =>
    (await tester.runAsync(() => DriftAppSettingsRepository(db).watch().first))!;

void main() {
  testWidgets('general defaults, five transitions, sound; sliders collapse when off', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('打开应用后自动播放'), findsOneWidget);
    expect(find.text('自动跳过错误音乐'), findsOneWidget);
    expect(find.text('允许自动获取歌词'), findsOneWidget);
    // Auto lyrics and vinyl noise are off by default: their fields/slider
    // take no space; only the non-off transition shows its overlap slider.
    expect(find.byType(TextField), findsNothing);
    expect(_sliderWithLabel('最长交叠'), findsOneWidget);
    expect(_sliderWithLabel('交叠时长'), findsNothing);
    for (final name in ['节奏融合', '自然衔接', '淡入淡出', '无缝播放', '关闭']) {
      expect(find.text(name, skipOffstage: false), findsWidgets, reason: name);
    }
    await _scrollTo(tester, find.text('唱片底噪', skipOffstage: false));
    expect(find.text('播放淡入淡出'), findsOneWidget);
    expect(find.text('待接入'), findsNothing);
    final greyed = tester.widgetList<Opacity>(find.byType(Opacity)).any((o) => o.opacity == 0.55);
    expect(greyed, isFalse, reason: 'transition cards are not greyed out');
    final switches = tester.widgetList<Switch>(find.byType(Switch, skipOffstage: false)).toList();
    expect(switches, hasLength(5));
    for (var i = 0; i < switches.length; i++) {
      expect(switches[i].onChanged, isNotNull, reason: 'switch $i enabled');
    }
    expect(_sliderWithLabel('唱片底噪'), findsNothing);
    // Bottom padding is 32dp (+ safe area), not the old mini-disc clearance.
    final list = tester.widget<ListView>(find.byType(ListView));
    final padding = list.padding! as EdgeInsets;
    expect(padding.bottom, 32);
    expect(tester.takeException(), isNull);
  });

  testWidgets('auto lyrics switch, service url and token persist to Drift', (tester) async {
    final db = await _pump(tester);
    await _tapSwitch(tester, '允许自动获取歌词');
    var settings = await _readSettings(tester, db);
    expect(settings.autoLyrics, isTrue);
    expect(find.byType(TextField), findsNWidgets(2));
    final tokenField = tester.widget<TextField>(find.byType(TextField).at(1));
    expect(tokenField.obscureText, isTrue);

    final urlField = find.byType(TextField).at(0);
    await _scrollTo(tester, urlField);
    await tester.enterText(urlField, ' https://lyrics.example.com ');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField).at(1), ' my-secret-token ');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    settings = await _readSettings(tester, db);
    expect(settings.lyricsServiceUrl, 'https://lyrics.example.com');
    expect(settings.lyricsToken, 'my-secret-token');

    // Turning the switch off hides the fields without height and keeps values.
    await _tapSwitch(tester, '允许自动获取歌词');
    settings = await _readSettings(tester, db);
    expect(settings.autoLyrics, isFalse);
    expect(find.byType(TextField), findsNothing);

    await _tapSwitch(tester, '允许自动获取歌词');
    expect(find.byType(TextField), findsNWidgets(2));
    settings = await _readSettings(tester, db);
    expect(settings.lyricsToken, 'my-secret-token', reason: 'trimmed token restored from DB');
    expect(settings.lyricsServiceUrl, 'https://lyrics.example.com');
  });

  testWidgets('all five transition cards select and persist; off hides overlap slider', (
    tester,
  ) async {
    final db = await _pump(tester);
    const cases = [
      ('节奏融合', TransitionChoice.rhythmFusion),
      ('自然衔接', TransitionChoice.natural),
      ('淡入淡出', TransitionChoice.crossfade),
      ('无缝播放', TransitionChoice.gapless),
      ('关闭', TransitionChoice.off),
    ];
    for (final (label, choice) in cases) {
      await _selectTransition(tester, label);
      final settings = await _readSettings(tester, db);
      expect(settings.transition, choice, reason: label);
      if (choice == TransitionChoice.off) {
        expect(_sliderWithLabel('最长交叠'), findsNothing);
      } else {
        expect(_sliderWithLabel('最长交叠'), findsOneWidget);
      }
    }

    await _selectTransition(tester, '淡入淡出');
    await _dragSlider(tester, '最长交叠', 7.5);
    var settings = await _readSettings(tester, db);
    expect(settings.transition, TransitionChoice.crossfade);
    expect(settings.transitionSeconds, 7.5);

    // Off collapses the slider; choosing another transition restores the value.
    await _selectTransition(tester, '关闭');
    expect(_sliderWithLabel('最长交叠'), findsNothing);
    await _selectTransition(tester, '无缝播放');
    expect(_sliderWithLabel('最长交叠'), findsOneWidget);
    expect(tester.widget<Slider>(_sliderWithLabel('最长交叠')).value, 7.5);
  });

  testWidgets('vinyl noise switch and strength slider persist; play fade stays usable', (
    tester,
  ) async {
    final db = await _pump(tester);
    await _tapSwitch(tester, '唱片底噪');
    expect((await _readSettings(tester, db)).vinylNoiseEnabled, isTrue);
    expect(_sliderWithLabel('唱片底噪'), findsOneWidget);
    expect(find.text('微弱 · 30%'), findsOneWidget);

    await _dragSlider(tester, '唱片底噪', 75);
    expect((await _readSettings(tester, db)).vinylNoisePercent, 75);
    expect(find.text('浓郁 · 75%'), findsOneWidget);

    await _dragSlider(tester, '唱片底噪', 50);
    expect((await _readSettings(tester, db)).vinylNoisePercent, 50);
    expect(find.text('适中 · 50%'), findsOneWidget);

    await _tapSwitch(tester, '唱片底噪');
    expect((await _readSettings(tester, db)).vinylNoiseEnabled, isFalse);
    expect(_sliderWithLabel('唱片底噪'), findsNothing);

    // Play fade switch + slider keep existing behavior.
    await _tapSwitch(tester, '播放淡入淡出');
    expect((await _readSettings(tester, db)).crossfadeEnabled, isTrue);
    await _dragSlider(tester, '交叠时长', 3.5);
    var settings = await _readSettings(tester, db);
    expect(settings.crossfadeEnabled, isTrue);
    expect(settings.crossfadeSeconds, 3.5);
    await _tapSwitch(tester, '播放淡入淡出');
    settings = await _readSettings(tester, db);
    expect(settings.crossfadeEnabled, isFalse);
    expect(settings.crossfadeSeconds, 3.5);
    expect(_sliderWithLabel('交叠时长'), findsNothing);
  });

  for (final width in [360.0, 480.0]) {
    testWidgets('playback settings fits 2x text at $width dp with all controls expanded', (
      tester,
    ) async {
      final db = await _pump(tester, width: width, scale: 2);
      expect(tester.takeException(), isNull);
      await _tapSwitch(tester, '允许自动获取歌词');
      await _scrollTo(tester, find.widgetWithText(TextField, '令牌'));
      expect(find.byType(TextField), findsNWidgets(2));
      expect(tester.takeException(), isNull);
      expect((await _readSettings(tester, db)).autoLyrics, isTrue);

      // Expand remaining sections while scrolling down and verify no overflow.
      await _tapSwitch(tester, '唱片底噪');
      await _tapSwitch(tester, '播放淡入淡出');
      await _selectTransition(tester, '节奏融合');
      expect(tester.takeException(), isNull);
      await _scrollTo(tester, find.text('无缝播放', skipOffstage: false));
      expect(tester.takeException(), isNull);
    });
  }
}
