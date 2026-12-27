// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';

/// Light/dark semantic tokens for Overlay toasts and dialogs
/// (docs/superpowers/specs/2026-12-27-toast-dialog-system-design.md).
@immutable
class AppOverlayColors extends ThemeExtension<AppOverlayColors> {
  const AppOverlayColors({
    required this.toastBg,
    required this.toastText,
    required this.toastIcon,
    required this.toastAction,
    required this.toastBorder,
    required this.alertBg,
    required this.alertBorder,
    required this.alertBar,
    required this.alertText,
    required this.alertMuted,
    required this.alertIcon,
    required this.alertActionBg,
    required this.alertActionText,
    required this.dlgSurface,
    required this.dlgBorder,
    required this.dlgText,
    required this.dlgMuted,
    required this.dlgInputBg,
    required this.dlgCancelBg,
    required this.dlgCancelBorder,
    required this.dlgFocusRing,
    required this.dlgErrorText,
    required this.dlgSumBg,
    required this.scrim,
  });

  final Color toastBg;
  final Color toastText;
  final Color toastIcon;
  final Color toastAction;
  final Color toastBorder;
  final Color alertBg;
  final Color alertBorder;
  final Color alertBar;
  final Color alertText;
  final Color alertMuted;
  final Color alertIcon;
  final Color alertActionBg;
  final Color alertActionText;
  final Color dlgSurface;
  final Color dlgBorder;
  final Color dlgText;
  final Color dlgMuted;
  final Color dlgInputBg;
  final Color dlgCancelBg;
  final Color dlgCancelBorder;
  final Color dlgFocusRing;
  final Color dlgErrorText;
  final Color dlgSumBg;
  final Color scrim;

  static const AppOverlayColors light = AppOverlayColors(
    toastBg: Color(0xFFFFFFFF),
    toastText: Color(0xFF172027),
    toastIcon: Color(0xFF477585),
    toastAction: Color(0xFF477585),
    toastBorder: Color(0xFFE4E9EC),
    alertBg: Color(0xFFFFFFFF),
    alertBorder: Color(0xFFEFD6D2),
    alertBar: Color(0xFFB4483C),
    alertText: Color(0xFF172027),
    alertMuted: Color(0xFF66727A),
    alertIcon: Color(0xFFB4483C),
    alertActionBg: Color(0xFFEDF3F5),
    alertActionText: Color(0xFF477585),
    dlgSurface: Color(0xFFFFFFFF),
    dlgBorder: Color(0x00FFFFFF),
    dlgText: Color(0xFF172027),
    dlgMuted: Color(0xFF66727A),
    dlgInputBg: Color(0xFFFFFFFF),
    dlgCancelBg: Color(0xFFFFFFFF),
    dlgCancelBorder: Color(0xFFCFD9DD),
    dlgFocusRing: Color(0xFF477585),
    dlgErrorText: Color(0xFFB4483C),
    dlgSumBg: Color(0xFFF4F6F7),
    scrim: Color(0x52172027),
  );

  static const AppOverlayColors dark = AppOverlayColors(
    toastBg: Color(0xFF24323B),
    toastText: Color(0xFFECF2F5),
    toastIcon: Color(0xFF8CCBDC),
    toastAction: Color(0xFF8CCBDC),
    toastBorder: Color(0xFF3A4C58),
    alertBg: Color(0xFF24323B),
    alertBorder: Color(0xFF3A4C58),
    alertBar: Color(0xFFD97568),
    alertText: Color(0xFFECF2F5),
    alertMuted: Color(0xFFA5B2BA),
    alertIcon: Color(0xFFF3B7B0),
    alertActionBg: Color(0xFF2F4350),
    alertActionText: Color(0xFF8CCBDC),
    dlgSurface: Color(0xFF1C252B),
    dlgBorder: Color(0xFF2D3A43),
    dlgText: Color(0xFFECF2F5),
    dlgMuted: Color(0xFFA5B2BA),
    dlgInputBg: Color(0xFF141C21),
    dlgCancelBg: Color(0xFF24323B),
    dlgCancelBorder: Color(0xFF33444F),
    dlgFocusRing: Color(0xFF8CCBDC),
    dlgErrorText: Color(0xFFF3B7B0),
    dlgSumBg: Color(0xFF1A2329),
    scrim: Color(0x8C000000),
  );

