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
}
