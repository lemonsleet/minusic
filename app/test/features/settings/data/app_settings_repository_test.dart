import 'package:minusic/ui/haptics.dart';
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

  test('standard haptics by default, user preference persists', () async {
    expect((await repository.watch().first).motionLevel, MotionLevel.lively);
    await repository.savePlayback(motionLevel: MotionLevel.reduced);
    expect((await repository.watch().first).motionLevel, MotionLevel.reduced);
    expect(customAccentColors.length, 36);
    await repository.saveAccent(AccentChoice.custom, customIndex: 35);
    expect((await repository.watch().first).accentColorValue, 0xFF414D57);
    expect((await repository.watch().first).hapticLevel, HapticLevel.standard);
    await repository.savePlayback(hapticLevel: HapticLevel.soft);
    expect((await repository.watch().first).hapticLevel, HapticLevel.soft);
  });

  test('pauseWhenMuted opt in persists', () async {
    expect((await repository.watch().first).pauseWhenMuted, isFalse);
    await repository.savePlayback(pauseWhenMuted: true);
    expect((await repository.watch().first).pauseWhenMuted, isTrue);
  });

  test('lockScreenPlayer opt in persists', () async {
    expect((await repository.watch().first).lockScreenPlayer, isFalse);
    await repository.savePlayback(lockScreenPlayer: true);
    expect((await repository.watch().first).lockScreenPlayer, isTrue);
  });

  test('import min duration defaults to 0 and clamps to 0..120', () async {
    expect((await repository.watch().first).importMinDurationSeconds, 0);
    await repository.saveImportMinDurationSeconds(45);
    expect((await repository.watch().first).importMinDurationSeconds, 45);
    await repository.saveImportMinDurationSeconds(-5);
    expect((await repository.watch().first).importMinDurationSeconds, 0);
    await repository.saveImportMinDurationSeconds(200);
    expect((await repository.watch().first).importMinDurationSeconds, 120);
  });

  test('import filter unplayable defaults to on and persists toggles', () async {
    expect((await repository.watch().first).importFilterUnplayable, isTrue);
    await repository.saveImportFilterUnplayable(false);
    expect((await repository.watch().first).importFilterUnplayable, isFalse);
    await repository.saveImportFilterUnplayable(true);
    expect((await repository.watch().first).importFilterUnplayable, isTrue);
  });

  test('defaults: system language/theme, 青玉案, gapless transition, skip on', () async {
    final s = await repository.watch().first;
    expect(s.language, LanguageChoice.system);
    expect(s.themeMode, ThemeModeChoice.system);
    expect(s.accent, AccentChoice.qingyu);
    expect(s.accentColorValue, 0xFF206864);
    expect(s.followWallpaper, isFalse);
    expect(s.crossfadeEnabled, isFalse);
    expect(s.crossfadeSeconds, 2);
    expect(s.autoPlayOnLaunch, isFalse);
    expect(s.skipErrors, isTrue);
    expect(s.autoLyrics, isFalse);
    expect(s.lyricsServiceUrl, 'lyrics.lemonsleet.com');
    expect(s.transition, TransitionChoice.gapless);
    for (final old in ['natural', 'rhythm_fusion', 'invalid']) {
      expect(TransitionChoice.fromStorage(old), TransitionChoice.gapless);
    }
    expect(s.transitionSeconds, 3);
    expect(s.vinylNoiseEnabled, isFalse);
    expect(s.vinylNoisePercent, 30);
  });

  test('playback settings persist and clamp/step', () async {
    await repository.savePlayback(
      autoPlayOnLaunch: true,
      skipErrors: false,
      autoLyrics: true,
      lyricsServiceUrl: ' example.com ',
      lyricsToken: ' secret ',
      transition: TransitionChoice.crossfade,
      transitionSeconds: 99,
      vinylNoiseEnabled: true,
      vinylNoisePercent: 37,
    );
    final s = await repository.watch().first;
    expect(s.autoPlayOnLaunch, isTrue);
    expect(s.skipErrors, isFalse);
    expect(s.autoLyrics, isTrue);
    expect(s.lyricsServiceUrl, 'example.com');
    expect(s.lyricsToken, 'secret');
    expect(s.transition, TransitionChoice.crossfade);
    expect(s.transitionSeconds, 10);
    expect(s.vinylNoisePercent, 35);
  });

  test('custom accent index persists and drives color; wallpaper overrides', () async {
    await repository.saveAccent(AccentChoice.custom, customIndex: 0);
    var s = await repository.watch().first;
    expect(s.accent, AccentChoice.custom);
    expect(s.accentColorValue, customAccentColors[0].$2);
    await repository.saveFollowWallpaper(true, wallpaperAccentValue: 0xFF336699);
    s = await repository.watch().first;
    expect(s.followWallpaper, isTrue);
    expect(s.accent, AccentChoice.custom, reason: 'previous choice retained');
    expect(s.accentColorValue, 0xFF336699);
    await repository.saveFollowWallpaper(false);
    s = await repository.watch().first;
    expect(s.accentColorValue, customAccentColors[0].$2, reason: 'off returns to previous');
  });

  test('legacy values migrate: Hant→simplified, old presets→nearest palette', () async {
    await database.saveSetting('language', 'zh_Hant');
    await database.saveSetting('accent_preset', 'crimson');
    await database.saveSetting('theme_material', 'neumorphic');
    var s = await repository.watch().first;
    expect(s.language, LanguageChoice.simplifiedChinese);
    expect(s.accent, AccentChoice.zhuxian);
    expect(s.material, ThemeMaterialChoice.neumorphic);

    await database.saveSetting('accent_preset', 'wallpaper');
    await database.saveSetting('wallpaper_accent', '${0xFF112233}');
    s = await repository.watch().first;
    expect(s.followWallpaper, isTrue);
    expect(s.accentColorValue, 0xFF112233);
  });

  test('language/crossfade/theme persist and clamp to 0.5 steps', () async {
    await repository.saveLanguage(LanguageChoice.english);
    await repository.saveCrossfade(enabled: true, seconds: 9);
    await repository.saveThemeMode(ThemeModeChoice.dark);
    var s = await repository.watch().first;
    expect(s.language, LanguageChoice.english);
    expect(s.crossfadeSeconds, 5);
    expect(s.themeMode, ThemeModeChoice.dark);
    await repository.saveCrossfade(enabled: false, seconds: 1.3);
    s = await repository.watch().first;
    expect(s.crossfadeSeconds, 1.5);
  });
}
