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

abstract final class AppTheme {
  static ThemeData get light {
    const colors = AppColors.light;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: colors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: colors.accent,
        brightness: Brightness.light,
        surface: colors.surface,
      ),
      extensions: const [colors],
    );
  }
}
