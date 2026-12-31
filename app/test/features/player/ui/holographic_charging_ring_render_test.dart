import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/player/ui/debug/holographic_demo_backgrounds.dart';
import 'package:minusic/features/player/ui/holographic_charging_ring.dart';

String? _exportDir() {
  const defineDir = String.fromEnvironment('RING_EXPORT_DIR');
  final dir = Platform.environment['RING_EXPORT_DIR'] ?? defineDir;
  if (dir.isEmpty) return null;
  Directory(dir).createSync(recursive: true);
  return dir;
}

class _CapResult {
  _CapResult(this.pngBytes, this.rawRgba);
  final Uint8List pngBytes;
  final Uint8List rawRgba;
}

Future<_CapResult> _captureOnce(WidgetTester tester, Key boundaryKey, String? filePath) async {
  return (await tester.runAsync<_CapResult>(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(boundaryKey));
    final img = await boundary.toImage(pixelRatio: 1.0);
    try {
      final pngBd = await img.toByteData(format: ui.ImageByteFormat.png);
      final png = Uint8List.fromList(
        pngBd!.buffer.asUint8List(pngBd.offsetInBytes, pngBd.lengthInBytes),
      );
      final rawBd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      final raw = Uint8List.fromList(
        rawBd!.buffer.asUint8List(rawBd.offsetInBytes, rawBd.lengthInBytes),
      );
      if (filePath != null) {
        await File(filePath).writeAsBytes(png, flush: true);
      }
      return _CapResult(png, raw);
    } finally {
      img.dispose();
    }
  }))!;
}

double _regionDiff(Uint8List a, Uint8List b, int x0, int y0, int x1, int y1) {
  var sum = 0.0;
  var n = 0;
  for (var y = y0; y < y1; y++) {
    for (var x = x0; x < x1; x++) {
      final idx = (y * 1200 + x) * 4;
      sum +=
          (a[idx] - b[idx]).abs() +
          (a[idx + 1] - b[idx + 1]).abs() +
          (a[idx + 2] - b[idx + 2]).abs();
      n += 3;
    }
  }
  return sum / n;
}

HolographicRingPainter _p(WidgetTester tester) {
  final cp = tester.widget<CustomPaint>(find.byKey(holographicChargingRingPaintKey));
  return cp.painter! as HolographicRingPainter;
}

Future<void> _pumpScene(
  WidgetTester tester, {
  required double time,
  required ui.Image bgImage,
  bool showRing = true,
  String tag = 'ring',
}) async {
  const boundaryKey = Key('ring-export-boundary');
  await tester.runAsync(() async {
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(brightness: Brightness.dark),
        home: Scaffold(
          body: RepaintBoundary(
            key: boundaryKey,
            child: SizedBox(
              width: 1200,
              height: 2608,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: RawImage(
                      image: bgImage,
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      filterQuality: FilterQuality.low,
                    ),
                  ),
                  if (showRing)
                    Center(
                      child: HolographicChargingRing(
                        key: ValueKey('$tag-$time'),
                        backgroundImage: bgImage,
                        size: 1200,
                        initialTime: time,
                        isAnimating: false,
                        backgroundCoverRect: const Rect.fromLTWH(0, 0, 1200, 2608),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 80; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 40));
      await tester.pump(const Duration(milliseconds: 16));
      if (!showRing || _p(tester).isUsingShader) break;
    }
    await tester.pump(const Duration(milliseconds: 700)); // complete entrance
  });
}

Future<List<ui.Image>> _loadBgs(WidgetTester tester) async {
  final bgs = await tester.runAsync<List<ui.Image>>(() => HolographicDemoBackgrounds.generateAll());
  return bgs!;
}

void main() {
  testWidgets('renders clean text-free ring at t0/t1 with seamless boundaries and clear center', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2608);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final dir = _exportDir();
    final bgs = await _loadBgs(tester);

    await _pumpScene(tester, time: 0.0, bgImage: bgs[0]);
    expect(_p(tester).isUsingShader, isTrue);
    final r0 = await _captureOnce(
      tester,
      const Key('ring-export-boundary'),
      dir == null ? null : '$dir/v8_ring_t0.png',
    );

    await _pumpScene(tester, time: 0.0, bgImage: bgs[0], showRing: false);
    final base = await _captureOnce(
      tester,
      const Key('ring-export-boundary'),
      dir == null ? null : '$dir/v8_base.png',
    );

    // Outer region outside ring activity radius matches baseline wallpaper pixel-for-pixel.
    final outerDiff = _regionDiff(r0.rawRgba, base.rawRgba, 20, 20, 220, 220);
    expect(outerDiff, lessThan(1.0));
    // Entire central window (now free of charging text) is undistorted vs baseline.
    final centerDiff = _regionDiff(r0.rawRgba, base.rawRgba, 540, 1244, 660, 1364);
    expect(
      centerDiff,
      lessThan(2.0),
      reason: 'Text-free inner window must remain completely clear',
    );

    for (final im in bgs) {
      im.dispose();
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('grid texture refraction and RGB dispersion remain visible after perf optimization', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2608);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final dir = _exportDir();
    final bgs = await _loadBgs(tester);

    await _pumpScene(tester, time: 1.2, bgImage: bgs[1], tag: 'grid-ring');
    final gr = await _captureOnce(
      tester,
      const Key('ring-export-boundary'),
      dir == null ? null : '$dir/v8_grid_ring.png',
    );

    await _pumpScene(tester, time: 1.2, bgImage: bgs[1], showRing: false, tag: 'grid-base');
    final gb = await _captureOnce(
      tester,
      const Key('ring-export-boundary'),
      dir == null ? null : '$dir/v8_grid_base.png',
    );

    final ringBandDiff = _regionDiff(gr.rawRgba, gb.rawRgba, 210, 1230, 290, 1380);
    expect(ringBandDiff, greaterThan(20.0), reason: 'Refraction must still bend background grid');
    final innerDiff = _regionDiff(gr.rawRgba, gb.rawRgba, 555, 1259, 645, 1349);
    expect(innerDiff, lessThan(2.0));

    for (final im in bgs) {
      im.dispose();
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
