import 'dart:typed_data';
import 'dart:ui' as ui;

// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/player/ui/holographic_charging_ring.dart';

Widget _wrap(Widget child, {bool disableAnimations = false}) {
  return MaterialApp(
    theme: AppTheme.build(brightness: Brightness.dark),
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Scaffold(
        body: RepaintBoundary(
          key: const Key('capture-boundary'),
          child: Center(child: child),
        ),
      ),
    ),
  );
}

HolographicRingPainter _ringPainter(WidgetTester tester) {
  final cp = tester.widget<CustomPaint>(find.byKey(holographicChargingRingPaintKey));
  return cp.painter! as HolographicRingPainter;
}

void main() {
  test('fragment shader holographic_charging_ring.frag compiles', () async {
    final program = await ui.FragmentProgram.fromAsset('shaders/holographic_charging_ring.frag');
    final shader = program.fragmentShader();
    expect(shader, isNotNull);
    shader.dispose();
  });

  testWidgets(
    'forwards optical parameters, isolates RepaintBoundary and renders no charging text',
    (tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        _wrap(
          HolographicChargingRing(
            size: 300,
            progress: 0.78,
            initialTime: 2.5,
            isAnimating: false,
            intensity: 1.4,
            refractionStrength: 1.6,
            dispersionStrength: 1.8,
            iridescenceStrength: 1.3,
            glowStrength: 0.7,
            semanticsLabel: '测试玻璃环',
            onTap: () => tapped++,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      final p = _ringPainter(tester);
      expect(p.refractionStrength, 1.6);
      expect(p.dispersionStrength, 1.8);
      expect(p.iridescenceStrength, 1.3);
      expect(p.glowStrength, 0.7);
      expect(p.progress, 0.78);
      expect(p.time, 2.5);

      // Only one CustomPaint (the GLSL ring itself): no text overlay layers at all.
      final innerPaints = find.descendant(
        of: find.byKey(holographicChargingRingKey),
        matching: find.byType(CustomPaint),
      );
      expect(innerPaints, findsOneWidget);
      // RepaintBoundary isolates the ring raster layer from page layers.
      final boundaryCount = find
          .ancestor(
            of: find.byKey(holographicChargingRingPaintKey),
            matching: find.byType(RepaintBoundary),
          )
          .evaluate()
          .length;
      expect(boundaryCount, greaterThanOrEqualTo(1));

      await tester.tap(find.byKey(holographicChargingRingKey));
      expect(tapped, 1);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 20));
    },
  );

  testWidgets('targetFrameRate throttles repaints while virtual time advances smoothly', (
    tester,
  ) async {
    Future<int> countPaintsForRate(double fps) async {
      await tester.pumpWidget(
        _wrap(
          HolographicChargingRing(
            key: ValueKey('fps-$fps'),
            size: 260,
            isAnimating: true,
            targetFrameRate: fps,
          ),
        ),
      );
      // Let initial entrance transition (650ms) finish before counting steady state.
      for (var i = 0; i < 50; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final before = _ringPainter(tester).paintedFrameCount;
      // 60 vsync steps * 16ms = 0.96s simulated time.
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      return _ringPainter(tester).paintedFrameCount - before;
    }

    final paints30 = await countPaintsForRate(30);
    final paints60 = await countPaintsForRate(60);
    // 30fps cap should paint ~29 frames per ~0.96s (well below 58 uncapped frames).
    expect(paints30, inInclusiveRange(22, 36), reason: '30fps budget must throttle repaints');
    expect(paints60, inInclusiveRange(50, 65), reason: '60fps budget allows vsync-rate paints');
    expect(paints30, lessThan(paints60 * 0.7));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 20));
  });

  testWidgets('advances time while animating and freezes (not resets) when paused', (tester) async {
    Widget buildRing(bool animating) => _wrap(
      HolographicChargingRing(
        size: 280,
        initialTime: 1.0,
        isAnimating: animating,
        endBehavior: HolographicEndBehavior.freeze,
      ),
    );

    await tester.pumpWidget(buildRing(true));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final runningTime = _ringPainter(tester).time;
    expect(runningTime, greaterThan(1.1));

    await tester.pumpWidget(buildRing(false));
    await tester.pump(const Duration(milliseconds: 60));
    final frozenTime = _ringPainter(tester).time;
    expect(frozenTime, greaterThan(1.1));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(_ringPainter(tester).time, closeTo(frozenTime, 1e-6));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 20));
  });

  testWidgets('reduced motion keeps optical ring static and lifecycle pause stops clock', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const HolographicChargingRing(size: 280, isAnimating: true), disableAnimations: true),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final t0 = _ringPainter(tester).time;
    await tester.pump(const Duration(milliseconds: 300));
    expect(_ringPainter(tester).time, closeTo(t0, 1e-6));

    await tester.pumpWidget(_wrap(const HolographicChargingRing(size: 280, isAnimating: true)));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    try {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(milliseconds: 50));
      final pausedT = _ringPainter(tester).time;
      await tester.pump(const Duration(milliseconds: 300));
      expect(_ringPainter(tester).time, closeTo(pausedT, 1e-6));
    } finally {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('shader initializes and renders non-empty pixels on canvas', (tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(
        _wrap(
          HolographicChargingRing(
            size: 300,
            initialTime: 1.4,
            isAnimating: false,
            semanticsLabel: '测试',
          ),
        ),
      );
      for (var i = 0; i < 80; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 80));
        await tester.pump(const Duration(milliseconds: 30));
        if (_ringPainter(tester).isUsingShader) break;
      }
    });
    await tester.pump(const Duration(milliseconds: 100));
    final p = _ringPainter(tester);
    expect(p.shaderLoadFailed, isFalse, reason: 'GLSL shader must compile, not fall back');
    expect(p.isUsingShader, isTrue);

    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const Key('capture-boundary')),
    );
    final imageOrNull = await tester.runAsync<ui.Image>(() => boundary.toImage(pixelRatio: 1.0));
    expect(imageOrNull, isNotNull);
    final image = imageOrNull!;
    final byteData = await tester.runAsync<ByteData?>(
      () => image.toByteData(format: ui.ImageByteFormat.png),
    );
    final png = byteData!;
    expect(png.lengthInBytes, greaterThan(1000));
    image.dispose();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 20));
  });
}
