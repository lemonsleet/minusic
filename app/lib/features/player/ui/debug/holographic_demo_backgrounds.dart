import 'dart:math' as math;
import 'dart:ui' as ui;

// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';

/// Deterministic high-detail test wallpapers for verifying ring refraction optics.
/// Drawn once into ui.Image textures (no asset files, no permissions needed).
class HolographicDemoBackgrounds {
  static const labels = <String>['发丝/织物壁纸', '网格标尺纹理', '花卉色块纹理', '极光低细节', '无纹理兜底'];

  static Future<List<ui.Image>> generateAll() async {
    return [
      await _render(1200, 2400, _drawPortraitLike),
      await _render(1200, 2400, _drawGridRuler),
      await _render(1200, 2400, _drawBotanical),
      await _render(1200, 2400, _drawAurora),
    ];
  }

  static Future<ui.Image> _render(int w, int h, void Function(Canvas, Size) draw) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(w / 1200, h / 2400);
    draw(canvas, const Size(1200, 2400));
    return recorder.endRecording().toImage(w, h);
  }

  /// Wallpaper whose warm amber cluster (top-left/top), dark hair masses and cool grey
  /// right side roughly echo the measured reference color layout so screenshots are
  /// comparable both optically and chromatically.
  static void _drawPortraitLike(Canvas canvas, Size size) {
    final full = Offset.zero & size;
    canvas.drawRect(
      full,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 0),
          Offset(size.width, size.height),
          const [Color(0xFF6E7B62), Color(0xFF8E8A7E), Color(0xFF4E5255), Color(0xFF2E2A22)],
          const [0.0, 0.35, 0.65, 1.0],
        ),
    );

    // Cool grey-blue fabric / mist on right side.
    canvas.drawCircle(
      const Offset(1030, 1180),
      620,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(1030, 1180),
          620,
          const [Color(0x88AFC6D8), Color(0x00000000)],
          const [0.0, 1.0],
        ),
    );

    // Warm amber / ochre foliage cluster at upper-left diagonal (theta ~218-245deg).
    final rnd = math.Random(20261230);
    final leafColors = [
      const Color(0xFF9B7B48),
      const Color(0xFF866538),
      const Color(0xFFAF8C52),
      const Color(0xFF785A32),
      const Color(0xFFB69860),
    ];
    for (var i = 0; i < 380; i++) {
      final cx = 40 + rnd.nextDouble() * 420;
      final cy = 420 + rnd.nextDouble() * 560;
      final rx = 18 + rnd.nextDouble() * 54;
      final ry = 10 + rnd.nextDouble() * 28;
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(rnd.nextDouble() * math.pi);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
        Paint()..color = leafColors[rnd.nextInt(leafColors.length)].withValues(alpha: 0.88),
      );
      canvas.drawLine(
        Offset(-rx, 0),
        Offset(rx, 0),
        Paint()
          ..color = const Color(0x553E2810)
          ..strokeWidth = 1.6,
      );
      canvas.restore();
    }

    // Bright warm highlight patch at left (theta ~160-190deg).
    canvas.drawCircle(
      const Offset(240, 1270),
      210,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(240, 1270),
          210,
          const [Color(0xFFE4DCCB), Color(0x887A6B52), Color(0x00000000)],
          const [0.0, 0.45, 1.0],
        ),
    );

    // Dark hair masses at bottom (theta ~97deg) and top-center (theta ~265deg),
    // matching measured dark reference regions behind those ring sectors.
    canvas.drawOval(
      const Rect.fromLTWH(290, 1440, 620, 860),
      Paint()..color = const Color(0xFF191815),
    );
    canvas.drawOval(
      const Rect.fromLTWH(495, 360, 205, 660),
      Paint()..color = const Color(0xFF1B1915),
    );

    // Thousands of fine curved hair strands -> high-frequency detail for refraction.
    final strandColors = [
      const Color(0xFF2A241D),
      const Color(0xFF3E3529),
      const Color(0xFF5C4D3A),
      const Color(0xFF80705B),
      const Color(0xFF14110E),
    ];
    for (var i = 0; i < 2200; i++) {
      final baseX = 120 + rnd.nextDouble() * 960;
      final baseY = rnd.nextBool() ? 1430 + rnd.nextDouble() * 140 : 60 + rnd.nextDouble() * 420;
      final len = 180 + rnd.nextDouble() * 380;
      final sway = (rnd.nextDouble() - 0.5) * 160;
      final dir = rnd.nextBool() ? 1.0 : -1.0;
      final path = Path()
        ..moveTo(baseX, baseY)
        ..cubicTo(
          baseX + sway * 0.3,
          baseY + len * 0.33 * dir,
          baseX + sway,
          baseY + len * 0.66 * dir,
          baseX + sway * 1.4,
          baseY + len * dir,
        );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8 + rnd.nextDouble() * 1.8
          ..color = strandColors[rnd.nextInt(strandColors.length)].withValues(alpha: 0.55),
      );
    }

    // Fine woven fabric texture on mid-left/right so fine refraction is clearly visible.
    final weave = Paint()
      ..strokeWidth = 1.2
      ..color = const Color(0x22555666);
    for (var x = 0.0; x < size.width; x += 7) {
      canvas.drawLine(Offset(x, 600), Offset(x, 1500), weave);
    }
    for (var y = 600.0; y < 1500; y += 7) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), weave);
    }
  }

  static void _drawGridRuler(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF101826));
    final minor = Paint()
      ..strokeWidth = 1.2
      ..color = const Color(0xAA3D648C);
    final major = Paint()
      ..strokeWidth = 3.0
      ..color = const Color(0xEEB8DCFF);
    for (var x = 0.0; x <= size.width; x += 30) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), (x % 150 == 0) ? major : minor);
    }
    for (var y = 0.0; y <= size.height; y += 30) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), (y % 150 == 0) ? major : minor);
    }
    // Diagonal magenta / amber / cyan bars for chromatic separation readout.
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (var i = -12; i < 30; i++) {
      final x = i * 90.0;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + 1200, size.height),
        Paint()
          ..strokeWidth = 10
          ..color = (i % 3 == 0)
              ? const Color(0xCCFF5D73)
              : ((i % 3 == 1) ? const Color(0xCCFFC857) : const Color(0xCC47E6FF)),
      );
    }
    canvas.restore();
    for (var y = 180.0; y < size.height; y += 210) {
      final tp = TextPainter(
        text: TextSpan(
          text: 'OPTICS ${(y ~/ 30).toString().padLeft(4, '0')} 0123456789',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 34,
            fontWeight: FontWeight.w700,
            letterSpacing: 2,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(60, y));
    }
  }

  static void _drawBotanical(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(size.width, size.height),
          const [Color(0xFF162E3D), Color(0xFF3B2449), Color(0xFF1A3A33)],
          const [0.0, 0.5, 1.0],
        ),
    );
    final rnd = math.Random(77);
    final palette = [
      const Color(0xFFE95B7C),
      const Color(0xFFF4B13E),
      const Color(0xFF3EC6B8),
      const Color(0xFF587EF0),
      const Color(0xFFD56CE0),
    ];
    for (var f = 0; f < 26; f++) {
      final cx = rnd.nextDouble() * size.width;
      final cy = rnd.nextDouble() * size.height;
      final col = palette[f % palette.length];
      for (var p = 0; p < 9; p++) {
        canvas.save();
        canvas.translate(cx, cy);
        canvas.rotate(p * math.pi * 2 / 9 + f);
        final path = Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(90, -65, 210, 0)
          ..quadraticBezierTo(90, 65, 0, 0)
          ..close();
        canvas.drawPath(path, Paint()..color = col.withValues(alpha: 0.88));
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..color = Colors.white.withValues(alpha: 0.55),
        );
        for (var v = 20.0; v < 190; v += 22) {
          canvas.drawLine(
            Offset(v, 0),
            Offset(v + 25, -18),
            Paint()
              ..strokeWidth = 1.5
              ..color = Colors.white54,
          );
          canvas.drawLine(
            Offset(v, 0),
            Offset(v + 25, 18),
            Paint()
              ..strokeWidth = 1.5
              ..color = Colors.white54,
          );
        }
        canvas.restore();
      }
    }
  }

  static void _drawAurora(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size.height),
          const [Color(0xFF101828), Color(0xFF1D3448), Color(0xFF0D1826)],
          const [0.0, 0.5, 1.0],
        ),
    );
    for (var i = 0; i < 7; i++) {
      canvas.drawCircle(
        Offset(200 + i * 150.0, 500 + (i % 3) * 480),
        260,
        Paint()
          ..shader = ui.Gradient.radial(Offset(200 + i * 150.0, 500 + (i % 3) * 480), 260, [
            i.isEven ? const Color(0x6649D7C8) : const Color(0x667B6CFF),
            const Color(0x00000000),
          ]),
      );
    }
  }
}
