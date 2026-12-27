import 'dart:io';
import 'dart:math' as math;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';

const Key vinylTurntableKey = Key('vinyl-turntable');
const Key vinylRotorKey = Key('vinyl-turntable-rotor');
const Key vinylTonearmKey = Key('vinyl-turntable-tonearm');
const Key vinylDefaultLabelKey = Key('vinyl-default-label');

/// Modern minimalist skeuomorphic 240dp vinyl turntable
/// (DESIGN.md §6 黑胶唱机, prototype .deck CSS and SVG coordinates).
/// Visual only: playback/pause is controlled by the bottom floating disc.
class VinylTurntable extends StatefulWidget {
  const VinylTurntable({super.key, required this.playing, this.artworkPath, this.showCover = true});

  final bool playing;
  final String? artworkPath;
  final bool showCover;

  @override
  State<VinylTurntable> createState() => _VinylTurntableState();
}

class _VinylTurntableState extends State<VinylTurntable>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _rotor = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );
  bool _lifecycleActive = true;

  bool get _hasCover =>
      widget.showCover && widget.artworkPath != null && widget.artworkPath!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _rotor.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycleActive = state == AppLifecycleState.resumed;
    if (state == AppLifecycleState.resumed) {
      _syncRotor();
    } else {
      _rotor.stop();
    }
  }

  void _syncRotor() {
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (widget.playing && !reduced && _lifecycleActive) {
      if (!_rotor.isAnimating) _rotor.repeat();
    } else if (_rotor.isAnimating) {
      _rotor.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    _syncRotor();
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<AppColors>()!;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final targetDeg = widget.playing ? 10.0 : -12.0;

    return Semantics(
      image: true,
      label: widget.playing
          ? (l10n?.turntablePlaying ?? '黑胶唱机，正在播放')
          : (l10n?.turntablePaused ?? '黑胶唱机，已暂停'),
      child: ExcludeSemantics(
        child: SizedBox(
          key: vinylTurntableKey,
          width: 240,
          height: 240,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: CustomPaint(painter: _PlatterPainter())),
              Positioned(
                left: 16.8,
                top: 16.8,
                width: 206.4,
                height: 206.4,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AnimatedBuilder(
                      animation: _rotor,
                      builder: (context, child) => Transform.rotate(
                        key: vinylRotorKey,
                        angle: _rotor.value * 2 * math.pi,
                        child: child,
                      ),
                      child: _VinylFace(artworkPath: widget.artworkPath, showCover: _hasCover),
                    ),
                    const CustomPaint(painter: _VinylSheenPainter()),
                    const Center(child: _Spindle()),
                  ],
                ),
              ),
              // LED (left 30%, bottom 4%) and 33⅓ RPM label (right 28%, bottom 5%).
              Positioned(
                left: 240 * 0.30,
                bottom: 240 * 0.04,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.playing ? colors.accent : const Color(0xFFC2CCD1),
                    boxShadow: widget.playing
                        ? [BoxShadow(color: colors.accent.withValues(alpha: 0.75), blurRadius: 6)]
                        : null,
                  ),
                ),
              ),
              const Positioned(
                right: 240 * 0.28,
                bottom: 240 * 0.05,
                child: Text(
                  '33⅓ RPM',
                  style: TextStyle(
                    fontSize: 6,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.48,
                    color: Color(0xFF7E8C93),
                  ),
                ),
              ),
              // Tonearm with animated angle (-12deg parked, +10deg playing).
              TweenAnimationBuilder<double>(
                key: vinylTonearmKey,
                tween: Tween<double>(end: targetDeg),
                duration: reduced ? Duration.zero : const Duration(milliseconds: 320),
                curve: const Cubic(0.23, 1, 0.32, 1),
                builder: (context, deg, _) => CustomPaint(
                  size: const Size(240, 240),
                  painter: _TonearmPainter(deg * math.pi / 180),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlatterPainter extends CustomPainter {
  static const List<Color> _metalColors = [
    Color(0xFFBFC9CE),
    Color(0xFFEFF3F5),
    Color(0xFFBAC5CB),
    Color(0xFFE9EEF0),
    Color(0xFFB6C2C8),
    Color(0xFFEDF1F3),
    Color(0xFFBFC9CE),
  ];
  static const List<double> _stops = [
    0.0,
    42 / 360,
    96 / 360,
    160 / 360,
    220 / 360,
    285 / 360,
    1.0,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const center = Offset(120, 120);
    const radius = 120.0;
    // Outer soft drop shadow (0 3px 7px rgba(25,43,51,.18)).
    canvas.drawCircle(
      center + const Offset(0, 3),
      radius - 1.5,
      Paint()
        ..color = const Color(0x2E192B33)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
    );
    final sweep = SweepGradient(
      startAngle: (210 - 90) * math.pi / 180,
      endAngle: (210 - 90 + 360) * math.pi / 180,
      colors: _metalColors,
      stops: _stops,
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()..shader = sweep.createShader(Rect.fromCircle(center: center, radius: radius)),
    );
    // Inset 1.5px white border highlight.
    canvas.drawCircle(
      center,
      radius - 0.75,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xCCFFFFFF),
    );
    // Inner top thickness shadow.
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 3),
      math.pi * 1.05,
      math.pi * 0.9,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0x38192B33)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8),
    );
    // Strobe tick marks in 91%-96% radial band, every 6 degrees.
    final tickPaint = Paint()
      ..color = const Color(0x4D47555C)
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.butt;
    for (var deg = 0; deg < 360; deg += 6) {
      final rad = deg * math.pi / 180;
      final p1 = Offset(
        center.dx + math.cos(rad) * radius * 0.915,
        center.dy + math.sin(rad) * radius * 0.915,
      );
      final p2 = Offset(
        center.dx + math.cos(rad) * radius * 0.955,
        center.dy + math.sin(rad) * radius * 0.955,
      );
      canvas.drawLine(p1, p2, tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _VinylFace extends StatelessWidget {
  const _VinylFace({this.artworkPath, required this.showCover});

  final String? artworkPath;
  final bool showCover;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: _VinylGroovesPainter()),
        Center(
          child: _RecordLabel(artworkPath: artworkPath, showCover: showCover),
        ),
      ],
    );
  }
}

