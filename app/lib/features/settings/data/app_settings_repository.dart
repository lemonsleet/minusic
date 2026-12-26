import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';

/// Language choice (PAGE-SETTINGS 多语言): follow the system or a fixed locale.
enum LanguageChoice {
  system('system'),
  simplifiedChinese('zh'),
  english('en'),
  traditionalChinese('zh_Hant');

  const LanguageChoice(this.storageValue);

  final String storageValue;

  static LanguageChoice fromStorage(String? value) => values.firstWhere(
    (choice) => choice.storageValue == value,
    orElse: () => LanguageChoice.system,
  );
}

/// User preferences that live in settings_entries and therefore travel with
/// local backup/restore (docs/design PAGES.md 设置持久化范围).
class AppSettings {
  const AppSettings({
    this.language = LanguageChoice.system,
    this.crossfadeEnabled = false,
    this.crossfadeSeconds = 2,
  });

  final LanguageChoice language;
  final bool crossfadeEnabled;

  /// 0.5–5.0 seconds in 0.5 steps.
  final double crossfadeSeconds;

  AppSettings copyWith({
    LanguageChoice? language,
    bool? crossfadeEnabled,
    double? crossfadeSeconds,
  }) => AppSettings(
    language: language ?? this.language,
    crossfadeEnabled: crossfadeEnabled ?? this.crossfadeEnabled,
    crossfadeSeconds: crossfadeSeconds ?? this.crossfadeSeconds,
  );
}

abstract interface class AppSettingsRepository {
  Stream<AppSettings> watch();
  Future<void> saveLanguage(LanguageChoice choice);
  Future<void> saveCrossfade({required bool enabled, required double seconds});
}

class DriftAppSettingsRepository implements AppSettingsRepository {
  DriftAppSettingsRepository(this._database);

  final AppDatabase _database;

  static const languageKey = 'language';
  static const crossfadeEnabledKey = 'crossfade_enabled';
  static const crossfadeSecondsKey = 'crossfade_seconds';

  @override
  Stream<AppSettings> watch() {
    return (_database.select(_database.settingsEntries)..where(
          (row) => row.key.isIn([languageKey, crossfadeEnabledKey, crossfadeSecondsKey]),
        ))
        .watch()
        .map((rows) {
          final values = {for (final row in rows) row.key: row.value};
          final seconds = double.tryParse(values[crossfadeSecondsKey] ?? '') ?? 2;
          return AppSettings(
            language: LanguageChoice.fromStorage(values[languageKey]),
            crossfadeEnabled: values[crossfadeEnabledKey] == 'true',
            crossfadeSeconds: (seconds.clamp(0.5, 5.0) * 2).round() / 2,
          );
        });
  }

  @override
  Future<void> saveLanguage(LanguageChoice choice) =>
      _database.saveSetting(languageKey, choice.storageValue);

  @override
  Future<void> saveCrossfade({required bool enabled, required double seconds}) async {
    final clamped = (seconds.clamp(0.5, 5.0) * 2).round() / 2;
    await _database.saveSetting(crossfadeEnabledKey, enabled.toString());
    await _database.saveSetting(crossfadeSecondsKey, clamped.toString());
  }
}

final appSettingsRepositoryProvider = Provider<AppSettingsRepository>(
  (ref) => DriftAppSettingsRepository(ref.watch(appDatabaseProvider)),
);

final appSettingsProvider = StreamProvider<AppSettings>(
  (ref) => ref.watch(appSettingsRepositoryProvider).watch(),
);
