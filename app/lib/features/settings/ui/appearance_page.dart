import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';
import 'package:minusic/features/settings/data/wallpaper_accent_repository.dart';
import 'package:minusic/features/settings/ui/settings_labels.dart';
import 'package:minusic/features/settings/ui/settings_widgets.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/app_surface_card.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';

export 'settings_labels.dart' show themeModeName, materialName, accentName, accentHex;

/// 外观页（PAGE-APPEARANCE，2026-12-29 定版）：主题模式分段（跟随系统
/// 默认）→ 材质三卡 → 配色大卡（一行 8 带名圆点：七中国色+自定义，
/// 自定义展开 24 色段滑动条，卡内跟随壁纸行开关）。无预览卡、无色值。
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
    if (state == AppLifecycleState.resumed) unawaited(_refreshWallpaperIfActive());
  }

  Future<void> _refreshWallpaperIfActive() async {
    final settings = ref.read(appSettingsProvider).value;
    if (settings == null || !settings.followWallpaper) return;
    try {
      final color = await ref.read(wallpaperAccentRepositoryProvider).readNormalizedAccentColor();
      if (color != null && mounted) {
        await ref
            .read(appSettingsRepositoryProvider)
            .saveFollowWallpaper(true, wallpaperAccentValue: color);
      }
    } catch (_) {
      // Background refresh failure keeps last known wallpaper color.
    }
  }

  Future<void> _setFollowWallpaper(bool enabled) async {
    final repository = ref.read(appSettingsRepositoryProvider);
    if (!enabled) {
      await _persist(() => repository.saveFollowWallpaper(false));
      return;
    }
    try {
      final value = await ref.read(wallpaperAccentRepositoryProvider).readNormalizedAccentColor();
      if (!mounted) return;
      if (value != null) {
        await repository.saveFollowWallpaper(true, wallpaperAccentValue: value);
        if (mounted) setState(() => _wallpaperFailed = false);
      } else {
        // Unreadable wallpaper: fall back to 青玉案, label matches color.
        await repository.saveAccent(AccentChoice.qingyu);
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
    final settings = ref.watch(appSettingsProvider).value ?? const AppSettings();
    final repository = ref.watch(appSettingsRepositoryProvider);
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
    final inset = MediaQuery.sizeOf(context).width < 375 ? 16.0 : 18.0;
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
          SettingsPageHeader(title: l10n.appearanceTitle),
          if (_saveFailed)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: InlineFeedbackBanner(
                text: l10n.settingsSaveFailed,
                tone: UndoTone.warning,
                onDismiss: () => setState(() => _saveFailed = false),
              ),
            ),
          SettingsGroupLabel(text: l10n.themeModeTitle),
          SettingsSegmented<ThemeModeChoice>(
            values: ThemeModeChoice.values,
            selected: settings.themeMode,
            labelOf: (choice) => themeModeName(l10n, choice),
            onChanged: (choice) => _persist(() => repository.saveThemeMode(choice)),
          ),
          SettingsGroupLabel(text: l10n.materialTitle),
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
          SettingsGroupLabel(text: l10n.accentTitle),
          _AccentCard(
            settings: settings,
            wallpaperFailed: _wallpaperFailed,
            onSelect: (choice) => _persist(() => repository.saveAccent(choice)),
            onCustomIndex: (index) =>
                _persist(() => repository.saveAccent(AccentChoice.custom, customIndex: index)),
            onFollowWallpaper: _setFollowWallpaper,
          ),
        ],
      ),
    );
  }
}

