import 'dart:math' as math;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:minusic/core/router/page_transitions.dart';

double _srgbChannelToLinear(double value) =>
    value <= 0.04045 ? value / 12.92 : math.pow((value + 0.055) / 1.055, 2.4).toDouble();

double _relativeLuminance(Color color) =>
    0.2126 * _srgbChannelToLinear(color.r) +
    0.7152 * _srgbChannelToLinear(color.g) +
    0.0722 * _srgbChannelToLinear(color.b);

/// WCAG 2.x contrast ratio in [1, 21] between two opaque colors.
double colorContrastRatio(Color a, Color b) {
  final la = _relativeLuminance(a);
  final lb = _relativeLuminance(b);
  final light = la > lb ? la : lb;
  final dark = la > lb ? lb : la;
  return (light + 0.05) / (dark + 0.05);
}

SystemUiOverlayStyle statusBarStyleForBackground(Color background) {
  final darkBackground =
      colorContrastRatio(background, Colors.white) >= colorContrastRatio(background, Colors.black);
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: darkBackground ? Brightness.light : Brightness.dark,
    statusBarBrightness: darkBackground ? Brightness.dark : Brightness.light,
  );
}

double _clampUnit(double value) => value < 0 ? 0 : (value > 1 ? 1 : value);

/// Adjusts HSL lightness away from [background] until contrast >= [minRatio].
Color ensureAccentContrast(Color color, Color background, double minRatio) {
  final hsl = HSLColor.fromColor(color);
  final darken = _relativeLuminance(background) >= 0.18;
  var lightness = hsl.lightness;
  for (var i = 0; i < 120; i++) {
    final candidate = hsl.withLightness(_clampUnit(lightness)).toColor();
    if (colorContrastRatio(candidate, background) >= minRatio) return candidate;
    lightness += darken ? -0.015 : 0.015;
  }
  return hsl.withLightness(_clampUnit(lightness)).toColor();
}

/// Normalizes a candidate accent (presets or wallpaper primary color) so white
/// foreground on its solid fill always reaches >= 4.5:1 (DESIGN.md 配色与对比度).
Color normalizeAccentFill(Color raw) {
  final hsl = HSLColor.fromColor(raw);
  final base = hsl
      .withLightness(hsl.lightness.clamp(0.25, 0.45))
      .withSaturation(hsl.saturation.clamp(0.25, 0.80))
      .toColor();
  return ensureAccentContrast(base, Colors.white, 4.5);
}

int normalizeWallpaperAccentValue(int argb) => normalizeAccentFill(Color(argb)).toARGB32();

/// Full seven-palette tokens (docs/design/tokens.json `palette`).
@immutable
class AccentPalette {
  const AccentPalette({
    required this.main,
    required this.aux,
    required this.soft,
    required this.ink,
    required this.darkFg,
    required this.darkSoft,
  });
  final Color main;
  final Color aux;
  final Color soft;
  final Color ink;
  final Color darkFg;
  final Color darkSoft;
}

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.text,
    required this.muted,
    required this.line,
    required this.accent,
    required this.accentFg,
    required this.accentSoft,
    required this.accentAux,
    required this.accentInk,
    required this.danger,
    required this.vinyl,
  });

  final Color background;
  final Color surface;
  final Color text;
  final Color muted;
  final Color line;

  /// Solid accent fill (white icon/text contrast >= 4.5).
  final Color accent;

  /// Foreground accent for text/icons on current surfaces (contrast >= 4.5).
  final Color accentFg;

  /// Soft accent badge background paired with [accentFg].
  final Color accentSoft;
  final Color accentAux;
  final Color accentInk;

  /// Error / destructive token (DESIGN.md: light #B4483C, dark bar #D97568).
  final Color danger;

  final Color vinyl;

  /// Opaque surface for bottom sheets / overlays. Blending surface over the
  /// opaque page background guarantees alpha == 1 even in glass material.
  Color get opaqueSurface => Color.alphaBlend(surface, background);

  static const dark = AppColors(
    background: Color(0xFF12181C),
    surface: Color(0xFF1C252B),
    text: Color(0xFFECF2F5),
    muted: Color(0xFFA5B2BA),
    line: Color(0xFF2D3A43),
    accent: Color(0xFF206864),
    accentFg: Color(0xFF9FD3CE),
    accentSoft: Color(0xFF1E3336),
    accentAux: Color(0xFF93B5CF),
    accentInk: Color(0xFF22363B),
    danger: Color(0xFFD97568),
    vinyl: Color(0xFF0B0F12),
  );

  static const light = AppColors(
    background: Color(0xFFF4F6F7),
    surface: Color(0xFFFFFFFF),
    text: Color(0xFF172027),
    muted: Color(0xFF66727A),
    line: Color(0xFFE4E9EC),
    accent: Color(0xFF206864),
    accentFg: Color(0xFF206864),
    accentSoft: Color(0xFFEAF2F1),
    accentAux: Color(0xFF93B5CF),
    accentInk: Color(0xFF22363B),
    danger: Color(0xFFB4483C),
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
    Color? accentFg,
    Color? accentSoft,
    Color? accentAux,
    Color? accentInk,
    Color? danger,
    Color? vinyl,
  }) {
    return AppColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      line: line ?? this.line,
      accent: accent ?? this.accent,
      accentFg: accentFg ?? this.accentFg,
      accentSoft: accentSoft ?? this.accentSoft,
      accentAux: accentAux ?? this.accentAux,
      accentInk: accentInk ?? this.accentInk,
      danger: danger ?? this.danger,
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
      accentFg: Color.lerp(accentFg, other.accentFg, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      accentAux: Color.lerp(accentAux, other.accentAux, t)!,
      accentInk: Color.lerp(accentInk, other.accentInk, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      vinyl: Color.lerp(vinyl, other.vinyl, t)!,
    );
  }
}

