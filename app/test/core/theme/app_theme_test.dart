// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';

void main() {
  test('light theme exposes approved semantic colors', () {
    final theme = AppTheme.light;
    final colors = theme.extension<AppColors>();

    expect(theme.brightness, Brightness.light);
    expect(colors, isNotNull);
    expect(colors!.background, const Color(0xFFF4F6F7));
    expect(colors.surface, const Color(0xFFFFFFFF));
    expect(colors.accent, const Color(0xFF477585));
    expect(colors.danger, const Color(0xFFB4483C));
    expect(AppColors.dark.danger, const Color(0xFFD97568));
    expect(AppColors.dark.accentFg, const Color(0xFF8CCBDC));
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

  test('wallpaper accent normalization guarantees >=4.5 contrast for white icons', () {
    for (final raw in [0xFF1BB7B7, 0xFFFFFF00, 0xFFFF5722, 0xFF80FFAA]) {
      final normalized = normalizeWallpaperAccentValue(raw);
      final ratio = colorContrastRatio(Color(normalized), const Color(0xFFFFFFFF));
      expect(ratio, greaterThanOrEqualTo(4.5), reason: 'raw $raw -> $normalized');
    }
  });

  test('all materials and presets keep accentFg and accentSoft >=4.5 contrast', () {
    const presets = [0xFF477585, 0xFF3D7656, 0xFFA25620, 0xFFA63F4E, 0xFF6353A3];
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