class _AccentCard extends StatelessWidget {
  const _AccentCard({
    required this.settings,
    required this.wallpaperFailed,
    required this.onSelect,
    required this.onCustomIndex,
    required this.onFollowWallpaper,
  });
  final AppSettings settings;
  final bool wallpaperFailed;
  final ValueChanged<AccentChoice> onSelect;
  final ValueChanged<int> onCustomIndex;
  final ValueChanged<bool> onFollowWallpaper;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = appColorsOf(context);
    final customSelected = !settings.followWallpaper && settings.accent == AccentChoice.custom;
    return AppSurfaceCard(
      radius: 27,
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              // One row of 8 named dots; wrap to 4+4 when too narrow / large text.
              final perRow =
                  constraints.maxWidth < 320 || MediaQuery.textScalerOf(context).scale(1) > 1.3
                  ? 4
                  : 8;
              final dots = [
                for (final choice in AccentChoice.values)
                  _AccentDot(
                    label: accentName(l10n, choice),
                    color: choice == AccentChoice.custom
                        ? Color(customAccentColors[settings.customAccentIndex].$2)
                        : Color(choice.colorValue),
                    auxColor: choice.auxValue == null ? null : Color(choice.auxValue!),
                    rainbow: choice == AccentChoice.custom,
                    selected: !settings.followWallpaper && settings.accent == choice,
                    onTap: () => onSelect(choice),
                  ),
              ];
              return Column(
                children: [
                  for (var i = 0; i < dots.length; i += perRow)
                    Row(
                      children: [for (final dot in dots.skip(i).take(perRow)) Expanded(child: dot)],
                    ),
                ],
              );
            },
          ),
          if (customSelected) ...[
            const SizedBox(height: 8),
            Text(
              customAccentColors[settings.customAccentIndex].$1,
              style: TextStyle(color: colors.accentFg, fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            _CustomColorStrip(index: settings.customAccentIndex, onChanged: onCustomIndex),
            const SizedBox(height: 8),
          ],
          Divider(height: 1, color: colors.line),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const SweepGradient(
                      colors: [
                        Color(0xFF9D2933),
                        Color(0xFFB05E08),
                        Color(0xFF8F6B0E),
                        Color(0xFF4F6B45),
                        Color(0xFF206864),
                        Color(0xFF065279),
                        Color(0xFF5F4B8B),
                        Color(0xFF9D2933),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.accentWallpaper,
                        style: TextStyle(
                          color: colors.text,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (wallpaperFailed)
                        Text(
                          l10n.accentWallpaperFallback,
                          style: TextStyle(color: colors.muted, fontSize: 12),
                        ),
                    ],
                  ),
                ),
                Semantics(
                  label: l10n.accentWallpaper,
                  child: Switch(value: settings.followWallpaper, onChanged: onFollowWallpaper),
                ),
              ],
            ),
          ),
        ],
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
    this.auxColor,
    this.rainbow = false,
  });
  final String label;
  final Color color;
  final Color? auxColor;
  final bool selected;
  final VoidCallback onTap;
  final bool rainbow;
  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? Color(color.toARGB32()) : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: rainbow || auxColor != null ? null : color,
                    gradient: auxColor != null && !rainbow
                        ? LinearGradient(colors: [color, auxColor!])
                        : rainbow
                        ? const SweepGradient(
                            colors: [
                              Color(0xFF9D2933),
                              Color(0xFFB05E08),
                              Color(0xFF8F6B0E),
                              Color(0xFF4F6B45),
                              Color(0xFF206864),
                              Color(0xFF065279),
                              Color(0xFF5F4B8B),
                              Color(0xFF9D2933),
                            ],
                          )
                        : null,
                  ),
                  child: rainbow
                      ? Center(
                          child: Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? colors.accentFg : colors.muted,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 24-segment custom color strip: drag anywhere, snaps to nearest segment,
/// current segment stands taller with accent outline. Live-applies on drag.
class _CustomColorStrip extends StatelessWidget {
  const _CustomColorStrip({required this.index, required this.onChanged});
  final int index;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    void pick(Offset local, double width) {
      final next = (local.dx / width * 24).floor().clamp(0, 23);
      if (next != index) onChanged(next);
    }

    return Semantics(
      slider: true,
      label: customAccentColors[index].$1,
      value: '${index + 1}/24',
      increasedValue: index < 23 ? customAccentColors[index + 1].$1 : null,
      decreasedValue: index > 0 ? customAccentColors[index - 1].$1 : null,
      onIncrease: index < 23 ? () => onChanged(index + 1) : null,
      onDecrease: index > 0 ? () => onChanged(index - 1) : null,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => pick(d.localPosition, width),
            onHorizontalDragUpdate: (d) => pick(d.localPosition, width),
            child: SizedBox(
              height: 48,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  for (var i = 0; i < 24; i++) ...[
                    if (i > 0) const SizedBox(width: 3),
                    Expanded(
                      child: Container(
                        height: i == index ? 34 : 22,
                        decoration: BoxDecoration(
                          color: Color(customAccentColors[i].$2),
                          borderRadius: BorderRadius.circular(4),
                          border: i == index ? Border.all(color: colors.accentFg, width: 2) : null,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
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
    final colors = appColorsOf(context);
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
    final colors = appColorsOf(context);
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