/// Theme material (PAGE-APPEARANCE): default flat, neumorphic soft-extruded,
/// glass translucent with local backdrop blur.
enum AppMaterial { standard, neumorphic, glass }

/// Non-color material tokens consumed by shared cards (DESIGN.md:147,199).
@immutable
class AppMaterialStyle extends ThemeExtension<AppMaterialStyle> {
  const AppMaterialStyle({
    required this.material,
    required this.cardShadows,
    required this.blurSigma,
    required this.hasBorder,
    this.pageGradient,
  });

  final AppMaterial material;
  final List<BoxShadow> cardShadows;
  final double blurSigma;
  final bool hasBorder;
  final List<Color>? pageGradient;

  bool get isGlass => material == AppMaterial.glass;

  @override
  AppMaterialStyle copyWith({
    AppMaterial? material,
    List<BoxShadow>? cardShadows,
    double? blurSigma,
    bool? hasBorder,
    List<Color>? pageGradient,
  }) {
    return AppMaterialStyle(
      material: material ?? this.material,
      cardShadows: cardShadows ?? this.cardShadows,
      blurSigma: blurSigma ?? this.blurSigma,
      hasBorder: hasBorder ?? this.hasBorder,
      pageGradient: pageGradient ?? this.pageGradient,
    );
  }

  @override
  AppMaterialStyle lerp(AppMaterialStyle? other, double t) {
    if (other == null) return this;
    return AppMaterialStyle(
      material: t < 0.5 ? material : other.material,
      cardShadows: t < 0.5 ? cardShadows : other.cardShadows,
      blurSigma: blurSigma + (other.blurSigma - blurSigma) * t,
      hasBorder: t < 0.5 ? hasBorder : other.hasBorder,
      pageGradient: other.pageGradient ?? pageGradient,
    );
  }
}

AppColors appColorsOf(BuildContext context) {
  final theme = Theme.of(context);
  return theme.extension<AppColors>() ??
      (theme.brightness == Brightness.dark ? AppColors.dark : AppColors.light);
}

abstract final class AppTheme {
  static ThemeData get light => build(brightness: Brightness.light);