/// Host wrapper kept simple; label decided by VinylTurntable parent via Inherited?
/// We pass cover through a static scope-free InheritedWidget below instead.
class _RecordLabel extends StatelessWidget {
  const _RecordLabel({required this.artworkPath, required this.showCover});

  final String? artworkPath;
  final bool showCover;

  @override
  Widget build(BuildContext context) {
    final path = artworkPath;
    return Container(
      key: vinylDefaultLabelKey,
      width: 74.3,
      height: 74.3,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xE6F0EADE), width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0x8C000000), blurRadius: 0, spreadRadius: 1),
          BoxShadow(color: Color(0x66000000), blurRadius: 4, offset: Offset(0, 1)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: showCover && path != null
          ? Image.file(
              File(path),
              fit: BoxFit.cover,
              cacheWidth: 224,
              cacheHeight: 224,
              errorBuilder: (_, _, _) => const _DefaultLabelArt(),
            )
          : const _DefaultLabelArt(),
    );
  }
}

class _DefaultLabelArt extends StatelessWidget {
  const _DefaultLabelArt();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(-0.3, -0.4),
          radius: 0.95,
          colors: [Color(0xFFD98C68), Color(0xFFB45E3E), Color(0xFF9B4E32)],
          stops: [0.0, 0.7, 1.0],
        ),
        border: Border.fromBorderSide(BorderSide(color: Color(0x47FFFFFF), width: 1)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'MINUSIC',
                maxLines: 1,
                style: TextStyle(
                  fontSize: 8,
                  height: 1.2,
                  letterSpacing: 1.28,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFFBF3E6),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '33⅓ RPM · SIDE A',
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 5.5,
                  height: 1.2,
                  letterSpacing: 0.44,
                  fontWeight: FontWeight.w600,
                  color: Color(0xD9FBF3E6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VinylGroovesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF14171A));
    // Alternating groove bands matching repeating-radial-gradient period 4.3px.
    const bandColors = [Color(0xFF14171A), Color(0xFF1E2327), Color(0xFF111417), Color(0xFF1B2024)];
    const offsets = [0.5, 1.55, 2.65, 3.75];
    for (var base = 0.0; base + 0.5 <= radius; base += 4.3) {
      for (var i = 0; i < 4; i++) {
        final r = base + offsets[i];
        if (r > radius - 0.5) break;
        canvas.drawCircle(
          center,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.05
            ..color = bandColors[i],
        );
      }
    }
    // Outer edge ring and inner lead-out / run-out grooves.
    canvas.drawCircle(
      center,
      radius - 1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF0C0E10),
    );
    canvas.drawCircle(
      center,
      radius - 5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0x1AFFFFFF),
    );
    // Rotor:before inset 8% ring.
    canvas.drawCircle(
      center,
      radius * 0.92 + 0.8,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x99000000),
    );
    canvas.drawCircle(
      center,
      radius * 0.92,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x1AFFFFFF),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _VinylSheenPainter extends CustomPainter {
  const _VinylSheenPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const stopsFrac = [0.0, 18 / 232, 34 / 232, 52 / 232, 176 / 232, 198 / 232, 212 / 232, 1.0];
    const colors = [
      Color(0x00FFFFFF),
      Color(0x29FFFFFF),
      Color(0x0AFFFFFF),
      Color(0x00FFFFFF),
      Color(0x00FFFFFF),
      Color(0x1FFFFFFF),
      Color(0x08FFFFFF),
      Color(0x00FFFFFF),
    ];
    final grad = SweepGradient(
      startAngle: (18 - 90) * math.pi / 180,
      endAngle: (18 - 90 + 232) * math.pi / 180,
      colors: colors,
      stops: stopsFrac,
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()..shader = grad.createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Spindle extends StatelessWidget {
  const _Spindle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 7,
      height: 7,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: Alignment(-0.3, -0.4),
          colors: [Color(0xFFFFFFFF), Color(0xFFB8C2C7), Color(0xFF7E8A90)],
          stops: [0.0, 0.55, 1.0],
        ),
        border: Border.fromBorderSide(BorderSide(color: Color(0x8C000000), width: 0.8)),
      ),
    );
  }
}

