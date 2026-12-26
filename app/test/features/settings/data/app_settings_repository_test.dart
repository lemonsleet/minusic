import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';

void main() {
  late AppDatabase database;
  late DriftAppSettingsRepository repository;

  setUp(() {
    database = AppDatabase.forTest(NativeDatabase.memory());
    repository = DriftAppSettingsRepository(database);
  });

  tearDown(() async => database.close());

  test('defaults follow system with crossfade off', () async {
    final settings = await repository.watch().first;
    expect(settings.language, LanguageChoice.system);
    expect(settings.crossfadeEnabled, isFalse);
    expect(settings.crossfadeSeconds, 2);
  });

  test('language and crossfade persist and clamp to 0.5 steps', () async {
    await repository.saveLanguage(LanguageChoice.english);
    await repository.saveCrossfade(enabled: true, seconds: 9);
    var settings = await repository.watch().first;
    expect(settings.language, LanguageChoice.english);
    expect(settings.crossfadeEnabled, isTrue);
    expect(settings.crossfadeSeconds, 5);

    await repository.saveThemeMode(ThemeModeChoice.dark);
    await repository.saveMaterial(ThemeMaterialChoice.glass);
    await repository.saveAccent(AccentChoice.wallpaper, wallpaperAccentValue: 0xFF336699);
    settings = await repository.watch().first;
    expect(settings.themeMode, ThemeModeChoice.dark);
    expect(settings.material, ThemeMaterialChoice.glass);
    expect(settings.accent, AccentChoice.wallpaper);
    expect(settings.accentColorValue, 0xFF336699);

    await repository.saveCrossfade(enabled: false, seconds: 1.3);
    settings = await repository.watch().first;
    expect(settings.crossfadeEnabled, isFalse);
    expect(settings.crossfadeSeconds, 1.5);
  });

  test('storage values follow spec tokens and read legacy values', () async {
    expect(LanguageChoice.simplifiedChinese.storageValue, 'zh-Hans');
    expect(LanguageChoice.traditionalChinese.storageValue, 'zh-Hant');
    expect(ThemeMaterialChoice.neumorphic.storageValue, 'mimic');

    await database.saveSetting('language', 'zh_Hant');
    await database.saveSetting('theme_material', 'neumorphic');
    var settings = await repository.watch().first;
    expect(settings.language, LanguageChoice.traditionalChinese);
    expect(settings.material, ThemeMaterialChoice.neumorphic);

    await database.saveSetting('language', 'zh-Hans');
    await database.saveSetting('theme_material', 'mimic');
    settings = await repository.watch().first;
    expect(settings.language, LanguageChoice.simplifiedChinese);
    expect(settings.material, ThemeMaterialChoice.neumorphic);
  });
}
