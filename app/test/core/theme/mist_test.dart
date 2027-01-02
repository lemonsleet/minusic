import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/router/page_transitions.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/core/theme/mist_background.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';
import 'package:minusic/shared/widgets/app_surface_card.dart';
import 'package:minusic/shared/widgets/bottom_clearance.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/surfaces.dart';
import 'package:minusic/ui/tokens.dart';

void main() {
  test('seven palettes keep the review tones, button separation and text contrast', () {
    for (final brightness in Brightness.values) {
      final dark = brightness == Brightness.dark;
      final tops = <int>{};
      for (final choice in AccentChoice.values.where((c) => c.palette != null)) {
        final theme = AppTheme.build(brightness: brightness, palette: choice.palette);
        final mist = theme.extension<AppMaterialStyle>()!.mist;
        final colors = theme.extension<AppColors>()!;
        tops.add(mist.top.toARGB32());
        expect(mist.primary.a, dark ? .28 : .42);
        expect(mist.haze.a, dark ? .24 : .38);
        expect(mist.card, Colors.white.withValues(alpha: dark ? .05 : .62));
        for (final inside in [false, true]) {
          final fill = mist.secondaryFill(colors, insideCard: inside, dark: dark);
          for (final base in [
            mist.top,
            mist.bottom,
            mist.strong,
            Color.alphaBlend(mist.haze, mist.bottom),
          ]) {
            final bg = inside ? Color.alphaBlend(mist.card, base) : base;
            final label = '${choice.name} $brightness card=$inside';
            expect(colorContrastRatio(fill, bg), greaterThanOrEqualTo(1.30), reason: label);
            for (final text in [colors.text, colors.accentFg, colors.muted]) {
              expect(colorContrastRatio(text, bg), greaterThanOrEqualTo(4.5), reason: label);
            }
          }
        }
      }
      expect(tops, hasLength(7));
    }
  });

  testWidgets('both card components give secondary buttons a card-specific fill', (tester) async {
    UiButton secondary(String label) =>
        UiButton(label: label, variant: UiButtonVariant.secondary, onPressed: () {});
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(brightness: brightness, palette: AccentChoice.qingyu.palette),
          home: PageBackdrop(
            child: Column(
              children: [
                UiButton(label: 'Play', onPressed: () {}),
                secondary('Page'),
                UiCard(child: secondary('Card')),
                AppSurfaceCard(child: secondary('Shared')),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Color fill(String label) {
        final button = tester.widget<AnimatedContainer>(
          find.ancestor(of: find.text(label), matching: find.byType(AnimatedContainer)).first,
        );
        return (button.decoration! as ShapeDecoration).color!;
      }

      expect(fill('Page'), isNot(fill('Card')));
      expect(fill('Card'), fill('Shared'));
      for (final label in ['Play', 'Page', 'Card', 'Shared']) {
        final ink = tester.widget<Text>(find.text(label)).style!.color!;
        expect(colorContrastRatio(ink, fill(label)), greaterThanOrEqualTo(4.5));
      }
      final context = tester.element(find.text('Card'));
      expect(UiColors.cardFill(context).a, brightness == Brightness.dark ? .05 : .62);
    }
  });

  testWidgets('veil leaves tracks visible, matches page glows and ignores taps', (tester) async {
    const key = ValueKey('screen');
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(viewPadding: EdgeInsets.only(bottom: 20)),
          child: Center(
            child: SizedBox(
              width: 320,
              height: 560,
              child: RepaintBoundary(
                key: key,
                child: PageBackdrop(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      GestureDetector(
                        onTap: () => taps++,
                        child: const ColoredBox(color: Colors.black),
                      ),
                      const TabBarVeil(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final context = tester.element(find.byKey(key));
    expect(tabContentInset(context), 170);
    final rect = tester.getRect(find.byKey(key));
    await tester.tapAt(rect.bottomCenter - const Offset(0, 50));
    expect(taps, 1);
    final mist = Theme.of(context).extension<AppMaterialStyle>()!.mist;
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final pixels = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      int red(int x, int y) => pixels.getUint8((y * 320 + x) * 4);
      expect(red(0, 399), 0);
      // Safe-area bottom at y=540. A black song row reveals the overlay strength.
      expect(red(0, 426), 0);
      expect(red(0, 453), closeTo(10, 2));
      expect(red(0, 478), closeTo(40, 3));
      for (final x in [0, 319]) {
        for (var y = 428; y < 560; y++) {
          expect(red(x, y), lessThanOrEqualTo(82), reason: 'veil at ($x, $y)');
        }
      }
      expect(red(0, 559), closeTo(Color.alphaBlend(mist.haze, mist.bottom).r * 82, 2));
      expect(red(319, 559), closeTo(mist.bottom.r * 82, 2));
      image.dispose();
    });
  });
}
