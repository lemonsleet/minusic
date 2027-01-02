import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';
import 'package:minusic/features/settings/ui/playback_settings_page.dart';
import 'package:minusic/features/settings/ui/settings_widgets.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/ui/controls.dart';
import 'package:flutter/rendering.dart';

bool _robotoLoaded = false;

Future<void> _ensureRobotoLoaded() async {
  if (_robotoLoaded) return;
  String? root = Platform.environment['FLUTTER_ROOT'];
  if (root == null ||
      !File('$root/bin/cache/artifacts/material_fonts/roboto-regular.ttf').existsSync()) {
    var dir = Directory(Platform.resolvedExecutable).parent;
    for (var i = 0; i < 10; i++) {
      final candidate = '${dir.path}/bin/cache/artifacts/material_fonts/roboto-regular.ttf';
      if (File(candidate).existsSync()) {
        root = dir.path;
        break;
      }
      if (dir.parent.path == dir.path) break;
      dir = dir.parent;
    }
  }
  if (root == null) return;
  final loader = FontLoader('Roboto');
  var count = 0;
  for (final name in ['regular', 'medium', 'bold']) {
    final file = File('$root/bin/cache/artifacts/material_fonts/roboto-$name.ttf');
    if (file.existsSync()) {
      loader.addFont(Future.value(ByteData.view(file.readAsBytesSync().buffer)));
      count++;
    }
  }
  if (count > 0) {
    await loader.load();
    _robotoLoaded = true;
  }
}

