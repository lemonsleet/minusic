import 'package:flutter/services.dart';
// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/theme/app_theme.dart';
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

/// 外观页（docs/design v1.11.0 PAGE-APPEARANCE）：主题模式分段、主题材质
/// 三卡、5 预设配色 + 跟随壁纸；切换即时生效并随备份保存。
class AppearancePage extends ConsumerStatefulWidget {
  const AppearancePage({super.key});

  @override
  ConsumerState<AppearancePage> createState() => _AppearancePageState();
}

class _AppearancePageState extends ConsumerState<AppearancePage> {
  var _wallpaperFailed = false;

  Future<void> _selectWallpaper() async {
    final repository = ref.read(appSettingsRepositoryProvider);
    try {
      final value = await const MethodChannel(
        'system_permissions',
      ).invokeMethod<int>('getWallpaperAccentColor');
      if (value == null) throw PlatformException(code: 'wallpaper_unavailable');
      await repository.saveAccent(
        AccentChoice.wallpaper,
        wallpaperAccentValue: _normalizeAccent(value),
      );
      if (mounted) setState(() => _wallpaperFailed = false);
    } on PlatformException {
      await repository.saveAccent(AccentChoice.wallpaper);
      if (mounted) setState(() => _wallpaperFailed = true);
    } on MissingPluginException {
      await repository.saveAccent(AccentChoice.wallpaper);
      if (mounted) setState(() => _wallpaperFailed = true);
    }
  }

  /// Clamp lightness so the wallpaper color keeps text contrast as accent.
  int _normalizeAccent(int value) {
    final hsl = HSLColor.fromColor(Color(value));
    final lightness = hsl.lightness.clamp(0.30, 0.42);
    final saturation = hsl.saturation.clamp(0.25, 0.75);
    return hsl.withLightness(lightness).withSaturation(saturation).toColor().toARGB32();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final settings = ref.watch(appSettingsProvider).value ?? const AppSettings();
    final repository = ref.read(appSettingsRepositoryProvider);
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(18, 8, 18, 122 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          Row(
            children: [
              BackButton(onPressed: () => Navigator.maybePop(context)),
              Expanded(
                child: Text(
                  l10n.appearanceTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.text, fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
          _Label(text: l10n.themeModeTitle),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: colors.line.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                for (final choice in ThemeModeChoice.values)
                  Expanded(
                    child: _Segment(
                      label: themeModeName(l10n, choice),
                      selected: settings.themeMode == choice,
                      onTap: () => repository.saveThemeMode(choice),
                    ),
                  ),
              ],
            ),
          ),
          _Label(text: l10n.materialTitle),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (index, choice) in ThemeMaterialChoice.values.indexed) ...[
                if (index > 0) const SizedBox(width: 12),
                Expanded(
                  child: _MaterialCard(
                    choice: choice,
                    selected: settings.material == choice,
                    onTap: () => repository.saveMaterial(choice),
                  ),
                ),
              ],
            ],
          ),
          _Label(text: l10n.accentTitle),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final choice in AccentChoice.values.where(
                (choice) => choice != AccentChoice.wallpaper,
              ))
                _AccentDot(
                  label: accentName(l10n, choice),
                  color: Color(choice.colorValue),
                  selected: settings.accent == choice,
                  onTap: () => repository.saveAccent(choice),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Semantics(
            button: true,
            selected: settings.accent == AccentChoice.wallpaper,
            label: l10n.accentWallpaper,
            child: Material(
              color: colors.surface,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: _selectWallpaper,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 72),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: settings.accent == AccentChoice.wallpaper
                          ? colors.accent
                          : colors.line,
                      width: settings.accent == AccentChoice.wallpaper ? 1.6 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: SweepGradient(
                            colors: [
                              Color(0xFF477585),
                              Color(0xFF3D7656),
                              Color(0xFFA25620),
                              Color(0xFFA63F4E),
                              Color(0xFF6353A3),
                              Color(0xFF477585),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.accentWallpaper,
                              style: TextStyle(
                                color: colors.text,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _wallpaperFailed
                                  ? l10n.accentWallpaperFallback
                                  : l10n.accentWallpaperNote,
                              style: TextStyle(color: colors.muted, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      if (settings.accent == AccentChoice.wallpaper)
                        Icon(Icons.check, color: colors.accent, size: 22),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: Color(settings.accentColorValue),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.accentCurrent(
                    accentName(l10n, settings.accent),
                    accentHex(settings.accentColorValue),
                  ),
                  style: TextStyle(color: colors.muted, fontSize: 14),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
      child: Text(
        text,
        style: TextStyle(color: colors.muted, fontSize: 14, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? colors.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? colors.accent : colors.muted,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MaterialCard extends StatelessWidget {
  const _MaterialCard({required this.choice, required this.selected, required this.onTap});

  final ThemeMaterialChoice choice;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final note = switch (choice) {
      ThemeMaterialChoice.standard => l10n.materialDefaultNote,
      ThemeMaterialChoice.neumorphic => l10n.materialNeumorphicNote,
      ThemeMaterialChoice.glass => l10n.materialGlassNote,
    };
    return Semantics(
      button: true,
      selected: selected,
      label: materialName(l10n, choice),
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 132),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? colors.accent : colors.line,
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MaterialPreview(choice: choice),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        materialName(l10n, choice),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.text,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (selected) Icon(Icons.check, color: colors.accent, size: 18),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  note,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: colors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MaterialPreview extends StatelessWidget {
  const _MaterialPreview({required this.choice});

  final ThemeMaterialChoice choice;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Container(
      height: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: choice == ThemeMaterialChoice.glass
            ? const LinearGradient(
                colors: [Color(0xFF5B7FA6), Color(0xFF9B7EB8), Color(0xFFD99A6C)],
              )
            : null,
        color: choice == ThemeMaterialChoice.glass
            ? null
            : colors.background,
        border: Border.all(color: colors.line),
      ),
      alignment: Alignment.center,
      child: Container(
        width: 64,
        height: 28,
        decoration: BoxDecoration(
          color: choice == ThemeMaterialChoice.glass
              ? Colors.white.withValues(alpha: 0.45)
              : colors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colors.line),
          boxShadow: choice == ThemeMaterialChoice.neumorphic
              ? [
                  BoxShadow(
                    color: colors.muted.withValues(alpha: 0.35),
                    offset: const Offset(3, 3),
                    blurRadius: 6,
                  ),
                  const BoxShadow(
                    color: Colors.white,
                    offset: Offset(-3, -3),
                    blurRadius: 6,
                  ),
                ]
              : null,
        ),
      ),
    );
  }
}

class _AccentDot extends StatelessWidget {
  const _AccentDot({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 52,
          height: 52,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: selected ? colors.accent : Colors.transparent, width: 2),
          ),
          child: Container(
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: selected ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
          ),
        ),
      ),
    );
  }
}
