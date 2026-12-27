// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/player/ui/vinyl_turntable.dart';
import 'package:minusic/l10n/app_localizations.dart';

Widget wrapTurntable(Widget child, {bool disableAnimations = false}) => MaterialApp(
  theme: AppTheme.light,
  locale: const Locale('zh'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('240dp turntable renders default label and rotates only while playing', (
    tester,
  ) async {
    await tester.pumpWidget(wrapTurntable(const VinylTurntable(playing: true)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getSize(find.byKey(vinylTurntableKey)), const Size(240, 240));
    expect(find.text('MINUSIC'), findsOneWidget);
    expect(find.text('33⅓ RPM · SIDE A'), findsOneWidget);

    final rotBefore = _angle(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(_angle(tester), isNot(closeTo(rotBefore, 0.0001)));

    await tester.pumpWidget(wrapTurntable(const VinylTurntable(playing: false)));
    await tester.pump();
    final pausedA = _angle(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(_angle(tester), closeTo(pausedA, 0.00001));

    await tester.pumpWidget(wrapTurntable(const VinylTurntable(playing: true)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(_angle(tester), isNot(closeTo(pausedA, 0.0001)));
  });

  testWidgets('reduced motion never rotates rotor', (tester) async {
    await tester.pumpWidget(
      wrapTurntable(const VinylTurntable(playing: true), disableAnimations: true),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final a = _angle(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(_angle(tester), closeTo(a, 0.00001));
  });

  testWidgets('tonearm target angle is +10 playing and -12 paused', (tester) async {
    await tester.pumpWidget(wrapTurntable(const VinylTurntable(playing: true)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    TweenAnimationBuilder<double> arm() =>
        tester.widget<TweenAnimationBuilder<double>>(find.byKey(vinylTonearmKey));
    expect(arm().tween.end, closeTo(10.0, 0.01));
    await tester.pumpWidget(wrapTurntable(const VinylTurntable(playing: false)));
    await tester.pump(const Duration(milliseconds: 400));
    expect(arm().tween.end, closeTo(-12.0, 0.01));
  });
}

double _angle(WidgetTester tester) {
  final m = tester.widget<Transform>(find.byKey(vinylRotorKey)).transform;
  return m.storage[1];
}
