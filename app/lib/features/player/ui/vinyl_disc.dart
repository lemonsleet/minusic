import 'dart:io';
import 'dart:math' as math;

// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';

const vinylDiscKey = Key('player-vinyl-disc');
const vinylDiscRotorKey = Key('player-vinyl-disc-rotor');
const vinylDiscTonearmKey = Key('player-vinyl-disc-tonearm');

/// Modern NetEase-inspired turntable disc: metallic rim, grooved vinyl,
/// large circular album label, spindle hole and animated tonearm.
class VinylDisc extends StatefulWidget {
  const VinylDisc({
    super.key,
    required this.size,
    required this.playing,
    required this.semanticsLabel,
    this.artworkPath,
    this.onTap,
  });

  final double size;
  final bool playing;
  final String? artworkPath;
  final String semanticsLabel;
  final VoidCallback? onTap;

  @override
  State<VinylDisc> createState() => _VinylDiscState();
}

class _VinylDiscState extends State<VinylDisc>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _rotor = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );
  var _lifecycleActive = true;

  @override
  void initState() {
    super.initState();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _lifecycleActive = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncRotor();
  }

  @override
  void didUpdateWidget(covariant VinylDisc oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncRotor();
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
    _syncRotor();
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
    final colors = Theme.of(context).extension<AppColors>()!;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final labelDiameter = widget.size * 0.57;
    final centerY = widget.size * 0.50;

    final disc = SizedBox(
      key: vinylDiscKey,
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _PlatterPainter(colors: colors)),
          ),
          Positioned(
            left: (widget.size - labelDiameter) / 2,
            top: centerY - labelDiameter / 2,
            width: labelDiameter,
            height: labelDiameter,
            child: AnimatedBuilder(
              animation: _rotor,
              builder: (context, child) => Transform.rotate(
                key: vinylDiscRotorKey,
                angle: _rotor.value * math.pi * 2,
                child: child,
              ),
              child: _LabelCover(artworkPath: widget.artworkPath, colors: colors),
            ),
          ),
          Positioned.fill(child: CustomPaint(painter: _VinylSheenPainter(centerYFactor: 0.50))),
          // Spindle hole stays stationary above the rotating label.
          Positioned(
            left: widget.size * 0.5 - 5,
            top: centerY - 5,
            child: IgnorePointer(
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color.lerp(colors.surface, colors.muted, 0.2),
                  border: Border.all(color: colors.text.withValues(alpha: 0.4), width: 1.2),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: TweenAnimationBuilder<double>(
              key: vinylDiscTonearmKey,
              tween: Tween<double>(end: widget.playing ? 4 : -8),
              duration: reduced ? Duration.zero : const Duration(milliseconds: 360),
              curve: const Cubic(0.23, 1, 0.32, 1),
              builder: (context, deg, _) => CustomPaint(
                painter: _TonearmPainter(
                  angleRadians: deg * math.pi / 180,
                  metal: Color.lerp(colors.surface, colors.muted, 0.28)!,
                  dark: colors.vinyl,
                  accent: colors.accent,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return Semantics(
      button: widget.onTap != null,
      label: widget.semanticsLabel,
      onTap: widget.onTap,
      child: ExcludeSemantics(
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(onTap: widget.onTap, customBorder: const CircleBorder(), child: disc),
        ),
      ),
    );
  }
}

class _LabelCover extends StatelessWidget {
  const _LabelCover({required this.artworkPath, required this.colors});
  final String? artworkPath;
  final AppColors colors;
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: colors.surface, width: 3),
      ),
      child: ClipOval(
        child: artworkPath == null
            ? ColoredBox(
                color: colors.accentSoft,
                child: Icon(Icons.album_rounded, color: colors.accentFg, size: 54),
              )
            : Image.file(
                File(artworkPath!),
                fit: BoxFit.cover,
                cacheWidth: 640,
                cacheHeight: 640,
                errorBuilder: (_, _, _) => ColoredBox(
                  color: colors.accentSoft,
                  child: Icon(Icons.album_rounded, color: colors.accentFg, size: 54),
                ),
              ),
      ),
    );
  }
}

