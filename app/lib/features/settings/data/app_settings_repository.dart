import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart' show Color;
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/ui/haptics.dart';

/// Language choice (PAGE-SETTINGS 语言三选): follow system / 中文 / English.
/// No Traditional option (2026-12-29 定版); a legacy zh-Hant preference
/// migrates to Simplified Chinese, the closest remaining choice.
enum LanguageChoice {
  system('system'),
  simplifiedChinese('zh-Hans'),
  english('en');

  const LanguageChoice(this.storageValue);
  final String storageValue;

  static LanguageChoice fromStorage(String? value) => switch (value) {
    'zh' || 'zh-Hans' || 'zh_Hant' || 'zh-Hant' => LanguageChoice.simplifiedChinese,
    'en' => LanguageChoice.english,
    _ => LanguageChoice.system,
  };
}

enum ThemeModeChoice {
  system('system'),
  light('light'),
  dark('dark');

  const ThemeModeChoice(this.storageValue);
  final String storageValue;

  static ThemeModeChoice fromStorage(String? value) => values.firstWhere(
    (choice) => choice.storageValue == value,
    orElse: () => ThemeModeChoice.system,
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

/// Seven Chinese-color palettes + custom segment (2026-12-29 定版,
/// tokens.json `palette`). Legacy five presets migrate to the nearest
/// palette: celadon→青玉案, forest→绿腰, amber→杏花天, crimson→朱弦,
/// violet→紫竹调; legacy `wallpaper` becomes followWallpaper=true.
enum AccentChoice {
  zhuxian(
    'zhuxian',
    0xFF9D2933,
    auxValue: 0xFFED5736,
    softValue: 0xFFF6E7E2,
    inkValue: 0xFF33272A,
    darkFgValue: 0xFFF0A49A,
    darkSoftValue: 0xFF3A2326,
  ),
  xinghua(
    'xinghua',
    0xFFA45507,
    auxValue: 0xFFFFA631,
    softValue: 0xFFF9EED8,
    inkValue: 0xFF4A3421,
    darkFgValue: 0xFFFFC078,
    darkSoftValue: 0xFF3A2A1A,
  ),
  huangying(
    'huangying',
    0xFF89660D,
    auxValue: 0xFFFFB61E,
    softValue: 0xFFFAF0D2,
    inkValue: 0xFF40351F,
    darkFgValue: 0xFFFFCE6B,
    darkSoftValue: 0xFF38301C,
  ),
  lvyao(
    'lvyao',
    0xFF4F6B45,
    auxValue: 0xFFA9C68A,
    softValue: 0xFFE7EFE1,
    inkValue: 0xFF24352A,
    darkFgValue: 0xFFB9D6A5,
    darkSoftValue: 0xFF26332A,
  ),
  qingyu(
    'qingyu',
    0xFF206864,
    auxValue: 0xFF93B5CF,
    softValue: 0xFFEAF2F1,
    inkValue: 0xFF22363B,
    darkFgValue: 0xFF9FD3CE,
    darkSoftValue: 0xFF1E3336,
  ),
  canglang(
    'canglang',
    0xFF065279,
    auxValue: 0xFF177CB0,
    softValue: 0xFFE6EFF4,
    inkValue: 0xFF1D3044,
    darkFgValue: 0xFF8FC3E4,
    darkSoftValue: 0xFF1C2E3E,
  ),
  zizhu(
    'zizhu',
    0xFF5F4B8B,
    auxValue: 0xFFB79ACB,
    softValue: 0xFFF0E8F1,
    inkValue: 0xFF382A36,
    darkFgValue: 0xFFCDB4E0,
    darkSoftValue: 0xFF2E2738,
  ),
  custom('custom', 0xFF206864);

  const AccentChoice(
    this.storageValue,
    this.colorValue, {
    this.auxValue,
    this.softValue,
    this.inkValue,
    this.darkFgValue,
    this.darkSoftValue,
  });
  final String storageValue;
  final int colorValue;
  final int? auxValue;
  final int? softValue;
  final int? inkValue;
  final int? darkFgValue;
  final int? darkSoftValue;
  AccentPalette? get palette => auxValue == null
      ? null
      : AccentPalette(
          main: Color(colorValue),
          aux: Color(auxValue!),
          soft: Color(softValue!),
          ink: Color(inkValue!),
          darkFg: Color(darkFgValue!),
          darkSoft: Color(darkSoftValue!),
        );

  static AccentChoice fromStorage(String? value) => switch (value) {
    'celadon' || 'wallpaper' => AccentChoice.qingyu,
    'forest' => AccentChoice.lvyao,
    'amber' => AccentChoice.xinghua,
    'crimson' => AccentChoice.zhuxian,
    'violet' => AccentChoice.zizhu,
    _ => values.firstWhere(
      (choice) => choice.storageValue == value,
      orElse: () => AccentChoice.qingyu,
    ),
  };
}

/// V5 custom palette in strip order.
const List<(String, int)> customAccentColors = [
  ('殷红', 0xFF982336),
  ('绯红', 0xFFB12D46),
  ('莓果', 0xFF973052),
  ('海棠', 0xFFA33F67),
  ('珊瑚', 0xFFB0433B),
  ('赭石', 0xFF94523C),
  ('栗棕', 0xFF764030),
  ('赤陶', 0xFFA34A26),
  ('琥珀', 0xFF985A10),
  ('橘褐', 0xFFA05A27),
  ('秋香', 0xFF83620F),
  ('金茶', 0xFF76611D),
  ('苔黄', 0xFF6E691D),
  ('橄榄', 0xFF61692F),
  ('松叶', 0xFF466735),
  ('竹青', 0xFF3B7042),
  ('苍翠', 0xFF317552),
  ('碧松', 0xFF15694C),
  ('翡翠', 0xFF007057),
  ('湖绿', 0xFF08746D),
  ('水碧', 0xFF126D77),
  ('孔雀', 0xFF00697D),
  ('深海', 0xFF145975),
  ('石青', 0xFF216487),
  ('天青', 0xFF396691),
  ('靛青', 0xFF215A99),
  ('靛蓝', 0xFF384A91),
  ('群青', 0xFF44439A),
  ('蓝紫', 0xFF554595),
  ('藤紫', 0xFF724D98),
  ('堇色', 0xFF79448B),
  ('桑葚', 0xFF854070),
  ('绛紫', 0xFF843756),
  ('藕荷', 0xFF80576A),
  ('墨蓝', 0xFF395063),
  ('石墨', 0xFF414D57),
];

/// Song transition effect (PAGE-PLAYBACK). Rhythm fusion needs native DSP
/// (beat detection + time-stretch) that just_audio cannot do; the option is
/// kept and labelled pending a maintainer decision, never faked.
enum TransitionChoice {
  rhythmFusion('rhythm_fusion'),
  natural('natural'),
  crossfade('crossfade'),
  gapless('gapless'),
  off('off');

  const TransitionChoice(this.storageValue);
  final String storageValue;

  static const available = [off, gapless, crossfade];
  static TransitionChoice fromStorage(String? value) => available.firstWhere(
    (choice) => choice.storageValue == value,
    orElse: () => TransitionChoice.gapless,
  );
}

/// User preferences in settings_entries, travelling with local backup
/// except [lyricsToken], which is device-local and never exported
/// (backup_codec internalBackupSettingKeys).
enum MotionLevel { reduced, standard, lively }

class AppSettings {
  const AppSettings({
    this.language = LanguageChoice.system,
    this.crossfadeEnabled = false,
    this.crossfadeSeconds = 2,
    this.themeMode = ThemeModeChoice.system,
    this.material = ThemeMaterialChoice.standard,
    this.accent = AccentChoice.qingyu,
    this.customAccentIndex = 10,
    this.followWallpaper = false,
    this.wallpaperAccentValue,
    this.autoPlayOnLaunch = false,
    this.skipErrors = true,
    this.lockScreenPlayer = false,
    this.pauseWhenMuted = false,
    this.motionLevel = MotionLevel.lively,
    this.hapticLevel = HapticLevel.standard,
    this.autoLyrics = false,
    this.lyricsServiceUrl = 'lyrics.lemonsleet.com',
    this.lyricsToken = '',
    this.transition = TransitionChoice.gapless,
    this.transitionSeconds = 3,
    this.vinylNoiseEnabled = false,
    this.vinylNoisePercent = 30,
    this.importMinDurationSeconds = 0,
    this.importFilterUnplayable = true,
  });

  final LanguageChoice language;

  /// Play fade in/out envelope (音效·播放淡入淡出), 0.5–5.0s in 0.5 steps.
  final bool crossfadeEnabled;
  final double crossfadeSeconds;
  final ThemeModeChoice themeMode;
  final ThemeMaterialChoice material;
  final AccentChoice accent;
  final int customAccentIndex;
  final bool followWallpaper;
  final int? wallpaperAccentValue;
  final bool autoPlayOnLaunch;
  final bool skipErrors;
  final bool lockScreenPlayer;
  final bool pauseWhenMuted;
  final MotionLevel motionLevel;
  final HapticLevel hapticLevel;
  final bool autoLyrics;
  final String lyricsServiceUrl;
  final String lyricsToken;
  final TransitionChoice transition;

  /// Transition overlap / max overlap, 0.5–10.0s in 0.5 steps.
  final double transitionSeconds;
  final bool vinylNoiseEnabled;

  /// 0–100 in 5 steps.
  final int vinylNoisePercent;
  final int importMinDurationSeconds;
  final bool importFilterUnplayable;

  AccentPalette? get accentPalette =>
      followWallpaper || accent == AccentChoice.custom ? null : accent.palette;
  int get accentColorValue {
    if (followWallpaper && wallpaperAccentValue != null) return wallpaperAccentValue!;
    if (accent == AccentChoice.custom) {
      return customAccentColors[customAccentIndex.clamp(0, customAccentColors.length - 1)].$2;
    }
    return accent.colorValue;
  }

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.language == language &&
      other.crossfadeEnabled == crossfadeEnabled &&
      other.crossfadeSeconds == crossfadeSeconds &&
      other.themeMode == themeMode &&
      other.material == material &&
      other.accent == accent &&
      other.customAccentIndex == customAccentIndex &&
      other.followWallpaper == followWallpaper &&
      other.wallpaperAccentValue == wallpaperAccentValue &&
      other.autoPlayOnLaunch == autoPlayOnLaunch &&
      other.skipErrors == skipErrors &&
      other.lockScreenPlayer == lockScreenPlayer &&
      other.pauseWhenMuted == pauseWhenMuted &&
      other.motionLevel == motionLevel &&
      other.hapticLevel == hapticLevel &&
      other.autoLyrics == autoLyrics &&
      other.lyricsServiceUrl == lyricsServiceUrl &&
      other.lyricsToken == lyricsToken &&
      other.transition == transition &&
      other.transitionSeconds == transitionSeconds &&
      other.vinylNoiseEnabled == vinylNoiseEnabled &&
      other.vinylNoisePercent == vinylNoisePercent &&
      other.importMinDurationSeconds == importMinDurationSeconds &&
      other.importFilterUnplayable == importFilterUnplayable;

  @override
  int get hashCode => Object.hashAll([
    language,
    crossfadeEnabled,
    crossfadeSeconds,
    themeMode,
    material,
    accent,
    customAccentIndex,
    followWallpaper,
    wallpaperAccentValue,
    autoPlayOnLaunch,
    skipErrors,
    lockScreenPlayer,
    pauseWhenMuted,
    motionLevel,
    hapticLevel,
    autoLyrics,
    lyricsServiceUrl,
    lyricsToken,
    transition,
    transitionSeconds,
    vinylNoiseEnabled,
    vinylNoisePercent,
    importMinDurationSeconds,
    importFilterUnplayable,
  ]);
}

abstract interface class AppSettingsRepository {
  Stream<AppSettings> watch();
  Future<void> saveLanguage(LanguageChoice choice);
  Future<void> saveCrossfade({required bool enabled, required double seconds});
  Future<void> saveThemeMode(ThemeModeChoice choice);
  Future<void> saveMaterial(ThemeMaterialChoice choice);
  Future<void> saveAccent(AccentChoice choice, {int? customIndex});
  Future<void> saveFollowWallpaper(bool enabled, {int? wallpaperAccentValue});
  Future<void> savePlayback({
    bool? autoPlayOnLaunch,
    bool? skipErrors,
    bool? lockScreenPlayer,
    bool? pauseWhenMuted,
    MotionLevel? motionLevel,
    HapticLevel? hapticLevel,
    bool? autoLyrics,
    String? lyricsServiceUrl,
    String? lyricsToken,
    TransitionChoice? transition,
    double? transitionSeconds,
    bool? vinylNoiseEnabled,
    int? vinylNoisePercent,
  });
  Future<void> saveImportMinDurationSeconds(int seconds);
  Future<void> saveImportFilterUnplayable(bool enabled);
}

double _stepped(String? raw, double fallback, double min, double max) {
  final value = double.tryParse(raw ?? '') ?? fallback;
  return (value.clamp(min, max) * 2).round() / 2;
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
  static const customAccentIndexKey = 'accent_custom_index';
  static const followWallpaperKey = 'accent_follow_wallpaper';
  static const wallpaperAccentKey = 'wallpaper_accent';
  static const autoPlayKey = 'playback_auto_play';
  static const skipErrorsKey = 'playback_skip_errors';
  static const lockScreenPlayerKey = 'lock_screen_player';
  static const pauseWhenMutedKey = 'pause_when_muted';
  static const motionKey = 'motion_level';
  static const hapticLevelKey = 'haptic_level';
  static const autoLyricsKey = 'playback_auto_lyrics';
  static const lyricsServiceUrlKey = 'lyrics_service_url';
  static const lyricsTokenKey = 'lyrics_token';
  static const transitionKey = 'playback_transition';
  static const transitionSecondsKey = 'playback_transition_seconds';
  static const vinylNoiseEnabledKey = 'vinyl_noise_enabled';
  static const vinylNoisePercentKey = 'vinyl_noise_percent';
  static const importMinDurationSecondsKey = 'import_min_duration_seconds';
  static const importFilterUnplayableKey = 'import_filter_unplayable';

  static const _keys = [
    languageKey,
    crossfadeEnabledKey,
    crossfadeSecondsKey,
    themeModeKey,
    materialKey,
    accentKey,
    customAccentIndexKey,
    followWallpaperKey,
    wallpaperAccentKey,
    autoPlayKey,
    skipErrorsKey,
    lockScreenPlayerKey,
    pauseWhenMutedKey,
    motionKey,
    hapticLevelKey,
    autoLyricsKey,
    lyricsServiceUrlKey,
    lyricsTokenKey,
    transitionKey,
    transitionSecondsKey,
    vinylNoiseEnabledKey,
    vinylNoisePercentKey,
    importMinDurationSecondsKey,
    importFilterUnplayableKey,
  ];

  @override
  Stream<AppSettings> watch() {
    return (_database.select(
      _database.settingsEntries,
    )..where((row) => row.key.isIn(_keys))).watch().map((rows) {
      final v = {for (final row in rows) row.key: row.value};
      final noise = int.tryParse(v[vinylNoisePercentKey] ?? '') ?? 30;
      return AppSettings(
        language: LanguageChoice.fromStorage(v[languageKey]),
        crossfadeEnabled: v[crossfadeEnabledKey] == 'true',
        crossfadeSeconds: _stepped(v[crossfadeSecondsKey], 2, 0.5, 5),
        themeMode: ThemeModeChoice.fromStorage(v[themeModeKey]),
        material: ThemeMaterialChoice.fromStorage(v[materialKey]),
        accent: AccentChoice.fromStorage(v[accentKey]),
        customAccentIndex: (int.tryParse(v[customAccentIndexKey] ?? '') ?? 10).clamp(
          0,
          customAccentColors.length - 1,
        ),
        // Legacy accent_preset=wallpaper migrates to follow-wallpaper.
        followWallpaper:
            v[followWallpaperKey] == 'true' ||
            (v[followWallpaperKey] == null && v[accentKey] == 'wallpaper'),
        wallpaperAccentValue: int.tryParse(v[wallpaperAccentKey] ?? ''),
        autoPlayOnLaunch: v[autoPlayKey] == 'true',
        skipErrors: v[skipErrorsKey] != 'false',
        lockScreenPlayer: v[lockScreenPlayerKey] == 'true',
        pauseWhenMuted: v[pauseWhenMutedKey] == 'true',
        motionLevel:
            MotionLevel.values.where((e) => e.name == v[motionKey]).firstOrNull ??
            MotionLevel.lively,
        hapticLevel:
            HapticLevel.values.where((e) => e.name == v[hapticLevelKey]).firstOrNull ??
            HapticLevel.standard,
        autoLyrics: v[autoLyricsKey] == 'true',
        lyricsServiceUrl: v[lyricsServiceUrlKey] ?? 'lyrics.lemonsleet.com',
        lyricsToken: v[lyricsTokenKey] ?? '',
        transition: TransitionChoice.fromStorage(v[transitionKey]),
        transitionSeconds: _stepped(v[transitionSecondsKey], 3, 1, 10),
        vinylNoiseEnabled: v[vinylNoiseEnabledKey] == 'true',
        vinylNoisePercent: ((noise.clamp(0, 100)) / 5).round() * 5,
        importMinDurationSeconds: (int.tryParse(v[importMinDurationSecondsKey] ?? '') ?? 0).clamp(
          0,
          120,
        ),
        importFilterUnplayable: v[importFilterUnplayableKey] != 'false',
      );
    }).distinct();
  }

  @override
  Future<void> saveImportMinDurationSeconds(int seconds) =>
      _database.saveSetting(importMinDurationSecondsKey, seconds.clamp(0, 120).toString());

  @override
  Future<void> saveImportFilterUnplayable(bool enabled) =>
      _database.saveSetting(importFilterUnplayableKey, enabled.toString());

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
  Future<void> saveAccent(AccentChoice choice, {int? customIndex}) async {
    await _database.transaction(() async {
      await _database.saveSetting(accentKey, choice.storageValue);
      await _database.saveSetting(followWallpaperKey, 'false');
      if (customIndex != null) {
        await _database.saveSetting(
          customAccentIndexKey,
          customIndex.clamp(0, customAccentColors.length - 1).toString(),
        );
      }
    });
  }

  @override
  Future<void> saveFollowWallpaper(bool enabled, {int? wallpaperAccentValue}) async {
    await _database.transaction(() async {
      await _database.saveSetting(followWallpaperKey, enabled.toString());
      if (wallpaperAccentValue != null) {
        await _database.saveSetting(wallpaperAccentKey, wallpaperAccentValue.toString());
      }
    });
  }

  @override
  Future<void> savePlayback({
    bool? autoPlayOnLaunch,
    bool? skipErrors,
    bool? lockScreenPlayer,
    bool? pauseWhenMuted,
    MotionLevel? motionLevel,
    HapticLevel? hapticLevel,
    bool? autoLyrics,
    String? lyricsServiceUrl,
    String? lyricsToken,
    TransitionChoice? transition,
    double? transitionSeconds,
    bool? vinylNoiseEnabled,
    int? vinylNoisePercent,
  }) async {
    await _database.transaction(() async {
      if (autoPlayOnLaunch != null) {
        await _database.saveSetting(autoPlayKey, autoPlayOnLaunch.toString());
      }
      if (skipErrors != null) {
        await _database.saveSetting(skipErrorsKey, skipErrors.toString());
      }
      if (lockScreenPlayer != null) {
        await _database.saveSetting(lockScreenPlayerKey, lockScreenPlayer.toString());
      }
      if (pauseWhenMuted != null) {
        await _database.saveSetting(pauseWhenMutedKey, pauseWhenMuted.toString());
      }
      if (motionLevel != null) await _database.saveSetting(motionKey, motionLevel.name);
      if (hapticLevel != null) await _database.saveSetting(hapticLevelKey, hapticLevel.name);
      if (autoLyrics != null) {
        await _database.saveSetting(autoLyricsKey, autoLyrics.toString());
      }
      if (lyricsServiceUrl != null) {
        await _database.saveSetting(lyricsServiceUrlKey, lyricsServiceUrl.trim());
      }
      if (lyricsToken != null) {
        await _database.saveSetting(lyricsTokenKey, lyricsToken.trim());
      }
      if (transition != null) {
        await _database.saveSetting(transitionKey, transition.storageValue);
      }
      if (transitionSeconds != null) {
        final clamped = (transitionSeconds.clamp(1.0, 10.0) * 2).round() / 2;
        await _database.saveSetting(transitionSecondsKey, clamped.toString());
      }
      if (vinylNoiseEnabled != null) {
        await _database.saveSetting(vinylNoiseEnabledKey, vinylNoiseEnabled.toString());
      }
      if (vinylNoisePercent != null) {
        final stepped = ((vinylNoisePercent.clamp(0, 100)) / 5).round() * 5;
        await _database.saveSetting(vinylNoisePercentKey, stepped.toString());
      }
    });
  }
}

final appSettingsRepositoryProvider = Provider<AppSettingsRepository>(
  (ref) => DriftAppSettingsRepository(ref.watch(appDatabaseProvider)),
);

final appSettingsProvider = StreamProvider<AppSettings>(
  (ref) => ref.watch(appSettingsRepositoryProvider).watch(),
);
