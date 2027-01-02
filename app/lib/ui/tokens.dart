// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';

/// Design-token bridge for the project UI library.
///
/// Values mirror `docs/design/tokens.json` / `tokens.css` and the semantic
/// `AppColors` / `AppMaterialStyle` extensions in `core/theme/app_theme.dart`.
/// Library components never hardcode color literals: every color resolves from
/// the active [AppColors] or [ThemeData.colorScheme].
abstract final class UiTokens {
  // Spacing scale (dp).
  static const double space1 = 4;
  static const double space2 = 8;
  static const double space3 = 12;
  static const double space4 = 16;
  static const double space6 = 24;
  static const double space8 = 32;

  // Radius scale (dp).
  static const double radiusRow = 12;
  static const double radiusAction = 14;
  static const double radiusInput = 14;
  static const double radiusCard = 16;
  static const double radiusSearch = 16;
  static const double radiusAlert = 20;
  static const double radiusDialog = 24;
  static const double radiusToast = 24;
  static const double radiusSheet = 28;
  static const double radiusNav = 29;
  static const double radiusCover = 9;
  static const double radiusPill = 999;

  // Geometry (dp).
  static const double iconViewBox = 24;
  static const double iconStrokeWidth = 1.5;
  static const double iconSizeXs = 16;
  static const double iconSizeSm = 18;
  static const double iconSizeMd = 20;
  static const double iconSizeTransport = 22;
  static const double iconSizeLg = 24;
  static const double iconSizeNav = 24;
  static const double segmentedHeight = 44;
  static const double touchMin = 48;
  static const double controlMinHeight = 48;
  static const double rowMinHeight = 56;
  static const double trackRowMinHeight = 62;
  static const double settingRowMinHeight = 52;
  static const double searchHeight = 52;
  static const double chipHeight = 40;
  static const double buttonHeight = 48;
  static const double dialogMaxWidth = 320;
  static const double toastMaxWidth = 360;
  static const double toastBottomOffset = 124;
  static const double toastSettingsBottomOffset = 32;
  static const double importantToastTopOffset = 64;
  static const double sliderTrackHeight = 5;
  static const double sliderHitHeight = 48;
  static const double sliderThumbSize = 18;
  static const double switchWidth = 46;
  static const double switchHeight = 28;
  static const double sheetHandleWidth = 36;
  static const double sheetHandleHeight = 4;

  // Motion (MOTION.md): 140–180ms normal, 100ms reduced-motion.
  static const Duration press = Duration(milliseconds: 90);
  static const Duration inline = Duration(milliseconds: 120);
  static const Duration short = Duration(milliseconds: 140);
  static const Duration medium = Duration(milliseconds: 160);
  static const Duration toast = Duration(milliseconds: 180);
  static const Duration sheet = Duration(milliseconds: 220);
  static const Duration reduced = Duration(milliseconds: 100);

  /// Returns [duration] unless the user requested reduced motion, in which
  /// case transitions collapse to 100ms (or zero for press color feedback).
  static Duration motion(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? reduced : duration;

  /// Color transition for pressable surfaces: ≤100ms, instant on reduced motion.
  static Duration pressMotion(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : press;
}

/// Secondary buttons on a translucent card need a different reference color.
class UiCardScope extends InheritedWidget {
  const UiCardScope({super.key, required super.child});

  static bool contains(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<UiCardScope>() != null;

  @override
  bool updateShouldNotify(UiCardScope oldWidget) => false;
}

/// Semantic color helpers built strictly on [AppColors] and [ThemeData].
abstract final class UiColors {
  static AppColors of(BuildContext context) => appColorsOf(context);

  static AppMaterialStyle? materialOf(BuildContext context) =>
      Theme.of(context).extension<AppMaterialStyle>();

  static bool isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

  static Color cardFill(BuildContext context) {
    final style = materialOf(context);
    return style == null || !style.hasBorder ? of(context).surface : style.mist.card;
  }

  static Color cardLine(BuildContext context) =>
      of(context).text.withValues(alpha: isDark(context) ? .18 : .15);

  static Color primaryFill(BuildContext context) =>
      isDark(context) ? of(context).accentFg : of(context).accent;

  static Color primaryText(BuildContext context) =>
      isDark(context) ? AppColors.dark.background : onAccent(context);

  static Color secondaryFill(BuildContext context) {
    final style = materialOf(context);
    return style?.mist.secondaryFill(
          of(context),
          insideCard: style.hasBorder && UiCardScope.contains(context),
          dark: isDark(context),
        ) ??
        of(context).surface;
  }

  static Color secondaryText(BuildContext context, Color fill) =>
      ensureAccentContrast(of(context).accentFg, fill, 4.55);

  /// Foreground on solid [AppColors.accent] fill (white on accent when the
  /// theme's onPrimary meets ≥4.5:1, otherwise the theme's primary text).
  static Color onAccent(BuildContext context) {
    final colors = of(context);
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    return colorContrastRatio(onPrimary, colors.accent) >= 4.5 ? onPrimary : colors.text;
  }

  /// Foreground on solid [AppColors.danger] fill.
  static Color onDanger(BuildContext context) {
    final colors = of(context);
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    return colorContrastRatio(onPrimary, colors.danger) >= 4.5 ? onPrimary : colors.text;
  }

  /// Elevated surface for overlays (dark toast/sheet raises above the page).
  static Color elevatedSurface(BuildContext context) {
    final colors = of(context);
    return isDark(context)
        ? Color.lerp(colors.opaqueSurface, colors.text, 0.06)!
        : colors.opaqueSurface;
  }

  /// Border for elevated overlays.
  static Color elevatedBorder(BuildContext context) {
    final colors = of(context);
    return isDark(context) ? Color.lerp(colors.line, colors.text, 0.10)! : colors.line;
  }

  /// Modal scrim derived from the semantic text color.
  static Color scrim(BuildContext context) =>
      of(context).text.withValues(alpha: isDark(context) ? 0.55 : 0.32);

  /// Pressed tint for a surface, derived from the same surface color.
  static Color pressed(BuildContext context, Color base) {
    final colors = of(context);
    return Color.alphaBlend(
      isDark(context) ? colors.text.withValues(alpha: 0.08) : colors.text.withValues(alpha: 0.05),
      base,
    );
  }

  /// Disabled fill derived from the semantic line token.
  static Color disabledSurface(BuildContext context) => of(context).line.withValues(alpha: 0.45);
}

/// Typography scale from `tokens.json` `font.style`, resolved against the
/// active theme's semantic text tokens.
abstract final class UiTypography {
  static String? get _fontFamily => null;

  static TextStyle h1(BuildContext context) => TextStyle(
    fontFamily: _fontFamily,
    color: UiColors.of(context).text,
    fontSize: 24,
    fontWeight: FontWeight.w800,
    height: 32 / 24,
  );

  static TextStyle h2(BuildContext context) => TextStyle(
    fontFamily: _fontFamily,
    color: UiColors.of(context).text,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 28 / 20,
  );

  static TextStyle title(BuildContext context) => TextStyle(
    fontFamily: _fontFamily,
    color: UiColors.of(context).text,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 22 / 15,
  );

  static TextStyle body(BuildContext context) => TextStyle(
    fontFamily: _fontFamily,
    color: UiColors.of(context).text,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 21 / 14,
  );

  static TextStyle secondary(BuildContext context) => TextStyle(
    fontFamily: _fontFamily,
    color: UiColors.of(context).muted,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 18 / 12,
  );

  static TextStyle label(BuildContext context) => TextStyle(
    fontFamily: _fontFamily,
    color: UiColors.of(context).muted,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 16 / 11,
  );
}
