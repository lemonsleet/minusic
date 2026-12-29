import 'package:minusic/features/settings/data/app_settings_repository.dart';
import 'package:minusic/l10n/app_localizations.dart';

String themeModeName(AppLocalizations l10n, ThemeModeChoice choice) => switch (choice) {
  ThemeModeChoice.system => l10n.languageSystem,
  ThemeModeChoice.light => l10n.themeLight,
  ThemeModeChoice.dark => l10n.themeDark,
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
      ? '${l10n.accentCustom} · ${customAccentColors[settings.customAccentIndex].$1}'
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
