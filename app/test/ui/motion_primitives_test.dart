import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/router/page_transitions.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/scroll_behavior.dart';
import 'package:minusic/ui/springs.dart';

import 'helpers.dart';

double _ratio(SpringDescription spring) =>
    spring.damping / (2 * math.sqrt(spring.mass * spring.stiffness));

/// Flutter's damping ratio maps to bounce as `1 - ratio`.
double _bounce(SpringDescription spring) => 1 - _ratio(spring);

void main() {
  group('AppSprings', () {
    test('settle is critically damped and converges quickly', () {
      expect(_ratio(AppSprings.settle), closeTo(1.0, 1e-6));
      final simulation = AppSprings.settleSimulation(from: 0, to: 1, velocity: 6);
      expect(simulation.isDone(0.5), isTrue);
      expect(simulation.x(0.5), closeTo(1.0, 0.01));
      expect(simulation.x(0), closeTo(0.0, 1e-9));
    });

    test('press and slider springs carry bounded bounce', () {
      expect(_bounce(AppSprings.press), greaterThanOrEqualTo(0.2));
      expect(_bounce(AppSprings.press), lessThanOrEqualTo(0.45));
      expect(_bounce(AppSprings.slider), closeTo(0.15, 0.01));
    });

    test('velocity is clamped for non-finite and excessive input', () {
      expect(AppSprings.clampVelocity(double.infinity), 0);
      expect(AppSprings.clampVelocity(double.nan), 0);
      expect(AppSprings.clampVelocity(99), 6);
      expect(AppSprings.clampVelocity(-99, max: 4), -4);
      expect(AppSprings.clampVelocity(2.5), 2.5);
    });
  });

  group('AppScrollBehavior', () {
    testWidgets('switches bouncing/stretching to clamping under reduced motion', (tester) async {
      const behavior = AppScrollBehavior();
      late BuildContext captured;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              captured = context;
              return const SizedBox();
            },
          ),
        ),
      );
      final normal = behavior.getScrollPhysics(captured);
      expect(normal, isA<BouncingScrollPhysics>());
      expect(normal.parent, isA<AlwaysScrollableScrollPhysics>());
      expect(
        behavior.buildOverscrollIndicator(
          captured,
          const SizedBox(),
          const ScrollableDetails(direction: AxisDirection.down),
        ),
        isA<StretchingOverscrollIndicator>(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Builder(
              builder: (context) {
                captured = context;
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      final reduced = behavior.getScrollPhysics(captured);
      expect(reduced, isA<ClampingScrollPhysics>());
      expect(reduced.parent, isA<AlwaysScrollableScrollPhysics>());
    });

    test('exempt clamping behavior always clamps', () {
      const behavior = AppClampingScrollBehavior();
      final physics = behavior.getScrollPhysics(_FakeContext());
      expect(physics, isA<ClampingScrollPhysics>());
      expect(physics.parent, isA<AlwaysScrollableScrollPhysics>());
    });
  });

  group('Top overscroll bounce', () {
    testWidgets('list pulls past the top and settles back without touching the title', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          scrollBehavior: const AppScrollBehavior(),
          home: Scaffold(
            body: Column(
              children: [
                const Text('Title'),
                Expanded(child: ListView(children: const [SizedBox(height: 1200)])),
              ],
            ),
          ),
        ),
      );
      final gesture = await tester.startGesture(tester.getCenter(find.byType(ListView)));
      await gesture.moveBy(const Offset(0, 90));
      await tester.pump();
      final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
      expect(scrollable.position.pixels, lessThan(0));
      expect(find.ancestor(of: find.text('Title'), matching: find.byType(Transform)), findsNothing);
      expect(find.ancestor(of: find.text('Title'), matching: find.byType(Opacity)), findsNothing);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(scrollable.position.pixels, closeTo(0, 0.01));
    });
  });

  group('Layered page transition', () {
    test('uses the contract durations and curve', () {
      expect(layeredEnterDuration, const Duration(milliseconds: 280));
      expect(layeredExitDuration, const Duration(milliseconds: 240));
      expect(layeredUnderlayDuration, const Duration(milliseconds: 220));
      expect(layeredCurve.transform(0), 0);
      expect(layeredCurve.transform(1), 1);
    });

    testWidgets('incoming slides from the right and underlay shifts, scales and dims', (
      tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(size: Size(400, 800)),
            child: Builder(
              builder: (context) => buildLayeredTransition(
                context,
                const AlwaysStoppedAnimation<double>(0.3),
                const AlwaysStoppedAnimation<double>(0.5),
                const Text('Page'),
              ),
            ),
          ),
        ),
      );
      final transforms = tester.widgetList<Transform>(find.byType(Transform)).toList();
      final translations = transforms.map((t) => t.transform.getTranslation().x).toList();
      expect(translations.any((x) => x > 50), isTrue);
      expect(translations.any((x) => x < -1), isTrue);

      final underlayT = layeredCurve.transform(0.5 / (220 / 280));
      final scales = transforms.map((t) => t.transform.storage[0]).toList();
      expect(scales.any((s) => (s - (1 - 0.02 * underlayT)).abs() < 1e-4), isTrue);

      final scrims = tester.widgetList<ColoredBox>(find.byType(ColoredBox)).toList();
      expect(scrims, isNotEmpty);
      expect(scrims.first.color.a, closeTo(0.12 * underlayT, 1e-3));
    });

    testWidgets('reduced motion replaces content directly', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(size: Size(400, 800), disableAnimations: true),
            child: Builder(
              builder: (context) => buildLayeredTransition(
                context,
                const AlwaysStoppedAnimation<double>(0.5),
                const AlwaysStoppedAnimation<double>(0.5),
                const Text('Page'),
              ),
            ),
          ),
        ),
      );
      expect(find.text('Page'), findsOneWidget);
      expect(find.byType(Transform), findsNothing);
      expect(find.byType(ColoredBox), findsNothing);
    });

    testWidgets('incoming route stays opaque over the previous page while sliding', (tester) async {
      final navKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          navigatorKey: navKey,
          home: const Scaffold(body: Center(child: Text('Old'))),
        ),
      );
      navKey.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => const Center(child: Text('New'))),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      final backdrop = find.ancestor(of: find.text('New'), matching: find.byType(PageBackdrop));
      expect(backdrop, findsOneWidget);
      final box = tester.widget<DecoratedBox>(
        find.descendant(of: backdrop, matching: find.byType(DecoratedBox)).first,
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, isNotNull);
      expect(decoration.color!.a, 1.0);
      await tester.pumpAndSettle();
    });

    testWidgets('PageBackdrop paints the glass gradient', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(brightness: Brightness.light, material: AppMaterial.glass),
          home: const PageBackdrop(child: Text('Page')),
        ),
      );
      final box = tester.widget<DecoratedBox>(
        find.descendant(of: find.byType(PageBackdrop), matching: find.byType(DecoratedBox)).first,
      );
      expect((box.decoration as BoxDecoration).gradient, isNotNull);
    });
  });

  group('Press scale', () {
    testWidgets('card press scales down and springs back on release', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          UiPressable(
            pressScale: 0.97,
            onTap: () {},
            builder: (context, pressed) =>
                const SizedBox(width: 120, height: 80, child: ColoredBox(color: Colors.white)),
          ),
        ),
      );
      final gesture = await tester.startGesture(tester.getCenter(find.byType(UiPressable)));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 120));
      double scale() => tester
          .widget<Transform>(
            find.descendant(of: find.byType(UiPressable), matching: find.byType(Transform)),
          )
          .transform
          .storage[0];
      expect(scale(), closeTo(0.97, 0.001));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(scale(), closeTo(1.0, 0.002));
    });

    testWidgets('reduced motion skips press scale', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: UiPressable(
              pressScale: 0.97,
              onTap: () {},
              builder: (context, pressed) => const SizedBox(width: 120, height: 80),
            ),
          ),
        ),
      );
      final gesture = await tester.startGesture(tester.getCenter(find.byType(UiPressable)));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        find.descendant(of: find.byType(UiPressable), matching: find.byType(Transform)),
        findsNothing,
      );
      await gesture.up();
    });
  });
}

class _FakeContext extends Fake implements BuildContext {
  @override
  T? dependOnInheritedWidgetOfExactType<T extends InheritedWidget>({Object? aspect}) => null;
}