Future<AppDatabase> _pump(
  WidgetTester tester, {
  double width = 390,
  double scale = 1,
  Locale locale = const Locale('zh'),
  bool useRoboto = false,
}) async {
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
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: DefaultTextStyle(
            style: TextStyle(fontFamily: useRoboto ? 'Roboto' : null),
            child: const Scaffold(body: PlaybackSettingsPage()),
          ),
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
  matching: find.byType(UiSwitch),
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
  await tester.ensureVisible(find.text(name).first);
  await tester.pump();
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
  setUpAll(_ensureRobotoLoaded);

  testWidgets('general defaults, three transitions, sound; sliders collapse when off', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('打开应用后自动播放'), findsOneWidget);
    expect(find.text('自动跳过错误音乐'), findsOneWidget);
    expect(find.text('允许自动获取歌词'), findsOneWidget);
    // Auto lyrics and vinyl noise are off by default: their fields/slider
    // take no space; only crossfade shows its overlap slider.
    expect(find.byType(TextField), findsNothing);
    expect(_sliderWithLabel('过渡时长'), findsNothing);
    expect(_sliderWithLabel('交叠时长'), findsNothing);
    for (final name in ['节奏融合', '自然衔接']) {
      expect(find.text(name, skipOffstage: false), findsNothing);
    }
    for (final name in ['淡入淡出', '无缝播放', '关闭']) {
      expect(find.text(name, skipOffstage: false), findsWidgets, reason: name);
    }
    await _scrollTo(tester, find.text('播放淡入淡出', skipOffstage: false));
    expect(find.text('唱片底噪', skipOffstage: false), findsNothing);
    expect(find.text('播放淡入淡出'), findsOneWidget);
    expect(find.text('待接入'), findsNothing);
    final greyed = tester.widgetList<Opacity>(find.byType(Opacity)).any((o) => o.opacity == 0.55);
    expect(greyed, isFalse, reason: 'transition cards are not greyed out');
    final switches = tester
        .widgetList<UiSwitch>(find.byType(UiSwitch, skipOffstage: false))
        .toList();
    expect(switches, hasLength(6));
    expect(tester.widget<UiSwitch>(_switchIn('锁屏显示播放页')).value, isFalse);
    expect(tester.widget<UiSwitch>(_switchIn('静音时暂停')).value, isFalse);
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
    expect(
      (tokenField.decoration!.enabledBorder! as OutlineInputBorder).borderRadius,
      BorderRadius.circular(24),
    );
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

  testWidgets('all three transition cards select and persist; off hides overlap slider', (
    tester,
  ) async {
    final db = await _pump(tester);
    const cases = [
      ('淡入淡出', TransitionChoice.crossfade),
      ('无缝播放', TransitionChoice.gapless),
      ('关闭', TransitionChoice.off),
    ];
    for (final (label, choice) in cases) {
      await _selectTransition(tester, label);
      final settings = await _readSettings(tester, db);
      expect(settings.transition, choice, reason: label);
      if (choice != TransitionChoice.crossfade) {
        expect(_sliderWithLabel('过渡时长'), findsNothing);
      } else {
        expect(_sliderWithLabel('过渡时长'), findsOneWidget);
      }
    }

    await _selectTransition(tester, '淡入淡出');
    await _dragSlider(tester, '过渡时长', 7.5);
    var settings = await _readSettings(tester, db);
    expect(settings.transition, TransitionChoice.crossfade);
    expect(settings.transitionSeconds, 7.5);

    // Off collapses the slider; choosing another transition restores the value.
    await _selectTransition(tester, '关闭');
    expect(_sliderWithLabel('过渡时长'), findsNothing);
    await _selectTransition(tester, '无缝播放');
    expect(_sliderWithLabel('过渡时长'), findsNothing);
    await _selectTransition(tester, '淡入淡出');
    expect(_sliderWithLabel('过渡时长'), findsOneWidget);
    expect(tester.widget<Slider>(_sliderWithLabel('过渡时长')).value, 7.5);
  });

  testWidgets('legacy noise levels survive playback edits without a noise control', (tester) async {
    final db = await _pump(tester);
    final repo = DriftAppSettingsRepository(db);
    for (final percent in [30, 75, 50]) {
      await tester.runAsync(
        () => repo.savePlayback(vinylNoiseEnabled: true, vinylNoisePercent: percent),
      );
      await tester.pumpAndSettle();
      final loaded = await _readSettings(tester, db);
      expect(loaded.vinylNoiseEnabled, isTrue);
      expect(loaded.vinylNoisePercent, percent);
      expect(find.text('唱片底噪', skipOffstage: false), findsNothing);
      expect(_sliderWithLabel('唱片底噪'), findsNothing);
    }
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
    expect(settings.vinylNoiseEnabled, isTrue);
    expect(settings.vinylNoisePercent, 50);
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
      expect(find.text('唱片底噪', skipOffstage: false), findsNothing);
      await _tapSwitch(tester, '播放淡入淡出');
      await _selectTransition(tester, '淡入淡出');
      expect(tester.takeException(), isNull);
      await _scrollTo(tester, find.text('无缝播放', skipOffstage: false));
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in [360.0, 390.0]) {
    testWidgets('transition cards share a row and labels never ellipsize (EN $width)', (
      tester,
    ) async {
      await _pump(tester, width: width, locale: const Locale('en'), useRoboto: true);
      await _scrollTo(tester, find.byKey(const Key('transition-trio')));
      expect(find.byKey(const Key('transition-trio')), findsOneWidget);
      final l10n = lookupAppLocalizations(const Locale('en'));
      for (final label in [l10n.transitionCrossfade, l10n.transitionGapless, l10n.transitionOff]) {
        final finder = find.text(label, skipOffstage: false);
        expect(finder, findsOneWidget, reason: label);
        final render = finder.evaluate().single.renderObject;
        expect(render, isA<RenderParagraph>());
        expect(
          (render! as RenderParagraph).didExceedMaxLines,
          isFalse,
          reason: '"$label" must fit without ellipsis',
        );
      }
      // Last card is horizontally reachable and selectable.
      await tester.ensureVisible(find.text(l10n.transitionOff).first);
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('transition picker remains a single row at large text', (tester) async {
    await _pump(tester, width: 360, scale: 1.4);
    expect(find.byKey(const Key('transition-picker-scroll')), findsNothing);
    expect(tester.getTopLeft(find.text('淡入淡出')).dy, tester.getTopLeft(find.text('无缝播放')).dy);
    expect(tester.takeException(), isNull);
    await _selectTransition(tester, '无缝播放');
    expect(tester.takeException(), isNull);
  });
}
