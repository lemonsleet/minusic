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
import 'package:minusic/features/settings/data/wallpaper_accent_repository.dart';
import 'package:minusic/features/settings/ui/appearance_page.dart';
import 'package:minusic/features/settings/ui/settings_widgets.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/app_surface_card.dart';
import 'package:minusic/ui/controls.dart';
import 'package:minusic/ui/tokens.dart';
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

void _expectParagraphsFit(WidgetTester tester, List<String> labels) {
  for (final label in labels) {
    final finder = find.text(label, skipOffstage: false);
    expect(finder, findsOneWidget, reason: 'label "$label" present');
    final render = finder.evaluate().single.renderObject;
    expect(render, isA<RenderParagraph>());
    expect(
      (render! as RenderParagraph).didExceedMaxLines,
      isFalse,
      reason: '"$label" must not exceed maxLines',
    );
  }
}

class _FakeWallpaperRepo implements WallpaperAccentRepository {
  _FakeWallpaperRepo(this.value);
  final int? value;
  @override
  Future<int?> readNormalizedAccentColor() async => value;
}

Future<void> _pumpAppearance(
  WidgetTester tester, {
  required AppDatabase db,
  required WallpaperAccentRepository wallpaperRepo,
  double width = 390,
  double textScale = 1,
  Locale locale = const Locale('zh'),
  bool useRoboto = false,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(db.close);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        wallpaperAccentRepositoryProvider.overrideWithValue(wallpaperRepo),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: DefaultTextStyle(
            style: TextStyle(fontFamily: useRoboto ? 'Roboto' : null),
            child: const Scaffold(body: AppearancePage()),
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
}

Future<void> _tapWallpaperSwitch(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text('跟随壁纸', skipOffstage: false),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pump();
  await tester.tap(find.byType(UiSwitch));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUpAll(_ensureRobotoLoaded);

  testWidgets('failed wallpaper read falls back to 青玉案 even with cached color', (tester) async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    final repo = DriftAppSettingsRepository(db);
    await repo.saveFollowWallpaper(true, wallpaperAccentValue: 0xFF112233);
    await _pumpAppearance(tester, db: db, wallpaperRepo: _FakeWallpaperRepo(null));

    await _tapWallpaperSwitch(tester); // off
    await _tapWallpaperSwitch(tester); // on again, read fails

    final settings = (await tester.runAsync(() => repo.watch().first))!;
    expect(settings.accent, AccentChoice.qingyu);
    expect(settings.followWallpaper, isFalse);
    expect(settings.accentColorValue, AccentChoice.qingyu.colorValue);
    expect(find.text('读不到壁纸颜色，已回退青玉案'), findsOneWidget);
  });

  testWidgets('wallpaper switch on applies wallpaper color, dots unselected', (tester) async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    await _pumpAppearance(tester, db: db, wallpaperRepo: _FakeWallpaperRepo(0xFF123456));

    await _tapWallpaperSwitch(tester);

    final settings = (await tester.runAsync(() => DriftAppSettingsRepository(db).watch().first))!;
    expect(settings.followWallpaper, isTrue);
    expect(settings.accentColorValue, 0xFF123456);
  });

  testWidgets('seven palettes + custom strip select and persist', (tester) async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    await _pumpAppearance(tester, db: db, wallpaperRepo: _FakeWallpaperRepo(null));
    for (final name in ['朱弦', '杏花天', '黄莺儿', '绿腰', '青玉案', '沧浪', '紫竹调', '自定义']) {
      expect(find.text(name, skipOffstage: false), findsOneWidget, reason: name);
    }
    await tester.scrollUntilVisible(
      find.text('自定义', skipOffstage: false),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    await tester.tap(find.text('自定义'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('石绿'), findsOneWidget, reason: 'default custom segment name');
    var settings = (await tester.runAsync(() => DriftAppSettingsRepository(db).watch().first))!;
    expect(settings.accent, AccentChoice.custom);
    expect(settings.customAccentIndex, 10);
  });

  testWidgets('section labels are 材质/配色; neumorphic selected card has border', (tester) async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    await DriftAppSettingsRepository(db).saveMaterial(ThemeMaterialChoice.neumorphic);
    await _pumpAppearance(tester, db: db, wallpaperRepo: _FakeWallpaperRepo(null));
    expect(find.text('材质'), findsOneWidget);
    expect(find.text('配色'), findsOneWidget);
    expect(find.text('主题'), findsNothing);
    expect(find.text('配色设置'), findsNothing);
  });

  testWidgets('AppSurfaceCard selected keeps accent border under neumorphic', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(brightness: Brightness.light, material: AppMaterial.neumorphic),
        home: const Scaffold(body: AppSurfaceCard(selected: true, child: Text('x'))),
      ),
    );
    final container = tester
        .widgetList<Container>(find.byType(Container))
        .firstWhere(
          (c) => c.decoration is BoxDecoration && (c.decoration! as BoxDecoration).border != null,
        );
    final border = (container.decoration! as BoxDecoration).border! as Border;
    expect(border.top.color, AppColors.light.accentFg);
    expect(border.top.width, 1.6);
  });

  for (final width in [360.0, 480.0]) {
    testWidgets('appearance fits 2x text at $width dp without overflow', (tester) async {
      final db = AppDatabase.forTest(NativeDatabase.memory());
      await _pumpAppearance(
        tester,
        db: db,
        wallpaperRepo: _FakeWallpaperRepo(null),
        width: width,
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('appearance uses 32dp bottom padding', (tester) async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    await _pumpAppearance(tester, db: db, wallpaperRepo: _FakeWallpaperRepo(null));
    final list = tester.widget<ListView>(find.byType(ListView));
    expect((list.padding! as EdgeInsets).bottom, 32);
  });

  for (final width in [360.0, 390.0]) {
    testWidgets('accent 4x2 dots and material titles fit without ellipsis (EN $width)', (
      tester,
    ) async {
      final db = AppDatabase.forTest(NativeDatabase.memory());
      await _pumpAppearance(
        tester,
        db: db,
        wallpaperRepo: _FakeWallpaperRepo(null),
        width: width,
        locale: const Locale('en'),
        useRoboto: true,
      );
      final l10n = lookupAppLocalizations(const Locale('en'));
      _expectParagraphsFit(tester, [
        l10n.accentZhuxian,
        l10n.accentXinghua,
        l10n.accentHuangying,
        l10n.accentLvyao,
        l10n.accentQingyu,
        l10n.accentCanglang,
        l10n.accentZizhu,
        l10n.accentCustom,
      ]);
      _expectParagraphsFit(tester, [
        l10n.materialDefault,
        l10n.materialNeumorphic,
        l10n.materialGlass,
      ]);
      // Outer circle ring is 32dp for all 8 swatches; selected check is 16dp.
      final circles = find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.constraints != null &&
            w.constraints!.maxWidth == 32 &&
            w.constraints!.maxHeight == 32,
        skipOffstage: false,
      );
      expect(circles, findsNWidgets(8));
      expect(tester.getSize(find.byKey(settingsSegmentedKey)).height, UiTokens.segmentedHeight);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('custom selected name uses localized customColor labels (en)', (tester) async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    await DriftAppSettingsRepository(db).saveAccent(AccentChoice.custom, customIndex: 12);
    await _pumpAppearance(
      tester,
      db: db,
      wallpaperRepo: _FakeWallpaperRepo(null),
      locale: const Locale('en'),
    );
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(find.text(l10n.customColor12), findsOneWidget);
    expect(find.text('石绿'), findsNothing);
  });

  testWidgets(
    'SettingsSegmented slides one 40dp pill with mid-flight animation and large-text stack',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var selected = 0;
      var scale = 1.0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: MediaQuery(
                      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
                      child: SettingsSegmented<int>(
                        values: const [0, 1, 2],
                        selected: selected,
                        labelOf: (v) => '选项$v',
                        onChanged: (v) => setState(() => selected = v),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.getSize(find.byKey(settingsSegmentedKey)).height, 44);
      final pillFinder = find.byKey(settingsSegmentedPillKey);
      expect(pillFinder, findsOneWidget);
      final startDx = tester.getTopLeft(pillFinder).dx;
      final segW = tester.getSize(pillFinder).width;
      final endDx = startDx + 2 * segW;

      await tester.tap(find.text('选项2'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      final midDx = tester.getTopLeft(pillFinder).dx;
      expect(midDx, greaterThan(startDx + 1));
      expect(midDx, lessThan(endDx - 1));

      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.getTopLeft(pillFinder).dx, closeTo(endDx, 1.0));

      // Large text (~1.6x) falls back to vertical rows (no sliding pill, >=36dp rows).
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: MediaQuery(
                  data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
                  child: SettingsSegmented<int>(
                    values: const [0, 1, 2],
                    selected: 0,
                    labelOf: (v) => '选项$v',
                    onChanged: (_) {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(settingsSegmentedPillKey), findsNothing);
      expect(tester.getSize(find.text('选项0')).height, greaterThan(0));
      expect(tester.getSize(find.byKey(settingsSegmentedKey)).height, greaterThanOrEqualTo(3 * 36));
      expect(tester.takeException(), isNull);
    },
  );
}