class _TonearmPainter extends CustomPainter {
  _TonearmPainter(this.angleRad);

  final double angleRad;

  static Paint _metalStroke(double width, Rect rect, StrokeCap cap) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = cap
    ..strokeJoin = StrokeJoin.round
    ..shader = const LinearGradient(
      colors: [Color(0xFF8A989F), Color(0xFFF6F9FA), Color(0xFF9AA8AE)],
      stops: [0.0, 0.45, 1.0],
    ).createShader(rect);

  @override
  void paint(Canvas canvas, Size size) {
    const pivot = Offset(212, 37);
    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(angleRad);

    // Counterweight rect x=-4.5 y=-15 w=9 h=15 rx=3.
    final cwRect = Rect.fromLTRB(-4.5, -15, 4.5, 0);
    final cwRRect = RRect.fromRectAndRadius(cwRect, const Radius.circular(3));
    canvas.drawRRect(
      cwRRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF8A989F), Color(0xFFF6F9FA), Color(0xFF9AA8AE)],
          stops: [0.0, 0.45, 1.0],
        ).createShader(cwRect),
    );
    canvas.drawRRect(
      cwRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..color = const Color(0xFF88969D),
    );

    // Tube M 0 0 L 0 54 Q -1 62 -8 70.
    final tube = Path()
      ..moveTo(0, 0)
      ..lineTo(0, 54)
      ..quadraticBezierTo(-1, 62, -8, 70);
    canvas.drawPath(tube, _metalStroke(3, Rect.fromLTRB(-8, 0, 1, 70), StrokeCap.round));

    // Headshell M -8 70 L -14 79 (width 8 #3B444A).
    final head = Path()
      ..moveTo(-8, 70)
      ..lineTo(-14, 79);
    canvas.drawPath(
      head,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF3B444A),
    );

    // Stylus circle (-15, 81) r=2 gold.
    canvas.drawCircle(const Offset(-15, 81), 2, Paint()..color = const Color(0xFFC9A462));
    canvas.restore();

    // Pivot static concentric metallic circles on top.
    final pivotRect = Rect.fromCircle(center: pivot, radius: 13);
    final pivotShader = const RadialGradient(
      center: Alignment(-0.3, -0.4),
      radius: 0.85,
      colors: [Color(0xFFFFFFFF), Color(0xFFB8C4C9), Color(0xFF7F8E95)],
      stops: [0.0, 0.6, 1.0],
    ).createShader(pivotRect);
    canvas.drawCircle(pivot, 13, Paint()..shader = pivotShader);
    canvas.drawCircle(
      pivot,
      13,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFF9AA8AE),
    );
    canvas.drawCircle(pivot, 5.5, Paint()..shader = pivotShader);
    canvas.drawCircle(
      pivot,
      5.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = const Color(0xFF7B8A91),
    );
  }

  @override
  bool shouldRepaint(covariant _TonearmPainter oldDelegate) => oldDelegate.angleRad != angleRad;
}
