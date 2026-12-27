import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';

/// Language choice (PAGE-SETTINGS 多语言): follow the system or a fixed locale.
enum LanguageChoice {
  system('system'),
  simplifiedChinese('zh-Hans'),
  english('en'),
  traditionalChinese('zh-Hant');

  const LanguageChoice(this.storageValue);

  final String storageValue;

  static LanguageChoice fromStorage(String? value) => switch (value) {
    'zh' || 'zh-Hans' => LanguageChoice.simplifiedChinese,
    'zh_Hant' || 'zh-Hant' => LanguageChoice.traditionalChinese,
    'en' => LanguageChoice.english,
    _ => LanguageChoice.system,
  };
}

enum ThemeModeChoice {
  light('light'),
  dark('dark'),
  system('system');

  const ThemeModeChoice(this.storageValue);
  final String storageValue;

  static ThemeModeChoice fromStorage(String? value) => values.firstWhere(
    (choice) => choice.storageValue == value,
    orElse: () => ThemeModeChoice.light,
  );
}

enum ThemeMaterialChoice {
  standard('default'),
  neumorphic('mimic'),
  glass('glass');

  const ThemeMaterialChoice(this.storageValue);
  final String storageValue;

  static ThemeMaterialChoice fromStorage(String? value) => switch (value) {
    'neumorphic' || 'mimic' => ThemeMaterialChoice.neumorphic,
    'glass' => ThemeMaterialChoice.glass,
    _ => ThemeMaterialChoice.standard,
  };
}

enum AccentChoice {
  celadon('celadon', 0xFF477585),
  forest('forest', 0xFF3D7656),
  amber('amber', 0xFFA25620),
  crimson('crimson', 0xFFA63F4E),
  violet('violet', 0xFF6353A3),
  wallpaper('wallpaper', 0xFF477585);

  const AccentChoice(this.storageValue, this.colorValue);
  final String storageValue;

  /// Preset accent ARGB; wallpaper falls back to celadon until a wallpaper
  /// color has been read on device.
  final int colorValue;

  static AccentChoice fromStorage(String? value) => values.firstWhere(
    (choice) => choice.storageValue == value,
    orElse: () => AccentChoice.celadon,
  );
}

/// User preferences that live in settings_entries and therefore travel with
/// local backup/restore (docs/design PAGES.md 设置持久化范围).
class AppSettings {
  const AppSettings({
    this.language = LanguageChoice.system,
    this.crossfadeEnabled = false,
    this.crossfadeSeconds = 2,
    this.themeMode = ThemeModeChoice.light,
    this.material = ThemeMaterialChoice.standard,
    this.accent = AccentChoice.celadon,
    this.wallpaperAccentValue,
  });

  final LanguageChoice language;
  final bool crossfadeEnabled;

  /// 0.5–5.0 seconds in 0.5 steps.
  final double crossfadeSeconds;
  final ThemeModeChoice themeMode;
  final ThemeMaterialChoice material;
  final AccentChoice accent;

  /// Last wallpaper primary color read on device (ARGB), normalized for
  /// contrast; null until 跟随壁纸 has been enabled successfully.
  final int? wallpaperAccentValue;

  int get accentColorValue => accent == AccentChoice.wallpaper && wallpaperAccentValue != null
      ? wallpaperAccentValue!
      : accent.colorValue;

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.language == language &&
      other.crossfadeEnabled == crossfadeEnabled &&
      other.crossfadeSeconds == crossfadeSeconds &&
      other.themeMode == themeMode &&
      other.material == material &&
      other.accent == accent &&
      other.wallpaperAccentValue == wallpaperAccentValue;

  @override
  int get hashCode => Object.hash(
    language,
    crossfadeEnabled,
    crossfadeSeconds,
    themeMode,
    material,
    accent,
    wallpaperAccentValue,
  );
}

abstract interface class AppSettingsRepository {
  Stream<AppSettings> watch();
  Future<void> saveLanguage(LanguageChoice choice);
  Future<void> saveCrossfade({required bool enabled, required double seconds});
  Future<void> saveThemeMode(ThemeModeChoice choice);
  Future<void> saveMaterial(ThemeMaterialChoice choice);
  Future<void> saveAccent(AccentChoice choice, {int? wallpaperAccentValue});
}

class DriftAppSettingsRepository implements AppSettingsRepository {
  DriftAppSettingsRepository(this._database);

  final AppDatabase _database;

  static const languageKey = 'language';
  static const crossfadeEnabledKey = 'crossfade_enabled';
  static const crossfadeSecondsKey = 'crossfade_seconds';
  static const themeModeKey = 'theme_mode';
  static const materialKey = 'theme_material';
  static const accentKey = 'accent_preset';
  static const wallpaperAccentKey = 'wallpaper_accent';

  @override
  Stream<AppSettings> watch() {
    return (_database.select(_database.settingsEntries)..where(
          (row) => row.key.isIn([
            languageKey,
            crossfadeEnabledKey,
            crossfadeSecondsKey,
            themeModeKey,
            materialKey,
            accentKey,
            wallpaperAccentKey,
          ]),
        ))
        .watch()
        .map((rows) {
          final values = {for (final row in rows) row.key: row.value};
          final seconds = double.tryParse(values[crossfadeSecondsKey] ?? '') ?? 2;
          return AppSettings(
            language: LanguageChoice.fromStorage(values[languageKey]),
            crossfadeEnabled: values[crossfadeEnabledKey] == 'true',
            crossfadeSeconds: (seconds.clamp(0.5, 5.0) * 2).round() / 2,
            themeMode: ThemeModeChoice.fromStorage(values[themeModeKey]),
            material: ThemeMaterialChoice.fromStorage(values[materialKey]),
            accent: AccentChoice.fromStorage(values[accentKey]),
            wallpaperAccentValue: int.tryParse(values[wallpaperAccentKey] ?? ''),
          );
        })
        .distinct();
  }

  @override
  Future<void> saveLanguage(LanguageChoice choice) =>
      _database.saveSetting(languageKey, choice.storageValue);

  @override
  Future<void> saveCrossfade({required bool enabled, required double seconds}) async {
    final clamped = (seconds.clamp(0.5, 5.0) * 2).round() / 2;
    await _database.transaction(() async {
      await _database.saveSetting(crossfadeEnabledKey, enabled.toString());
      await _database.saveSetting(crossfadeSecondsKey, clamped.toString());
    });
  }

  @override
  Future<void> saveThemeMode(ThemeModeChoice choice) =>
      _database.saveSetting(themeModeKey, choice.storageValue);

  @override
  Future<void> saveMaterial(ThemeMaterialChoice choice) =>
      _database.saveSetting(materialKey, choice.storageValue);

  @override
  Future<void> saveAccent(AccentChoice choice, {int? wallpaperAccentValue}) async {
    await _database.saveSetting(accentKey, choice.storageValue);
    if (wallpaperAccentValue != null) {
      await _database.saveSetting(wallpaperAccentKey, wallpaperAccentValue.toString());
    }
  }
}

final appSettingsRepositoryProvider = Provider<AppSettingsRepository>(
  (ref) => DriftAppSettingsRepository(ref.watch(appDatabaseProvider)),
);

final appSettingsProvider = StreamProvider<AppSettings>(
  (ref) => ref.watch(appSettingsRepositoryProvider).watch(),
);
