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

Future<void> _tapWallpaperRow(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text('跟随壁纸', skipOffstage: false),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pump();
  await tester.tap(find.text('跟随壁纸').first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('failed wallpaper read falls back to celadon even with cached color', (tester) async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    final repo = DriftAppSettingsRepository(db);
    await repo.saveAccent(AccentChoice.wallpaper, wallpaperAccentValue: 0xFF112233);
    await _pumpAppearance(tester, db: db, wallpaperRepo: _FakeWallpaperRepo(null));

    await _tapWallpaperRow(tester);

    final settings = (await tester.runAsync(() => repo.watch().first))!;
    expect(settings.accent, AccentChoice.celadon);
    expect(settings.accentColorValue, AccentChoice.celadon.colorValue);
    expect(find.text('无法读取壁纸主色，已回退青瓷'), findsOneWidget);
  });

  testWidgets('wallpaper success shows hex before name from generated l10n', (tester) async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    await _pumpAppearance(tester, db: db, wallpaperRepo: _FakeWallpaperRepo(0xFF123456));

    await _tapWallpaperRow(tester);

    final settings = (await tester.runAsync(() => DriftAppSettingsRepository(db).watch().first))!;
    expect(settings.accent, AccentChoice.wallpaper);
    expect(settings.accentColorValue, 0xFF123456);
    expect(find.text('当前配色：跟随壁纸 #123456', skipOffstage: false), findsOneWidget);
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
}