  static ThemeData build({
    required Brightness brightness,
    Color accent = const Color(0xFF206864),
    AccentPalette? palette,
    AppMaterial material = AppMaterial.standard,
  }) {
    final dark = brightness == Brightness.dark;
    final base = dark ? AppColors.dark : AppColors.light;
    final accentFill = palette?.main ?? normalizeAccentFill(accent);

    var background = base.background;
    var surface = base.surface;
    var muted = base.muted;
    var shadows = const <BoxShadow>[];
    var blurSigma = 0.0;
    var hasBorder = true;
    List<Color>? pageGradient;

    final softLight =
        palette?.soft ?? Color.alphaBlend(accentFill.withValues(alpha: 0.12), base.background);
    final softDark =
        palette?.darkSoft ?? Color.alphaBlend(accentFill.withValues(alpha: 0.26), base.background);
    switch (material) {
      case AppMaterial.standard:
        // Palette-linked page background: changing accent visibly tints the
        // whole app background in both light and dark themes (maintainer P0-2).
        background = dark
            ? Color.alphaBlend(softDark.withValues(alpha: 0.50), base.background)
            : Color.alphaBlend(softLight.withValues(alpha: 0.52), base.background);
        break;
      case AppMaterial.neumorphic:
        background = dark
            ? Color.alphaBlend(softDark.withValues(alpha: 0.45), base.background)
            : Color.alphaBlend(softLight.withValues(alpha: 0.45), base.background);
        surface = background;
        muted = ensureAccentContrast(dark ? base.muted : const Color(0xFF59656D), background, 4.6);
        hasBorder = false;
        shadows = dark
            ? const [
                BoxShadow(color: Color(0x99000000), offset: Offset(4, 4), blurRadius: 12),
                BoxShadow(color: Color(0xFF25343E), offset: Offset(-4, -4), blurRadius: 12),
              ]
            : const [
                BoxShadow(color: Color(0xFFCBD8DE), offset: Offset(4, 4), blurRadius: 12),
                BoxShadow(color: Color(0xFFFFFFFF), offset: Offset(-4, -4), blurRadius: 12),
              ];
        break;
      case AppMaterial.glass:
        background = Color.alphaBlend(
          accentFill.withValues(alpha: dark ? 0.24 : 0.16),
          base.background,
        );
        surface = base.surface.withValues(alpha: 0.88);
        muted = dark ? base.muted : const Color(0xFF59656D);
        blurSigma = 14;
        shadows = const [BoxShadow(color: Color(0x1A192B33), blurRadius: 20, offset: Offset(0, 8))];
        pageGradient = [
          Color.lerp(accentFill, base.background, dark ? 0.72 : 0.76)!,
          background,
          Color.lerp(palette?.aux ?? accentFill, base.background, dark ? 0.66 : 0.84)!,
        ];
        break;
    }

    final effectiveSurface = Color.alphaBlend(surface, background);
    // Named palettes use tokens.json exactly; only custom/wallpaper derive.
    var accentFg = palette == null
        ? ensureAccentContrast(accentFill, effectiveSurface, 4.6)
        : ensureAccentContrast(
            dark ? palette.darkFg : palette.main,
            dark ? palette.darkSoft : palette.soft,
            4.6,
          );
    var accentSoft = palette == null
        ? Color.alphaBlend(accentFill.withValues(alpha: dark ? 0.22 : 0.10), effectiveSurface)
        : (dark ? palette.darkSoft : palette.soft);
    if (palette == null) {
      var softAlpha = dark ? 0.22 : 0.10;
      accentFg = ensureAccentContrast(accentFg, accentSoft, 4.6);
      while (colorContrastRatio(accentFg, accentSoft) < 4.6 && softAlpha > 0.001) {
        softAlpha -= 0.01;
        accentSoft = Color.alphaBlend(accentFill.withValues(alpha: softAlpha), effectiveSurface);
      }
    }

    final colors = base.copyWith(
      background: background,
      surface: surface,
      accent: accentFill,
      accentFg: ensureAccentContrast(accentFg, background, 4.6),
      accentSoft: accentSoft,
      accentAux: palette?.aux ?? accentFill,
      accentInk: palette?.ink ?? base.accentInk,
      text: palette != null && !dark ? palette.ink : base.text,
      muted: ensureAccentContrast(muted, background, 4.6),
    );

    return ThemeData(
      useMaterial3: true,
      // MOTION.md 页面层级转场: layered stack transition. Router pages set
      // durations explicitly; this covers other MaterialPageRoute pushes.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: AppLayeredPageTransitionsBuilder(),
          TargetPlatform.iOS: AppLayeredPageTransitionsBuilder(),
          TargetPlatform.linux: AppLayeredPageTransitionsBuilder(),
          TargetPlatform.macOS: AppLayeredPageTransitionsBuilder(),
          TargetPlatform.windows: AppLayeredPageTransitionsBuilder(),
        },
      ),
      brightness: brightness,
      scaffoldBackgroundColor: material == AppMaterial.glass
          ? Colors.transparent
          : colors.background,
      colorScheme: ColorScheme.fromSeed(seedColor: accentFill, brightness: brightness).copyWith(
        primary: accentFill,
        onPrimary: Colors.white,
        primaryContainer: accentSoft,
        surface: effectiveSurface,
      ),
      extensions: [
        colors,
        AppMaterialStyle(
          material: material,
          cardShadows: shadows,
          blurSigma: blurSigma,
          hasBorder: hasBorder,
          pageGradient: pageGradient,
        ),
      ],
    );
  }
}

/// Layered page transition fallback (MOTION.md 页面层级转场).
class AppLayeredPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppLayeredPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => buildLayeredTransition(context, animation, secondaryAnimation, child);
}

/// 180ms ease-out fade for startup/onboarding (MOTION.md). Reduced-motion
/// replaces content directly (opacity pinned, route duration handled by router).
class AppFadePageTransitionsBuilder extends PageTransitionsBuilder {
  const AppFadePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: child,
    );
  }
}
