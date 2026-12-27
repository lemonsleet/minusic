import 'dart:math' as math;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_overlay_colors.dart';
import 'package:minusic/core/theme/app_theme.dart';

double _lin(double v) => v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
double _lum(Color c) => 0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b);
double contrast(Color a, Color b) {
  final la = _lum(a), lb = _lum(b);
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('exact tokens and lerp', () {
    expect(AppOverlayColors.light.toastBg, const Color(0xFFFFFFFF));
    expect(AppOverlayColors.light.toastText, const Color(0xFF172027));
    expect(AppOverlayColors.light.toastIcon, const Color(0xFF477585));
    expect(AppOverlayColors.dark.toastBg, const Color(0xFF24323B));
    expect(AppOverlayColors.dark.toastText, const Color(0xFFECF2F5));
    expect(AppOverlayColors.dark.toastIcon, const Color(0xFF8CCBDC));
    expect(AppOverlayColors.dark.alertBar, const Color(0xFFD97568));
    expect(AppOverlayColors.dark.alertIcon, const Color(0xFFF3B7B0));
    expect(AppOverlayColors.dark.alertActionBg, const Color(0xFF2F4350));
    expect(AppOverlayColors.dark.dlgSurface, const Color(0xFF1C252B));
    expect(AppOverlayColors.dark.dlgInputBg, const Color(0xFF141C21));
    expect(AppOverlayColors.dark.dlgSumBg, const Color(0xFF1A2329));
    expect(AppOverlayColors.dark.dlgFocusRing, const Color(0xFF8CCBDC));
    expect(AppOverlayColors.dark.dlgErrorText, const Color(0xFFF3B7B0));
    expect(AppOverlayColors.light.scrim, const Color(0x52172027));
    expect(AppOverlayColors.dark.scrim, const Color(0x8C000000));
    expect(AppOverlayColors.light.dlgErrorText, const Color(0xFFB4483C));
    expect(AppTheme.light.extension<AppOverlayColors>(), AppOverlayColors.light);
    expect(
      AppTheme.build(brightness: Brightness.dark).extension<AppOverlayColors>(),
      AppOverlayColors.dark,
    );
    expect(AppOverlayColors.light.lerp(AppOverlayColors.dark, 0.5), isNotNull);
  });

  test('contrast pairs >= 4.5', () {
    const l = AppOverlayColors.light, d = AppOverlayColors.dark;
    for (final r in [
      contrast(l.toastText, l.toastBg),
      contrast(l.toastAction, l.toastBg),
      contrast(l.alertIcon, l.alertBg),
      contrast(l.dlgErrorText, l.dlgSurface),
      contrast(d.toastText, d.toastBg),
      contrast(d.toastAction, d.toastBg),
      contrast(d.alertText, d.alertBg),
      contrast(d.alertMuted, d.alertBg),
      contrast(d.alertActionText, d.alertActionBg),
      contrast(d.alertIcon, d.alertBg),
      contrast(d.dlgText, d.dlgSurface),
      contrast(d.dlgMuted, d.dlgSurface),
      contrast(d.dlgErrorText, d.dlgSurface),
      contrast(Colors.white, const Color(0xFF477585)),
      contrast(Colors.white, const Color(0xFFB4483C)),
    ]) {
      expect(r, greaterThanOrEqualTo(4.5));
    }
  });

  testWidgets('of() falls back by brightness when extension unregistered', (tester) async {
    late AppOverlayColors lightVal, darkVal;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: Brightness.light),
        home: Builder(
          builder: (context) {
            lightVal = AppOverlayColors.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: Brightness.dark),
        home: Builder(
          builder: (context) {
            darkVal = AppOverlayColors.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(lightVal.toastBg, AppOverlayColors.light.toastBg);
    expect(lightVal.dlgSurface, AppOverlayColors.light.dlgSurface);
    await tester.pumpAndSettle();
    expect(darkVal.toastBg, AppOverlayColors.dark.toastBg);
    expect(darkVal.dlgSurface, AppOverlayColors.dark.dlgSurface);
  });
}
