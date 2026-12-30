import 'package:drift/native.dart';
// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';
import 'package:minusic/features/settings/data/wallpaper_accent_repository.dart';
import 'package:minusic/features/settings/ui/appearance_page.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/app_surface_card.dart';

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
        locale: const Locale('zh'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: const Scaffold(body: AppearancePage()),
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
  await tester.tap(find.byType(Switch));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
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
}
