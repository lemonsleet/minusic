import 'package:minusic/features/settings/data/app_settings_repository.dart';
import 'package:minusic/l10n/app_localizations.dart';

String themeModeName(AppLocalizations l10n, ThemeModeChoice choice) => switch (choice) {
  ThemeModeChoice.system => l10n.themeModeSystem,
  ThemeModeChoice.light => l10n.themeLight,
  ThemeModeChoice.dark => l10n.themeDark,
};

String customAccentName(AppLocalizations l10n, int index) => switch (index) {
  0 => l10n.customColor0,
  1 => l10n.customColor1,
  2 => l10n.customColor2,
  3 => l10n.customColor3,
  4 => l10n.customColor4,
  5 => l10n.customColor5,
  6 => l10n.customColor6,
  7 => l10n.customColor7,
  8 => l10n.customColor8,
  9 => l10n.customColor9,
  10 => l10n.customColor10,
  11 => l10n.customColor11,
  12 => l10n.customColor12,
  13 => l10n.customColor13,
  14 => l10n.customColor14,
  15 => l10n.customColor15,
  16 => l10n.customColor16,
  17 => l10n.customColor17,
  18 => l10n.customColor18,
  19 => l10n.customColor19,
  20 => l10n.customColor20,
  21 => l10n.customColor21,
  22 => l10n.customColor22,
  23 => l10n.customColor23,
  24 => l10n.customColor24,
  25 => l10n.customColor25,
  26 => l10n.customColor26,
  27 => l10n.customColor27,
  28 => l10n.customColor28,
  29 => l10n.customColor29,
  30 => l10n.customColor30,
  31 => l10n.customColor31,
  32 => l10n.customColor32,
  33 => l10n.customColor33,
  34 => l10n.customColor34,
  35 => l10n.customColor35,

  _ => l10n.customColor0,
};

String materialName(AppLocalizations l10n, ThemeMaterialChoice choice) => switch (choice) {
  ThemeMaterialChoice.standard => l10n.materialDefault,
  ThemeMaterialChoice.neumorphic => l10n.materialNeumorphic,
  ThemeMaterialChoice.glass => l10n.materialGlass,
};

String accentName(AppLocalizations l10n, AccentChoice choice) => switch (choice) {
  AccentChoice.zhuxian => l10n.accentZhuxian,
  AccentChoice.xinghua => l10n.accentXinghua,
  AccentChoice.huangying => l10n.accentHuangying,
  AccentChoice.lvyao => l10n.accentLvyao,
  AccentChoice.qingyu => l10n.accentQingyu,
  AccentChoice.canglang => l10n.accentCanglang,
  AccentChoice.zizhu => l10n.accentZizhu,
  AccentChoice.custom => l10n.accentCustom,
};

/// Appearance entry note, e.g. 跟随系统 · 默认 · 青玉案 / 跟随壁纸.
String appearanceNote(AppLocalizations l10n, AppSettings settings) {
  final accent = settings.followWallpaper
      ? l10n.accentWallpaper
      : settings.accent == AccentChoice.custom
      ? '${l10n.accentCustom} · ${customAccentName(l10n, settings.customAccentIndex)}'
      : accentName(l10n, settings.accent);
  return '${themeModeName(l10n, settings.themeMode)} · '
      '${materialName(l10n, settings.material)} · $accent';
}

String transitionName(AppLocalizations l10n, TransitionChoice choice) => switch (choice) {
  TransitionChoice.rhythmFusion => l10n.transitionRhythm,
  TransitionChoice.natural => l10n.transitionNatural,
  TransitionChoice.crossfade => l10n.transitionCrossfade,
  TransitionChoice.gapless => l10n.transitionGapless,
  TransitionChoice.off => l10n.transitionOff,
};

String accentHex(int value) =>
    '#${(value & 0xFFFFFF).toRadixString(16).toUpperCase().padLeft(6, '0')}';
