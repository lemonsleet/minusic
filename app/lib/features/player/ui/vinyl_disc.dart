import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:minusic/core/theme/app_theme.dart';

const vinylDiscKey = Key('player-vinyl-disc');
const vinylDiscRotorKey = Key('player-vinyl-disc-rotor');
const vinylDiscTonearmKey = Key('player-vinyl-disc-tonearm');

/// Tonearm angles (degrees, prototype ARM_REST / ARM_START / ARM_END):
/// outer groove 0, inner groove -14, paused rest swung away +36.
const double tonearmRestDegrees = 24;
const double tonearmStartDegrees = 0;
const double tonearmEndDegrees = -14;

/// Angle for a playback [progress] ratio while the needle is on the disc.
double tonearmAngleForProgress(double progress) =>
    tonearmStartDegrees +
    progress.clamp(0.0, 1.0).toDouble() * (tonearmEndDegrees - tonearmStartDegrees);

/// Shared preview/release drop threshold: at or below this angle the
/// needle counts as on the disc, in preview and on release alike.
const double tonearmDropThresholdDegrees = tonearmStartDegrees + 4;

/// Progress ratio for an on-disc arm [degrees] (<= start+4 counts as dropped).
double tonearmProgressForAngle(double degrees) =>
    ((tonearmStartDegrees - degrees) / (tonearmStartDegrees - tonearmEndDegrees))
        .clamp(0.0, 1.0)
        .toDouble();

/// Finalized large disc: cover-dominant label (68%), narrow vinyl rim,
/// classic straight tonearm whose pivot hides off the right screen edge,
/// flat rectangular headshell, draggable needle (drop on disc = next track in PlayerPage,
/// drag back out = pause). Colors follow the theme text color.
class VinylDisc extends StatefulWidget {
  const VinylDisc({
    super.key,
    required this.size,
    required this.playing,
    required this.semanticsLabel,
    this.artworkPath,
    this.onTap,
    this.progress = 0,
    this.onArmRelease,
    this.onArmPreview,
    this.onArmDragStart,
    this.onArmCancel,
  });

  final double size;
  final bool playing;
  final String? artworkPath;
  final String semanticsLabel;
  final VoidCallback? onTap;

  /// Playback progress 0..1; the needle walks inward while playing.
  final double progress;

  /// Arm released: ratio 0..1 when dropped on the disc (PlayerPage cuts to next track),
  /// null when dragged back out to rest (pause).
  final ValueChanged<double?>? onArmRelease;

  /// Arm dragging preview: ratio while over the disc, null outside.
  final ValueChanged<double?>? onArmPreview;

  /// Arm drag recognized (pan start): record the entry generation
  /// here, even if the whole drag stays outside the disc.
  final VoidCallback? onArmDragStart;

  /// Arm drag cancelled: revoke preview/generation, never commit.
  final VoidCallback? onArmCancel;

  @override
  State<VinylDisc> createState() => _VinylDiscState();
}