class _PlatterPainter extends CustomPainter {
  _PlatterPainter({required this.colors});
  final AppColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outer = size.width * 0.49;
    canvas.drawCircle(
      center + const Offset(0, 12),
      outer - 2,
      Paint()
        ..color = colors.text.withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
    );
    // Brushed metallic outer rim.
    canvas.drawCircle(
      center,
      outer,
      Paint()
        ..shader = SweepGradient(
          colors: [
            Color.lerp(colors.surface, colors.muted, 0.42)!,
            Color.lerp(colors.surface, Colors.white, 0.7)!,
            Color.lerp(colors.surface, colors.muted, 0.35)!,
            Color.lerp(colors.surface, Colors.white, 0.6)!,
            Color.lerp(colors.surface, colors.muted, 0.42)!,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: outer)),
    );
    final vinylR = outer * 0.965;
    canvas.drawCircle(
      center,
      vinylR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Color.lerp(colors.vinyl, colors.muted, 0.16)!,
            colors.vinyl,
            Color.lerp(colors.vinyl, Colors.black, 0.45)!,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: vinylR)),
    );
    final groovePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (var i = 0; i < 18; i++) {
      final radius = vinylR * (0.60 + i * 0.0215);
      groovePaint.color = colors.surface.withValues(alpha: i.isEven ? 0.075 : 0.04);
      canvas.drawCircle(center, radius, groovePaint);
    }
    // Crisp inner rim highlight.
    canvas.drawCircle(
      center,
      vinylR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = colors.surface.withValues(alpha: 0.18),
    );
  }

  @override
  bool shouldRepaint(covariant _PlatterPainter oldDelegate) => oldDelegate.colors != colors;
}

class _VinylSheenPainter extends CustomPainter {
  const _VinylSheenPainter({required this.centerYFactor});
  final double centerYFactor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * centerYFactor);
    final radius = size.width * 0.44;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.14
      ..strokeCap = StrokeCap.butt;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.79),
      -2.55,
      0.72,
      false,
      paint..color = Colors.white.withValues(alpha: 0.045),
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.79),
      0.58,
      0.72,
      false,
      paint..color = Colors.white.withValues(alpha: 0.038),
    );
  }

  @override
  bool shouldRepaint(covariant _VinylSheenPainter oldDelegate) => false;
}

class _TonearmPainter extends CustomPainter {
  _TonearmPainter({
    required this.angleRadians,
    required this.metal,
    required this.dark,
    required this.accent,
  });

  final double angleRadians;
  final Color metal;
  final Color dark;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final pivot = Offset(size.width * 0.86, size.height * 0.10);
    // Counterweight housing and soft shadow under arm.
    canvas.drawCircle(
      pivot + const Offset(1, 4),
      size.width * 0.064,
      Paint()
        ..color = dark.withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawCircle(
      pivot,
      size.width * 0.064,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white.withValues(alpha: 0.92), metal, dark.withValues(alpha: 0.55)],
        ).createShader(Rect.fromCircle(center: pivot, radius: size.width * 0.064)),
    );
    canvas.drawCircle(pivot, size.width * 0.032, Paint()..color = dark.withValues(alpha: 0.85));
    canvas.drawCircle(pivot, size.width * 0.012, Paint()..color = accent);

    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(angleRadians);
    final elbow = Offset(-size.width * 0.03, size.height * 0.14);
    final end = Offset(-size.width * 0.055, size.height * 0.315);
    final shadowPaint = Paint()
      ..color = dark.withValues(alpha: 0.24)
      ..strokeWidth = size.width * 0.022
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawLine(elbow + const Offset(2, 4), end + const Offset(2, 4), shadowPaint);
    final armPaint = Paint()
      ..color = metal
      ..strokeWidth = size.width * 0.019
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset.zero, elbow, armPaint);
    canvas.drawLine(elbow, end, armPaint);
    canvas.drawLine(
      Offset.zero,
      end,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.5)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(elbow, size.width * 0.016, Paint()..color = dark.withValues(alpha: 0.7));

    canvas.save();
    canvas.translate(end.dx, end.dy);
    canvas.rotate(0.38);
    final headW = size.width * 0.072;
    final headH = size.width * 0.046;
    final headRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(-headW * 0.2, -headH / 2, headW, headH),
      Radius.circular(headH * 0.28),
    );
    canvas.drawRRect(headRect, Paint()..color = dark);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(headW * 0.28, -headH * 0.28, headW * 0.32, headH * 0.42),
        Radius.circular(2),
      ),
      Paint()..color = accent,
    );
    canvas.drawLine(
      Offset(headW * 0.45, headH * 0.42),
      Offset(headW * 0.5, headH * 0.95),
      Paint()
        ..color = metal
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TonearmPainter oldDelegate) =>
      oldDelegate.angleRadians != angleRadians ||
      oldDelegate.metal != metal ||
      oldDelegate.dark != dark ||
      oldDelegate.accent != accent;
}
