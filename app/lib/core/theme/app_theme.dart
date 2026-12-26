// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.text,
    required this.muted,
    required this.line,
    required this.accent,
    required this.vinyl,
  });

  final Color background;
  final Color surface;
  final Color text;
  final Color muted;
  final Color line;
  final Color accent;
  final Color vinyl;

  static const dark = AppColors(
    background: Color(0xFF12181C),
    surface: Color(0xFF1C252B),
    text: Color(0xFFECF2F5),
    muted: Color(0xFFA5B2BA),
    line: Color(0xFF2D3A43),
    accent: Color(0xFF477585),
    vinyl: Color(0xFF0B0F12),
  );

  static const light = AppColors(
    background: Color(0xFFF4F6F7),
    surface: Color(0xFFFFFFFF),
    text: Color(0xFF172027),
    muted: Color(0xFF66727A),
    line: Color(0xFFE4E9EC),
    accent: Color(0xFF477585),
    vinyl: Color(0xFF101418),
  );

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? text,
    Color? muted,
    Color? line,
    Color? accent,
    Color? vinyl,
  }) {
    return AppColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      line: line ?? this.line,
      accent: accent ?? this.accent,
      vinyl: vinyl ?? this.vinyl,
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      text: Color.lerp(text, other.text, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      line: Color.lerp(line, other.line, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      vinyl: Color.lerp(vinyl, other.vinyl, t)!,
    );
  }
}

/// Theme material (PAGE-APPEARANCE): default flat, neumorphic soft-extruded,
/// glass translucent. Expressed through the shared color tokens so every
/// surface follows without per-page branches.
enum AppMaterial { standard, neumorphic, glass }

abstract final class AppTheme {
  static ThemeData get light => build(brightness: Brightness.light);

  static ThemeData build({
    required Brightness brightness,
    Color accent = const Color(0xFF477585),
    AppMaterial material = AppMaterial.standard,
  }) {
    final dark = brightness == Brightness.dark;
    var colors = (dark ? AppColors.dark : AppColors.light).copyWith(
      // Dark surfaces need a lighter accent for text contrast (accent-fg).
      accent: dark ? Color.lerp(accent, Colors.white, 0.35)! : accent,
    );
    colors = switch (material) {
      AppMaterial.standard => colors,
      AppMaterial.neumorphic => colors.copyWith(
        background: dark ? const Color(0xFF161E24) : const Color(0xFFEEF4F6),
        surface: dark ? const Color(0xFF161E24) : const Color(0xFFEEF4F6),
        muted: dark ? colors.muted : const Color(0xFF59656D),
      ),
      AppMaterial.glass => colors.copyWith(
        background: Color.alphaBlend(
          accent.withValues(alpha: dark ? 0.22 : 0.14),
          colors.background,
        ),
        surface: colors.surface.withValues(alpha: 0.86),
        muted: dark ? colors.muted : const Color(0xFF59656D),
      ),
    };
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: colors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: brightness,
        surface: colors.surface,
      ),
      extensions: [colors],
    );
  }
}
