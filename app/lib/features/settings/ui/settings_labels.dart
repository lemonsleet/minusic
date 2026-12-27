import 'package:minusic/features/settings/data/app_settings_repository.dart';
import 'package:minusic/l10n/app_localizations.dart';

String themeModeName(AppLocalizations l10n, ThemeModeChoice choice) => switch (choice) {
  ThemeModeChoice.light => l10n.themeLight,
  ThemeModeChoice.dark => l10n.themeDark,
  ThemeModeChoice.system => l10n.languageSystem,
};

String materialName(AppLocalizations l10n, ThemeMaterialChoice choice) => switch (choice) {
  ThemeMaterialChoice.standard => l10n.materialDefault,
  ThemeMaterialChoice.neumorphic => l10n.materialNeumorphic,
  ThemeMaterialChoice.glass => l10n.materialGlass,
};

String accentName(AppLocalizations l10n, AccentChoice choice) => switch (choice) {
  AccentChoice.celadon => l10n.accentCeladon,
  AccentChoice.forest => l10n.accentForest,
  AccentChoice.amber => l10n.accentAmber,
  AccentChoice.crimson => l10n.accentCrimson,
  AccentChoice.violet => l10n.accentViolet,
  AccentChoice.wallpaper => l10n.accentWallpaper,
};

String accentHex(int value) =>
    '#${(value & 0xFFFFFF).toRadixString(16).toUpperCase().padLeft(6, '0')}';
