// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';

void main() {
  test('status bar style follows the effective background contrast', () {
    final light = statusBarStyleForBackground(Colors.white);
    expect(light.statusBarColor, Colors.transparent);
    expect(light.statusBarIconBrightness, Brightness.dark);
    expect(light.statusBarBrightness, Brightness.light);

    final dark = statusBarStyleForBackground(Colors.black);
    expect(dark.statusBarColor, Colors.transparent);
    expect(dark.statusBarIconBrightness, Brightness.light);
    expect(dark.statusBarBrightness, Brightness.dark);
  });

  test('all themes choose readable status bar icons from their actual top background', () {
    for (final brightness in Brightness.values) {
      for (final material in AppMaterial.values) {
        final theme = AppTheme.build(brightness: brightness, material: material);
        final colors = theme.extension<AppColors>()!;
        final gradient = theme.extension<AppMaterialStyle>()!.pageGradient;
        final topBackground = gradient?.first ?? colors.background;
        final overlayStyle = statusBarStyleForBackground(topBackground);
        final iconColor = overlayStyle.statusBarIconBrightness == Brightness.light
            ? Colors.white
            : Colors.black;

        expect(
          colorContrastRatio(iconColor, topBackground),
          greaterThanOrEqualTo(4.5),
          reason: '$brightness $material',
        );
      }
    }
  });

  test('light theme exposes approved semantic colors', () {
    final theme = AppTheme.light;
    final colors = theme.extension<AppColors>();

    expect(theme.brightness, Brightness.light);
    expect(colors, isNotNull);
    // Background is derived by tinting the base neutral with palette.soft
    // (user palette must visibly affect page background), not raw base #F4F6F7.
    expect(colors!.background, isNot(const Color(0xFFF4F6F7)));
    expect(colorContrastRatio(colors.text, colors.background), greaterThanOrEqualTo(4.5));
    expect(colors.surface, const Color(0xFFFFFFFF));
    expect(colors.accent, const Color(0xFF206864));
    expect(colors.danger, const Color(0xFFB4483C));
    expect(AppColors.dark.danger, const Color(0xFFD97568));
    expect(AppColors.dark.accentFg, const Color(0xFF9FD3CE));
  });

  test('copyWith overrides only requested semantic colors', () {
    const colors = AppColors.light;
    final copy = colors.copyWith(accent: Colors.black);

    expect(copy.accent, Colors.black);
    expect(copy.background, colors.background);
    expect(copy.surface, colors.surface);
    expect(copy.text, colors.text);
    expect(copy.muted, colors.muted);
    expect(copy.line, colors.line);
    expect(copy.vinyl, colors.vinyl);
  });

  test('lerp handles null and both endpoints', () {
    const colors = AppColors.light;
    final dark = colors.copyWith(background: Colors.black);

    expect(colors.lerp(null, 0.5), same(colors));
    expect(colors.lerp(dark, 0).background, colors.background);
    expect(colors.lerp(dark, 1).background, Colors.black);
    expect(colors.lerp(dark, 0.5).background, Color.lerp(colors.background, Colors.black, 0.5));
  });

  test('seven palettes land tokens.json soft/dark-fg/aux/ink exactly', () {
    for (final choice in AccentChoice.values.where((c) => c.palette != null)) {
      final pal = choice.palette!;
      final light = AppTheme.build(
        brightness: Brightness.light,
        palette: pal,
      ).extension<AppColors>()!;
      expect(light.accent, pal.main, reason: choice.name);
      // fg may darken slightly from main to keep >=4.5 on exact soft token.
      expect(light.accentSoft, pal.soft);
      expect(light.accentAux, pal.aux);
      expect(light.accentInk, pal.ink);
      expect(light.text, pal.ink);
      final dark = AppTheme.build(
        brightness: Brightness.dark,
        palette: pal,
      ).extension<AppColors>()!;
      expect(dark.accentFg, pal.darkFg, reason: choice.name); // dark-fg already passes
      expect(dark.accentSoft, pal.darkSoft);
      expect(dark.accentAux, pal.aux);
      expect(dark.accentInk, pal.ink);
      expect(colorContrastRatio(dark.accentFg, dark.accentSoft), greaterThanOrEqualTo(4.5));
      expect(colorContrastRatio(light.accentFg, light.accentSoft), greaterThanOrEqualTo(4.5));
    }
  });

  test('wallpaper accent normalization guarantees >=4.5 contrast for white icons', () {
    for (final raw in [0xFF1BB7B7, 0xFFFFFF00, 0xFFFF5722, 0xFF80FFAA]) {
      final normalized = normalizeWallpaperAccentValue(raw);
      final ratio = colorContrastRatio(Color(normalized), const Color(0xFFFFFFFF));
      expect(ratio, greaterThanOrEqualTo(4.5), reason: 'raw $raw -> $normalized');
    }
  });

  test('custom palette values are pre-normalized for white foreground', () {
    for (final (name, value) in customAccentColors) {
      expect(
        colorContrastRatio(Color(value), Colors.white),
        greaterThanOrEqualTo(4.5),
        reason: name,
      );
    }
  });

  test('all materials and presets keep accentFg and accentSoft >=4.5 contrast', () {
    // Seven Chinese palettes + all 24 custom segment colors.
    const presets = [
      0xFF9D2933,
      0xFFA45507,
      0xFF89660D,
      0xFF4F6B45,
      0xFF206864,
      0xFF065279,
      0xFF5F4B8B,
      0xFFED5736,
      0xFFB36D61,
      0xFFD9820B,
      0xFFA88462,
      0xFFC08A10,
      0xFFB7A642,
      0xFF5F7A52,
      0xFF8FAE6B,
      0xFF7FA08C,
      0xFF3E8E87,
      0xFF6E97B8,
      0xFF177CB0,
      0xFF2E4E7E,
      0xFF9B7EB8,
      0xFF8C4356,
      0xFFC49BB4,
      0xFF5A3A34,
      0xFF50616D,
      0xFF3A4149,
      0xFF622A1D,
    ];
    for (final brightness in Brightness.values) {
      for (final material in AppMaterial.values) {
        for (final preset in presets) {
          final theme = AppTheme.build(
            brightness: brightness,
            accent: Color(preset),
            material: material,
          );
          final colors = theme.extension<AppColors>()!;
          final style = theme.extension<AppMaterialStyle>()!;
          final effectiveSurface = Color.alphaBlend(colors.surface, colors.background);
          expect(
            colorContrastRatio(colors.accentFg, effectiveSurface),
            greaterThanOrEqualTo(4.5),
            reason: '$brightness $material $preset accentFg',
          );
          expect(
            colorContrastRatio(colors.accentFg, colors.accentSoft),
            greaterThanOrEqualTo(4.5),
            reason: '$brightness $material $preset accentSoft',
          );
          expect(
            colorContrastRatio(colors.accent, const Color(0xFFFFFFFF)),
            greaterThanOrEqualTo(4.5),
          );
          if (material == AppMaterial.neumorphic) {
            expect(style.cardShadows, hasLength(2));
            expect(style.hasBorder, isFalse);
          } else if (material == AppMaterial.glass) {
            expect(style.blurSigma, greaterThan(0));
            expect(style.pageGradient, isNotNull);
            expect(colors.surface.a, greaterThanOrEqualTo(0.86));
          }
        }
      }
    }
  });
}