class _VinylDiscState extends State<VinylDisc>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const _armHitPad = Offset(90, 50);
  late final AnimationController _rotor = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );
  late final Ticker _armTicker = createTicker(_armTick);
  var _lifecycleActive = true;
  var _armDegrees = tonearmRestDegrees;
  var _armTarget = tonearmRestDegrees;
  var _dragging = false;
  var _dragTravel = 0.0;
  var _grabOffsetDegrees = 0.0;
  double? _pendingGrabOffsetDegrees;
  var _pointerCancelled = false;
  Duration? _lastArmTick;

  @override
  void initState() {
    super.initState();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _lifecycleActive = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    _armTarget = _restingTarget;
    _armDegrees = _armTarget;
  }

  double get _restingTarget =>
      widget.playing ? tonearmAngleForProgress(widget.progress) : tonearmRestDegrees;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncRotor();
    _syncArm();
  }

  @override
  void didUpdateWidget(covariant VinylDisc oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncRotor();
    if (!_dragging) _syncArm();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _rotor.dispose();
    _armTicker.dispose();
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

  void _syncArm() {
    _armTarget = _restingTarget;
    if (MediaQuery.disableAnimationsOf(context)) {
      _armDegrees = _armTarget;
      if (_armTicker.isActive) _armTicker.stop();
      return;
    }
    if ((_armTarget - _armDegrees).abs() > 0.01 && !_armTicker.isActive) {
      _armTicker.start();
    }
  }

  void _armTick(Duration elapsed) {
    // Damped follow: lerp 0.4 while dragging, 0.095 at rest (MOTION.md),
    // scaled by frame delta so 120Hz follows at the same speed as 60Hz.
    final last = _lastArmTick;
    _lastArmTick = elapsed;
    final dtMs = (last == null ? 16.7 : (elapsed - last).inMicroseconds / 1000).clamp(0.0, 50.0);
    final baseLerp = _dragging ? 0.4 : 0.095;
    final lerp = 1 - math.pow(1 - baseLerp, dtMs / 16.7).toDouble();
    setState(() {
      _armDegrees += (_armTarget - _armDegrees) * lerp;
    });
    if ((_armTarget - _armDegrees).abs() <= 0.01 && !_dragging) {
      _armDegrees = _armTarget;
      _lastArmTick = null;
      _armTicker.stop();
    }
  }

  // Prototype stage geometry (390x302 viewBox, disc center (195,156)):
  // pivot (352,214) -> disc-center relative (+157,+58);
  // needle base (302,86) -> disc-center relative (+107,-70).
  // Converted into the disc-local box (top-left origin, side widget.size).
  Offset get _pivot {
    final k = widget.size / 312;
    return Offset(widget.size / 2 + 157 * k, widget.size / 2 + 58 * k);
  }

  Offset get _needleBase {
    final k = widget.size / 312;
    return Offset(widget.size / 2 + 107 * k, widget.size / 2 - 70 * k);
  }

  double _angleFromPointer(Offset local) {
    final pivot = _pivot;
    final base = math.atan2(_needleBase.dy - pivot.dy, _needleBase.dx - pivot.dx);
    var degrees = (math.atan2(local.dy - pivot.dy, local.dx - pivot.dx) - base) * 180 / math.pi;
    if (degrees > 180) degrees -= 360;
    if (degrees < -180) degrees += 360;
    return degrees.clamp(tonearmEndDegrees - 2, tonearmRestDegrees + 4).toDouble();
  }

  void _armDragStart(Offset local) {
    _dragging = true;
    _dragTravel = 0;
    // Preserve where on the arm/headshell the user grabbed (recorded at
    // pan-down, before recognition slop), so an off-center grab does
    // not snap the needle to the pointer angle. Entering the drag only
    // happens here, on pan start: taps and scrolls never commit.
    _grabOffsetDegrees = _pendingGrabOffsetDegrees ?? (_armDegrees - _angleFromPointer(local));
    _pendingGrabOffsetDegrees = null;
    _armTarget = _armDegrees;
    widget.onArmDragStart?.call();
  }

  void _armDragTo(Offset local) {
    _armTarget = (_angleFromPointer(local) + _grabOffsetDegrees)
        .clamp(tonearmEndDegrees - 2, tonearmRestDegrees + 4)
        .toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      setState(() => _armDegrees = _armTarget);
    } else if (!_armTicker.isActive) {
      _armTicker.start();
    }
    widget.onArmPreview?.call(
      _armTarget <= tonearmDropThresholdDegrees ? tonearmProgressForAngle(_armTarget) : null,
    );
  }

  void _armRelease() {
    if (_pointerCancelled) {
      // An accepted pan reports pointer-cancel as pan-end; the inner
      // Listener marks it so a cancelled drag never commits.
      _pointerCancelled = false;
      _armCancel();
      return;
    }
    if (!_dragging) return;
    _dragging = false;
    // Pure tap guard: PanGestureRecognizer without a competing tap recognizer
    // can win the arena sweep on pointer-up with zero drag distance. A tap on
    // the arm must never commit a drop/seek/next-track or pause.
    if (_dragTravel < kTouchSlop) {
      _armTarget = _restingTarget;
      widget.onArmPreview?.call(null);
      _syncArmAfterRelease();
      return;
    }
    if (_armTarget <= tonearmDropThresholdDegrees) {
      widget.onArmRelease?.call(tonearmProgressForAngle(_armTarget));
    } else {
      widget.onArmRelease?.call(null);
      _armTarget = tonearmRestDegrees;
    }
    _syncArmAfterRelease();
  }

  /// Gesture cancelled (e.g. the page scroll won): revoke the preview
  /// and return to the resting angle without committing seek/pause.
  void _armCancel() {
    if (!_dragging) return;
    _dragging = false;
    widget.onArmPreview?.call(null);
    widget.onArmCancel?.call();
    _armTarget = _restingTarget;
    _syncArmAfterRelease();
  }

  void _syncArmAfterRelease() {
    if (MediaQuery.disableAnimationsOf(context)) {
      setState(() => _armDegrees = _armTarget);
    } else if (!_armTicker.isActive) {
      _armTicker.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final labelDiameter = widget.size * 0.68;
    final centerY = widget.size * 0.5;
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
              child: _LabelCover(
                artworkPath: widget.artworkPath,
                colors: colors,
                diameter: labelDiameter,
              ),
            ),
          ),
          Positioned.fill(child: CustomPaint(painter: _VinylSheenPainter())),
          // Spindle stays stationary above the rotating label.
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
        ],
      ),
    );

    return Semantics(
      button: widget.onTap != null,
      label: widget.semanticsLabel,
      onTap: widget.onTap,
      child: ExcludeSemantics(
        // Full-width root LayoutBuilder: anchors the visual disc at exact
        // horizontal center regardless of surrounding column padding, and
        // gives the off-disc tonearm a wide hit box that stays inside parent
        // RenderBox bounds (RenderBox.hitTest rejects points outside bounds).
        child: LayoutBuilder(
          builder: (context, constraints) {
            final rootW = constraints.maxWidth.isFinite ? constraints.maxWidth : widget.size;
            final discLeftInRoot = (rootW - widget.size) / 2;
            final boxLeft = discLeftInRoot - _armHitPad.dx;
            return SizedBox(
              width: rootW,
              height: widget.size,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: discLeftInRoot,
                    top: 0,
                    width: widget.size,
                    height: widget.size,
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        onTap: widget.onTap,
                        customBorder: const CircleBorder(),
                        child: disc,
                      ),
                    ),
                  ),
                  Positioned(
                    left: boxLeft,
                    top: -_armHitPad.dy,
                    width: widget.size + _armHitPad.dx + 140,
                    height: widget.size + _armHitPad.dy,
                    child: ExcludeSemantics(
                      child: GestureDetector(
                        key: vinylDiscTonearmKey,
                        behavior: HitTestBehavior.deferToChild,
                        onPanStart: (details) => _armDragStart(details.localPosition - _armHitPad),
                        onPanUpdate: (details) {
                          if (_dragging) {
                            _dragTravel += details.delta.distance;
                            _armDragTo(details.localPosition - _armHitPad);
                          }
                        },
                        onPanEnd: (_) => _armRelease(),
                        onPanCancel: _armCancel,
                        child: Listener(
                          onPointerDown: (event) {
                            _pointerCancelled = false;
                            _pendingGrabOffsetDegrees =
                                _armDegrees - _angleFromPointer(event.localPosition - _armHitPad);
                          },
                          onPointerCancel: (_) => _pointerCancelled = true,
                          child: CustomPaint(
                            painter: _TonearmPainter(
                              degrees: _armDegrees,
                              pivot: _pivot,
                              needleBase: _needleBase,
                              scale: widget.size / 312,
                              armColor: colors.text,
                              originOffset: _armHitPad,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LabelCover extends StatelessWidget {
  const _LabelCover({required this.artworkPath, required this.colors, required this.diameter});
  final String? artworkPath;
  final AppColors colors;
  final double diameter;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: colors.surface, width: 2),
      ),
      child: ClipOval(
        child: artworkPath == null
            ? _DefaultLabel(diameter: diameter)
            : Image.file(
                File(artworkPath!),
                fit: BoxFit.cover,
                cacheWidth: 640,
                cacheHeight: 640,
                errorBuilder: (_, _, _) => _DefaultLabel(diameter: diameter),
              ),
      ),
    );
  }
}

/// No-cover default label: warm terracotta concentric rings + MINUSIC text.
class _DefaultLabel extends StatelessWidget {
  const _DefaultLabel({required this.diameter});
  final double diameter;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DefaultLabelPainter(),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'MINUSIC',
              style: TextStyle(
                color: const Color(0xFF7A3B2E),
                fontSize: diameter * 0.085,
                fontWeight: FontWeight.w800,
                letterSpacing: diameter * 0.012,
              ),
            ),
            SizedBox(height: diameter * 0.02),
            Text(
              '33⅓ RPM · SIDE A',
              style: TextStyle(
                color: const Color(0xFF9A5A44),
                fontSize: diameter * 0.052,
                fontWeight: FontWeight.w600,
                letterSpacing: diameter * 0.008,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DefaultLabelPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(center, size.width / 2, Paint()..color = const Color(0xFFE8C39A));
    for (final (factor, color) in [
      (0.86, const Color(0xFFD9A878)),
      (0.68, const Color(0xFFE2B98C)),
      (0.46, const Color(0xFFD9A878)),
    ]) {
      canvas.drawCircle(
        center,
        size.width / 2 * factor,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * 0.012,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DefaultLabelPainter oldDelegate) => false;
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
    // Grooves only in the narrow rim outside the 68% cover label.
    final groovePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (var i = 0; i < 12; i++) {
      final radius = vinylR * (0.735 + i * 0.0215);
      groovePaint.color = colors.surface.withValues(alpha: i.isEven ? 0.075 : 0.04);
      canvas.drawCircle(center, radius, groovePaint);
    }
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
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.44;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.14
      ..strokeCap = StrokeCap.butt;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.95),
      -2.55,
      0.72,
      false,
      paint..color = Colors.white.withValues(alpha: 0.045),
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.95),
      0.58,
      0.72,
      false,
      paint..color = Colors.white.withValues(alpha: 0.038),
    );
  }

  @override
  bool shouldRepaint(covariant _VinylSheenPainter oldDelegate) => false;
}

/// Classic straight arm from the off-screen pivot to a flat rectangular
/// headshell; gold stylus. Hit area is a 40dp-wide band around the arm.
class _TonearmPainter extends CustomPainter {
  _TonearmPainter({
    required this.degrees,
    required this.pivot,
    required this.needleBase,
    required this.scale,
    required this.armColor,
    this.originOffset = Offset.zero,
  });

  final double degrees;
  final Offset pivot;
  final Offset needleBase;
  final double scale;
  final Color armColor;
  final Offset originOffset;

  Offset get _needle {
    final radians = degrees * math.pi / 180;
    final v = needleBase - pivot;
    return pivot +
        Offset(
          v.dx * math.cos(radians) - v.dy * math.sin(radians),
          v.dx * math.sin(radians) + v.dy * math.cos(radians),
        );
  }

  @override
  bool hitTest(Offset position) {
    // Distance from the pointer to the pivot->needle segment.
    position = position - originOffset;
    final a = pivot;
    final b = _needle;
    final ab = b - a;
    final t = ((position - a).dx * ab.dx + (position - a).dy * ab.dy) / ab.distanceSquared;
    final clamped = t.clamp(0.0, 1.0).toDouble();
    final closest = a + ab * clamped;
    return (position - closest).distance <= 24 * scale + 6;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(originOffset.dx, originOffset.dy);
    final needle = _needle;
    final radians = degrees * math.pi / 180;
    // Soft shadow under the arm.
    canvas.drawLine(
      pivot + const Offset(2, 4),
      needle + const Offset(2, 4),
      Paint()
        ..color = armColor.withValues(alpha: 0.20)
        ..strokeWidth = 5.2 * scale
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    // Straight tube, theme text color.
    canvas.drawLine(
      pivot,
      needle,
      Paint()
        ..color = armColor
        ..strokeWidth = 5.2 * scale
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      pivot,
      needle,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..strokeWidth = 1.4 * scale
        ..strokeCap = StrokeCap.round,
    );
    // Flat rectangular headshell, angled -38deg from the arm at the needle.
    canvas.save();
    canvas.translate(needle.dx, needle.dy);
    canvas.rotate(radians - 38 * math.pi / 180);
    final headW = 25 * scale;
    final headH = 12.5 * scale;
    final headRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(-headW * 0.52, -headH / 2, headW, headH),
      Radius.circular(3 * scale),
    );
    canvas.drawRRect(headRect, Paint()..color = armColor);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-headW * 0.52, -headH / 2, headW, headH * 0.32),
        Radius.circular(2 * scale),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );
    canvas.restore();
    // Gold stylus at the needle point.
    final stylus = needle + Offset(-6.5 * scale, 8.5 * scale);
    canvas.drawCircle(stylus, 2.5 * scale, Paint()..color = const Color(0xFFE8C87A));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TonearmPainter oldDelegate) =>
      oldDelegate.degrees != degrees ||
      oldDelegate.pivot != pivot ||
      oldDelegate.needleBase != needleBase ||
      oldDelegate.armColor != armColor ||
      oldDelegate.originOffset != originOffset;
}