  static AppOverlayColors of(BuildContext context) {
    final ext = Theme.of(context).extension<AppOverlayColors>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  AppOverlayColors copyWith({
    Color? toastBg,
    Color? toastText,
    Color? toastIcon,
    Color? toastAction,
    Color? toastBorder,
    Color? alertBg,
    Color? alertBorder,
    Color? alertBar,
    Color? alertText,
    Color? alertMuted,
    Color? alertIcon,
    Color? alertActionBg,
    Color? alertActionText,
    Color? dlgSurface,
    Color? dlgBorder,
    Color? dlgText,
    Color? dlgMuted,
    Color? dlgInputBg,
    Color? dlgCancelBg,
    Color? dlgCancelBorder,
    Color? dlgFocusRing,
    Color? dlgErrorText,
    Color? dlgSumBg,
    Color? scrim,
  }) {
    return AppOverlayColors(
      toastBg: toastBg ?? this.toastBg,
      toastText: toastText ?? this.toastText,
      toastIcon: toastIcon ?? this.toastIcon,
      toastAction: toastAction ?? this.toastAction,
      toastBorder: toastBorder ?? this.toastBorder,
      alertBg: alertBg ?? this.alertBg,
      alertBorder: alertBorder ?? this.alertBorder,
      alertBar: alertBar ?? this.alertBar,
      alertText: alertText ?? this.alertText,
      alertMuted: alertMuted ?? this.alertMuted,
      alertIcon: alertIcon ?? this.alertIcon,
      alertActionBg: alertActionBg ?? this.alertActionBg,
      alertActionText: alertActionText ?? this.alertActionText,
      dlgSurface: dlgSurface ?? this.dlgSurface,
      dlgBorder: dlgBorder ?? this.dlgBorder,
      dlgText: dlgText ?? this.dlgText,
      dlgMuted: dlgMuted ?? this.dlgMuted,
      dlgInputBg: dlgInputBg ?? this.dlgInputBg,
      dlgCancelBg: dlgCancelBg ?? this.dlgCancelBg,
      dlgCancelBorder: dlgCancelBorder ?? this.dlgCancelBorder,
      dlgFocusRing: dlgFocusRing ?? this.dlgFocusRing,
      dlgErrorText: dlgErrorText ?? this.dlgErrorText,
      dlgSumBg: dlgSumBg ?? this.dlgSumBg,
      scrim: scrim ?? this.scrim,
    );
  }

  @override
  AppOverlayColors lerp(ThemeExtension<AppOverlayColors>? other, double t) {
    if (other is! AppOverlayColors) return this;
    return AppOverlayColors(
      toastBg: Color.lerp(toastBg, other.toastBg, t)!,
      toastText: Color.lerp(toastText, other.toastText, t)!,
      toastIcon: Color.lerp(toastIcon, other.toastIcon, t)!,
      toastAction: Color.lerp(toastAction, other.toastAction, t)!,
      toastBorder: Color.lerp(toastBorder, other.toastBorder, t)!,
      alertBg: Color.lerp(alertBg, other.alertBg, t)!,
      alertBorder: Color.lerp(alertBorder, other.alertBorder, t)!,
      alertBar: Color.lerp(alertBar, other.alertBar, t)!,
      alertText: Color.lerp(alertText, other.alertText, t)!,
      alertMuted: Color.lerp(alertMuted, other.alertMuted, t)!,
      alertIcon: Color.lerp(alertIcon, other.alertIcon, t)!,
      alertActionBg: Color.lerp(alertActionBg, other.alertActionBg, t)!,
      alertActionText: Color.lerp(alertActionText, other.alertActionText, t)!,
      dlgSurface: Color.lerp(dlgSurface, other.dlgSurface, t)!,
      dlgBorder: Color.lerp(dlgBorder, other.dlgBorder, t)!,
      dlgText: Color.lerp(dlgText, other.dlgText, t)!,
      dlgMuted: Color.lerp(dlgMuted, other.dlgMuted, t)!,
      dlgInputBg: Color.lerp(dlgInputBg, other.dlgInputBg, t)!,
      dlgCancelBg: Color.lerp(dlgCancelBg, other.dlgCancelBg, t)!,
      dlgCancelBorder: Color.lerp(dlgCancelBorder, other.dlgCancelBorder, t)!,
      dlgFocusRing: Color.lerp(dlgFocusRing, other.dlgFocusRing, t)!,
      dlgErrorText: Color.lerp(dlgErrorText, other.dlgErrorText, t)!,
      dlgSumBg: Color.lerp(dlgSumBg, other.dlgSumBg, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
    );
  }
}
