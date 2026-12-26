import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';
import 'package:minusic/features/settings/data/wallpaper_accent_repository.dart';
import 'package:minusic/features/settings/ui/settings_labels.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/app_surface_card.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';

export 'settings_labels.dart' show themeModeName, materialName, accentName, accentHex;

/// 外观页（docs/design v1.11.0 PAGE-APPEARANCE）：主题模式分段、主题材质
/// 三卡、5 预设配色 + 跟随壁纸；切换即时生效并随备份保存。
class AppearancePage extends ConsumerStatefulWidget {
  const AppearancePage({super.key});

  @override
  ConsumerState<AppearancePage> createState() => _AppearancePageState();
}

class _AppearancePageState extends ConsumerState<AppearancePage> with WidgetsBindingObserver {
  var _wallpaperFailed = false;
  var _saveFailed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshWallpaperIfActive());
    }
  }

  Future<void> _refreshWallpaperIfActive() async {
    final settings = ref.read(appSettingsProvider).value;
    if (settings == null || settings.accent != AccentChoice.wallpaper) return;
    try {
      final color = await ref.read(wallpaperAccentRepositoryProvider).readNormalizedAccentColor();
      if (color != null && mounted) {
        await ref
            .read(appSettingsRepositoryProvider)
            .saveAccent(AccentChoice.wallpaper, wallpaperAccentValue: color);
      }
    } catch (_) {
      // Background refresh failure keeps last known wallpaper color.
    }
  }

  Future<void> _selectWallpaper() async {
    final repository = ref.read(appSettingsRepositoryProvider);
    try {
      final value = await ref.read(wallpaperAccentRepositoryProvider).readNormalizedAccentColor();
      if (!mounted) return;
      if (value != null) {
        await repository.saveAccent(AccentChoice.wallpaper, wallpaperAccentValue: value);
        if (mounted) setState(() => _wallpaperFailed = false);
      } else {
        // Explicit celadon fallback so label and effective color match.
        await repository.saveAccent(AccentChoice.celadon);
        if (mounted) setState(() => _wallpaperFailed = true);
      }
    } catch (_) {
      if (mounted) setState(() => _wallpaperFailed = true);
    }
  }

  Future<void> _persist(Future<void> Function() action) async {
    try {
      await action();
      if (mounted && _saveFailed) setState(() => _saveFailed = false);
    } catch (_) {
      if (mounted) setState(() => _saveFailed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final settings = ref.watch(appSettingsProvider).value ?? const AppSettings();
    final repository = ref.watch(appSettingsRepositoryProvider);
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
    final inset = MediaQuery.sizeOf(context).width < 375 ? 16.0 : 18.0;
    final presets = AccentChoice.values
        .where((choice) => choice != AccentChoice.wallpaper)
        .toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          inset,
          8,
          inset,
          122 + MediaQuery.viewPaddingOf(context).bottom,
        ),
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
          if (_saveFailed)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: InlineFeedbackBanner(
                text: l10n.settingsSaveFailed,
                tone: UndoTone.warning,
                onDismiss: () => setState(() => _saveFailed = false),
              ),
            ),
          _Label(text: l10n.themeModeTitle),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: colors.line.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(16),
            ),
            child: largeText
                ? Column(
                    children: [
                      for (final choice in ThemeModeChoice.values)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: _Segment(
                            label: themeModeName(l10n, choice),
                            selected: settings.themeMode == choice,
                            largeText: largeText,
                            onTap: () => _persist(() => repository.saveThemeMode(choice)),
                          ),
                        ),
                    ],
                  )
                : Row(
                    children: [
                      for (final choice in ThemeModeChoice.values)
                        Expanded(
                          child: _Segment(
                            label: themeModeName(l10n, choice),
                            selected: settings.themeMode == choice,
                            largeText: largeText,
                            onTap: () => _persist(() => repository.saveThemeMode(choice)),
                          ),
                        ),
                    ],
                  ),
          ),
          _Label(text: l10n.materialTitle),
          if (largeText)
            Column(
              children: [
                for (final choice in ThemeMaterialChoice.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _MaterialCard(
                      choice: choice,
                      selected: settings.material == choice,
                      largeText: largeText,
                      onTap: () => _persist(() => repository.saveMaterial(choice)),
                    ),
                  ),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (index, choice) in ThemeMaterialChoice.values.indexed) ...[
                  if (index > 0) const SizedBox(width: 12),
                  Expanded(
                    child: _MaterialCard(
                      choice: choice,
                      selected: settings.material == choice,
                      largeText: largeText,
                      onTap: () => _persist(() => repository.saveMaterial(choice)),
                    ),
                  ),
                ],
              ],
            ),
          _Label(text: l10n.accentTitle),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final choice in presets)
                _AccentDot(
                  label: accentName(l10n, choice),
                  color: Color(choice.colorValue),
                  selected: settings.accent == choice,
                  onTap: () => _persist(() => repository.saveAccent(choice)),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Semantics(
            button: true,
            selected: settings.accent == AccentChoice.wallpaper,
            label: l10n.accentWallpaper,
            child: AppSurfaceCard(
              onTap: _selectWallpaper,
              selected: settings.accent == AccentChoice.wallpaper,
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: SweepGradient(
                          colors: [
                            ...presets.map((c) => Color(c.colorValue)),
                            Color(presets.first.colorValue),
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
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _wallpaperFailed
                                ? l10n.accentWallpaperFallback
                                : l10n.accentWallpaperNote,
                            style: TextStyle(color: colors.muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    if (settings.accent == AccentChoice.wallpaper)
                      Icon(Icons.check, color: colors.accentFg, size: 22),
                  ],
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
                    accentHex(settings.accentColorValue),
                    accentName(l10n, settings.accent),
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
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.largeText,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool largeText;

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
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: largeText ? 2 : 1,
              overflow: largeText ? TextOverflow.visible : TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? colors.accentFg : colors.muted,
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
  const _MaterialCard({
    required this.choice,
    required this.selected,
    required this.onTap,
    required this.largeText,
  });

  final ThemeMaterialChoice choice;
  final bool selected;
  final VoidCallback onTap;
  final bool largeText;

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
      child: AppSurfaceCard(
        onTap: onTap,
        selected: selected,
        padding: const EdgeInsets.all(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 124),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _MaterialPreview(choice: choice),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      materialName(l10n, choice),
                      maxLines: largeText ? 2 : 1,
                      overflow: largeText ? TextOverflow.visible : TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (selected) Icon(Icons.check, color: colors.accentFg, size: 18),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                note,
                maxLines: largeText ? 3 : 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: colors.muted, fontSize: 12),
              ),
            ],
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
        color: choice == ThemeMaterialChoice.glass ? null : colors.background,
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
                  const BoxShadow(color: Colors.white, offset: Offset(-3, -3), blurRadius: 6),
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
            border: Border.all(color: selected ? colors.accentFg : Colors.transparent, width: 2),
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
