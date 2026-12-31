import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';

const holographicChargingRingKey = Key('holographic-charging-ring');
const holographicChargingRingPaintKey = Key('holographic-charging-ring-paint');

/// Behavior when [HolographicChargingRing.isAnimating] becomes false.
enum HolographicEndBehavior {
  /// Freeze virtual time at the current phase (no jump back to t = 0).
  freeze,

  /// Smoothly fade optical effects back out to pure background.
  fadeOut,
}

/// How the background input image is composited with the host page.
enum HolographicBackgroundMode {
  /// Background image covers the whole square canvas (Demo full-bleed wallpaper).
  canvasImage,

  /// Refracted cover blends over the host page's LinearGradient and fades to that
  /// exact gradient outside the ring activity radius (zero square or circular seam).
  pageGradientBlend,
}

/// Decodes an image file into an owned [ui.Image] suitable for `setImageSampler`.
/// The caller owns the returned image and must dispose it when no longer needed.
Future<ui.Image> decodeRingImageFromFile(String path, {int targetWidth = 1280}) async {
  final bytes = await File(path).readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes, targetWidth: targetWidth);
  try {
    final frame = await codec.getNextFrame();
    return frame.image;
  } finally {
    codec.dispose();
  }
}

/// Holographic optical glass ring (GLSL + Impeller) with energy-budgeted rendering.
///
/// Center is always clear glass (no percentage / charging text). Repaints are
/// rate-limited to [targetFrameRate] (default 30 FPS) even on 120Hz screens and
/// isolated in their own [RepaintBoundary].
class HolographicChargingRing extends StatefulWidget {
  const HolographicChargingRing({
    super.key,
    this.backgroundImage,
    this.progress = 0.0,
    this.initialTime = 0.0,
    this.introTrigger = 0,
    this.isAnimating = true,
    this.size = 320.0,
    this.animationSpeed = 1.0,
    this.intensity = 1.0,
    this.targetFrameRate = 30.0,
    this.refractionStrength = 1.0,
    this.dispersionStrength = 1.0,
    this.iridescenceStrength = 1.0,
    this.glowStrength = 1.0,
    this.endBehavior = HolographicEndBehavior.freeze,
    this.backgroundMode = HolographicBackgroundMode.canvasImage,
    this.pageGradientColors,
    this.pageGradientRect,
    this.backgroundCoverRect,
    this.ringScaleFactor = 1.0,
    this.waveAmp = 1.0,
    this.particleDensity = 1.0,
    this.bgMixMax = 0.88,
    this.introDuration = const Duration(milliseconds: 650),
    this.semanticsLabel,
    this.onTap,
    this.onShaderFramePainted,
  });

  final ui.Image? backgroundImage;
  final double progress;
  final double initialTime;
  final int introTrigger;
  final bool isAnimating;
  final double size;
  final double animationSpeed;
  final double intensity;

  /// Maximum shader repaint rate per second (default 30). Frames skipped by this
  /// budget do no GPU draw work at all. Actual virtual time advances smoothly.
  final double targetFrameRate;

  final double refractionStrength;
  final double dispersionStrength;
  final double iridescenceStrength;
  final double glowStrength;
  final HolographicEndBehavior endBehavior;
  final HolographicBackgroundMode backgroundMode;
  final List<Color>? pageGradientColors;
  final Rect? pageGradientRect;
  final Rect? backgroundCoverRect;
  final double ringScaleFactor;
  final double waveAmp;
  final double particleDensity;
  final double bgMixMax;
  final Duration introDuration;
  final String? semanticsLabel;
  final VoidCallback? onTap;

  /// Optional read-only counter callback (total executed painter passes).
  /// Called inside `paint()`; listeners must not call `setState` synchronously.
  final void Function(int totalPaintedFrames)? onShaderFramePainted;

  @override
  State<HolographicChargingRing> createState() => _HolographicChargingRingState();
}

class _HolographicChargingRingState extends State<HolographicChargingRing>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  // Cache only resolved FragmentProgram (never a Future from a test FakeAsync zone).
  static ui.FragmentProgram? _cachedProgram;

  static Future<ui.FragmentProgram> _sharedProgram() {
    final cached = _cachedProgram;
    if (cached != null) return Future<ui.FragmentProgram>.value(cached);
    return ui.FragmentProgram.fromAsset('shaders/holographic_charging_ring.frag').then((p) {
      _cachedProgram = p;
      return p;
    });
  }

  final GlobalKey _boxKey = GlobalKey();
  final _FramePulseNotifier _framePulse = _FramePulseNotifier();

  // AnimationController drives entrance/fade envelope; continuous time uses a
  // Timer.periodic at targetFrameRate so Flutter's compositor does NOT wake up
  // at 120Hz between ring repaints.
  late final AnimationController _introController = AnimationController(
    vsync: this,
    duration: widget.introDuration,
  );
  late final CurvedAnimation _introCurve = CurvedAnimation(
    parent: _introController,
    curve: Curves.easeOutCubic,
  );

  late final HolographicRingPainter _ringPainter = HolographicRingPainter(
    repaint: _framePulse,
    introValueProvider: () => _introCurve.value.clamp(0.0, 1.0),
  );

  Timer? _frameTimer;
  late double _virtualTime = widget.initialTime;
  bool _lifecycleResumed = true;
  ui.Image? _fallbackTexture;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _lifecycleResumed = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    _ringPainter
      ..time = _virtualTime
      ..onPaintFrame = _handlePainterFrame;
    unawaited(_initShader());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _initIntro();
    });
  }

  void _handlePainterFrame(int total) {
    widget.onShaderFramePainted?.call(total);
  }

  Future<void> _initShader() async {
    try {
      final program = await _sharedProgram();
      final shader = program.fragmentShader();
      final onePixelPng = Uri.parse(
        'data:image/png;base64,'
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
      ).data!.contentAsBytes();
      final codec = await ui.instantiateImageCodec(onePixelPng);
      final fallback = (await codec.getNextFrame()).image;
      codec.dispose();

      if (!mounted) {
        shader.dispose();
        fallback.dispose();
        return;
      }
      setState(() {
        _fallbackTexture = fallback;
        _ringPainter.fallbackTexture = fallback;
        _ringPainter.shader = shader;
        _ringPainter.shaderLoadFailed = false;
      });
    } catch (error) {
      assert(() {
        // ignore: avoid_print
        print('HolographicChargingRing shader init failed: $error');
        return true;
      }());
      if (!mounted) return;
      setState(() {
        _ringPainter.shaderLoadFailed = true;
        _ringPainter.shader = null;
      });
    }
  }

  void _initIntro() {
    if (!mounted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _introController.value = 1.0;
    } else {
      _introController.forward(from: 0.0);
    }
  }

  Duration get _frameTimerPeriod {
    final fps = widget.targetFrameRate.clamp(8.0, 120.0);
    return Duration(microseconds: (1000000.0 / fps).round());
  }

  void _syncBackgroundMapping() {
    final box = _boxKey.currentContext?.findRenderObject();
    if (box is RenderBox && box.hasSize) {
      final origin = box.localToGlobal(Offset.zero);
      final bgRect = widget.backgroundCoverRect ?? Offset.zero & MediaQuery.sizeOf(context);
      _ringPainter
        ..ringGlobalY = origin.dy
        ..bgOffsetPx = Offset(origin.dx - bgRect.left, origin.dy - bgRect.top)
        ..bgRectWidth = math.max(1.0, bgRect.width)
        ..bgRectHeight = math.max(1.0, bgRect.height);
    }
  }

  bool get _reducedMotion => MediaQuery.disableAnimationsOf(context);
  bool get _tickerModeOn => TickerMode.valuesOf(context).enabled;

  bool get _shouldRunTimer =>
      widget.isAnimating && _lifecycleResumed && !_reducedMotion && _tickerModeOn;

  void _syncAnimation() {
    if (!mounted) return;
    final reduced = _reducedMotion;
    if (reduced && _introController.value < 1.0) {
      _introController.value = 1.0;
    }

    if (_shouldRunTimer) {
      _frameTimer ??= Timer.periodic(_frameTimerPeriod, (_) {
        if (!mounted) return;
        final dt = _frameTimerPeriod.inMicroseconds / 1000000.0;
        _virtualTime += dt * widget.animationSpeed.clamp(0.0, 8.0);
        _ringPainter.time = _virtualTime;
        _syncBackgroundMapping();
        _framePulse.emitFrame();
      });
    } else if (_frameTimer != null) {
      _frameTimer?.cancel();
      _frameTimer = null;
    }

    if (widget.endBehavior == HolographicEndBehavior.fadeOut) {
      final target = widget.isAnimating ? 1.0 : 0.0;
      if (reduced) {
        _introController.stop();
        _introController.value = target;
      } else {
        final runningTarget = _introController.status == AnimationStatus.forward
            ? 1.0
            : (_introController.status == AnimationStatus.reverse ? 0.0 : _introController.value);
        if (runningTarget != target) {
          if (target == 1.0) {
            _introController.forward();
          } else {
            _introController.reverse();
          }
        }
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant HolographicChargingRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.introDuration != widget.introDuration) {
      _introController.duration = widget.introDuration;
    }
    if (oldWidget.introTrigger != widget.introTrigger) {
      _initIntro();
    }
    if (oldWidget.targetFrameRate != widget.targetFrameRate && _frameTimer != null) {
      _frameTimer?.cancel();
      _frameTimer = null;
    }
    _syncAnimation();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycleResumed = state == AppLifecycleState.resumed;
    _syncAnimation();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _frameTimer?.cancel();
    _frameTimer = null;
    _introCurve.dispose();
    _introController.dispose();
    _framePulse.dispose();
    _ringPainter.disposeResources();
    _fallbackTexture?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _syncAnimation();
    final side = widget.size;
    final gradColors = widget.pageGradientColors;
    _syncBackgroundMapping();

    final screenH = math.max(1.0, MediaQuery.sizeOf(context).height);
    final gradRect =
        widget.pageGradientRect ??
        widget.backgroundCoverRect ??
        Rect.fromLTWH(0, 0, MediaQuery.sizeOf(context).width, screenH);

    _ringPainter
      ..texture = widget.backgroundImage
      ..hasTextureOverride = widget.backgroundImage != null
      ..progress = widget.progress.clamp(0.0, 1.0)
      ..intensity = widget.intensity
      ..refractionStrength = widget.refractionStrength
      ..dispersionStrength = widget.dispersionStrength
      ..iridescenceStrength = widget.iridescenceStrength
      ..glowStrength = widget.glowStrength
      ..waveAmp = widget.waveAmp
      ..particleDensity = widget.particleDensity
      ..ringScaleFactor = widget.ringScaleFactor
      ..backgroundMode = widget.backgroundMode
      ..bgMixMax = widget.bgMixMax
      ..gradTopColor = gradColors != null && gradColors.isNotEmpty ? gradColors[0] : Colors.black
      ..gradMidColor = gradColors != null && gradColors.length > 1
          ? gradColors[1]
          : (gradColors?.firstOrNull ?? Colors.black)
      ..gradBotColor = gradColors != null && gradColors.length > 2
          ? gradColors[2]
          : (gradColors?.lastOrNull ?? Colors.black)
      ..gradRangeTop = gradRect.top
      ..gradRangeHeight = gradRect.height.clamp(1.0, double.infinity)
      ..time = _virtualTime;

    Widget visual = RepaintBoundary(
      child: CustomPaint(
        key: holographicChargingRingPaintKey,
        painter: _ringPainter,
        size: Size.square(side),
      ),
    );

    if (widget.onTap != null) {
      visual = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: visual,
      );
    }

    visual = SizedBox(key: _boxKey, width: side, height: side, child: visual);
    visual = KeyedSubtree(key: holographicChargingRingKey, child: visual);

    final label = widget.semanticsLabel;
    return Semantics(
      label: label,
      button: widget.onTap != null,
      enabled: label != null || widget.onTap != null,
      onTap: widget.onTap,
      child: ExcludeSemantics(child: visual),
    );
  }
}

/// CustomPainter rendering the GLSL ring with pre-cached uniform slots and
/// per-frame precomputed time uniforms (no per-pixel time trig in GLSL).
class HolographicRingPainter extends CustomPainter {
  HolographicRingPainter({required Listenable repaint, this.introValueProvider})
    : super(repaint: repaint);

  final double Function()? introValueProvider;

  ui.FragmentShader? _shader;
  ui.FragmentShader? get shader => _shader;
  set shader(ui.FragmentShader? value) {
    if (identical(_shader, value)) return;
    _shader?.dispose();
    _shader = value;
    _bindings = value == null ? null : _RingShaderBindings(value);
  }

  _RingShaderBindings? _bindings;
  ui.Image? fallbackTexture;

  ui.Image? texture;
  bool hasTextureOverride = true;
  bool shaderLoadFailed = false;

  double time = 0;
  double progress = 0;
  double intensity = 1;
  double refractionStrength = 1;
  double dispersionStrength = 1;
  double iridescenceStrength = 1;
  double glowStrength = 1;
  double waveAmp = 1;
  double particleDensity = 1;
  double ringScaleFactor = 1;
  double bgMixMax = 0.88;
  double gradRangeTop = 0;
  double gradRangeHeight = 800;
  double ringGlobalY = 0;
  Offset bgOffsetPx = Offset.zero;
  double bgRectWidth = 400;
  double bgRectHeight = 800;
  HolographicBackgroundMode backgroundMode = HolographicBackgroundMode.canvasImage;
  Color gradTopColor = Colors.black;
  Color gradMidColor = Colors.black;
  Color gradBotColor = Colors.black;

  /// Counts actual executed `paint()` calls (useful for measuring real render FPS).
  int paintedFrameCount = 0;
  void Function(int total)? onPaintFrame;

  bool get isUsingShader => _shader != null && _bindings != null;

  final Paint _shaderPaint = Paint()..isAntiAlias = false;
  bool _disposed = false;

  static double _smoothstep(double a, double b, double x) {
    final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
  }

  static (double, double, double) _halfVector(double phi, double lz) {
    final lx = math.cos(phi);
    final ly = math.sin(phi);
    // L = normalize(lx, ly, lz); H = normalize(L + (0,0,1)).
    final lLen = math.sqrt(lx * lx + ly * ly + lz * lz);
    final hlx = lx / lLen;
    final hly = ly / lLen;
    final hlz = lz / lLen + 1.0;
    final hLen = math.sqrt(hlx * hlx + hly * hly + hlz * hlz);
    return (hlx / hLen, hly / hLen, hlz / hLen);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (_disposed) return;
    paintedFrameCount++;
    onPaintFrame?.call(paintedFrameCount);
    final s = _shader;
    final b = _bindings;
    final fallback = fallbackTexture;
    if (s == null || b == null || (texture == null && fallback == null)) {
      _paintStaticFallback(canvas, size);
      return;
    }

    final tex = texture ?? fallback!;
    b.bindTexture(tex);
    final hasTex = texture != null && hasTextureOverride ? 1.0 : 0.0;
    final canvasW = size.width;
    final canvasH = size.height;

    final t = time;
    // Precompute per-frame time quantities once on CPU instead of per pixel on GPU.
    final phi1 = 0.21 + 0.06 * math.sin(0.27 * t);
    final phi2 = 2.757 + 0.075 * math.sin(0.23 * t + 1.4);
    final phiBlue = -0.40 + 0.06 * math.sin(0.19 * t + 2.2);
    final phiViolet = 5.22 + 0.07 * math.sin(0.21 * t + 0.6);
    final phiShoulder = 0.92 + 0.04 * math.sin(0.23 * t);
    final phiVioletLeft = 3.30 + 0.05 * math.sin(0.19 * t);
    final phiPink = 3.56 + 0.10 * math.sin(0.17 * t);

    // Standing-wave angular harmonics A_n cos(n*theta) + B_n sin(n*theta).
    final w2 = math.cos(0.37 * t);
    final w3 = math.sin(0.51 * t + 0.6);
    final w5 = math.sin(0.79 * t + 1.7);
    final wa = waveAmp;
    final a2c = wa * 0.0048 * math.cos(0.35) * w2;
    final b2s = -wa * 0.0048 * math.sin(0.35) * w2;
    final a3c = wa * 0.0032 * math.sin(1.2) * w3;
    final b3s = wa * 0.0032 * math.cos(1.2) * w3;
    final a5c = wa * 0.0016 * math.cos(0.6) * w5;
    final b5s = wa * 0.0016 * math.sin(0.6) * w5;

    final rMain = 0.292 + 0.010 * math.sin(0.43 * t + 0.2) + 0.006 * math.sin(1.07 * t);
    final breath = 0.86 + 0.14 * math.sin(1.05 * t + 0.4 * math.sin(0.37 * t));
    final rRingGlow = 0.30 + 0.02 * math.sin(0.41 * t);

    b.canvasSize.set(canvasW, canvasH);
    b.ringCenter.set(canvasW * 0.5, canvasH * 0.5);
    b.ringScale.set(math.min(canvasW, canvasH) * ringScaleFactor);
    b.texSize.set(math.max(1, tex.width).toDouble(), math.max(1, tex.height).toDouble());
    b.intro.set((introValueProvider?.call() ?? 1.0).clamp(0.0, 1.0));
    b.intensity.set(intensity);
    b.refraction.set(refractionStrength);
    b.dispersion.set(dispersionStrength);
    b.iridescence.set(iridescenceStrength);
    b.glow.set(glowStrength);
    b.bgMode.set(backgroundMode == HolographicBackgroundMode.pageGradientBlend ? 1.0 : 0.0);
    b.hasTexture.set(hasTex);
    b.gradTopColor.set(gradTopColor.r, gradTopColor.g, gradTopColor.b, 1.0);
    b.gradMidColor.set(gradMidColor.r, gradMidColor.g, gradMidColor.b, 1.0);
    b.gradBotColor.set(gradBotColor.r, gradBotColor.g, gradBotColor.b, 1.0);
    b.gradRange.set(gradRangeTop, math.max(1.0, gradRangeHeight));
    b.bgOffsetPx.set(bgOffsetPx.dx, bgOffsetPx.dy);
    b.bgRectSize.set(math.max(1.0, bgRectWidth), math.max(1.0, bgRectHeight));
    b.ringGlobalY.set(ringGlobalY);
    b.bgMixMax.set(bgMixMax);
    b.particleDensity.set(particleDensity);
    b.progress.set(progress.clamp(0.0, 1.0));

    // New precomputed optical uniforms.
    b.lobes1.set(phi1, phi2, phiBlue, phiViolet);
    b.lobes2.set(phiShoulder, phiVioletLeft, phiPink, t * 0.055);
    b.wobA.set(a2c, b2s, a3c, b3s);
    b.wobB.set(a5c, b5s, 0.50 * math.cos(0.62 * t), rMain);
    b.finePhase.set(-math.pi * 2.0 * 0.31 * t, rRingGlow, breath, -t * 0.45);

    const life = 3.2;
    for (var k = 0; k < 4; k++) {
      final pk = (t / life + k * 0.25 + 0.06) % 1.0;
      final rk = 0.202 + (0.435 - 0.202) * pk + (k - 1.5) * 0.006;
      final wk = 0.0066 + (0.0104 - 0.0066) * pk;
      final env = _smoothstep(0.0, 0.14, pk) * (1.0 - _smoothstep(0.58, 1.0, pk));
      final wobFactor = 0.75 + 0.45 * pk;
      switch (k) {
        case 0:
          b.p0.set(rk, 1.0 / wk, env, wobFactor);
          break;
        case 1:
          b.p1.set(rk, 1.0 / wk, env, wobFactor);
          break;
        case 2:
          b.p2.set(rk, 1.0 / wk, env, wobFactor);
          break;
        case 3:
          b.p3.set(rk, 1.0 / wk, env, wobFactor);
          break;
      }
    }

    final driftPhase = t * 0.5;
    b.particleDrift.set(
      math.cos(driftPhase) * 0.003 * ringScaleFactor * 3.0,
      math.sin(driftPhase * 0.87) * 0.003 * ringScaleFactor * 3.0,
    );
    b.particleTime.set(t);

    final h1 = _halfVector(phi1, 1.35);
    final h2 = _halfVector(2.757, 1.55);
    b.half1.set(h1.$1, h1.$2, h1.$3, 0.0);
    b.half2.set(h2.$1, h2.$2, h2.$3, 0.0);

    _shaderPaint.shader = s;
    canvas.drawRect(Offset.zero & size, _shaderPaint);
  }

  void _paintStaticFallback(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final outerR = size.shortestSide * 0.43;
    final innerR = size.shortestSide * 0.18;
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = outerR - innerR
      ..shader = ui.Gradient.sweep(
        center,
        const [
          Color(0x553FA8FF),
          Color(0xCC8AE4FF),
          Color(0x668B78FF),
          Color(0x66303A88),
          Color(0xAA4F9BFF),
          Color(0x553FA8FF),
        ],
        const [0.0, 0.2, 0.4, 0.65, 0.85, 1.0],
      );
    canvas.drawCircle(center, (outerR + innerR) * 0.5, ringPaint);
    canvas.drawCircle(
      center,
      innerR + 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xAAE6F8FF),
    );
  }

  @override
  bool shouldRepaint(covariant HolographicRingPainter oldDelegate) => true;

  void disposeResources() {
    _disposed = true;
    _shader?.dispose();
    _shader = null;
  }
}

class _FramePulseNotifier extends ChangeNotifier {
  void emitFrame() => notifyListeners();
}

/// Named, cached uniform slots: zero map lookups and zero per-frame allocations.
class _RingShaderBindings {
  _RingShaderBindings(this.shader)
    : canvasSize = shader.getUniformVec2('u_canvasSize'),
      ringCenter = shader.getUniformVec2('u_ringCenter'),
      ringScale = shader.getUniformFloat('u_ringScale'),
      texSize = shader.getUniformVec2('u_texSize'),
      intro = shader.getUniformFloat('u_intro'),
      intensity = shader.getUniformFloat('u_intensity'),
      refraction = shader.getUniformFloat('u_refraction'),
      dispersion = shader.getUniformFloat('u_dispersion'),
      iridescence = shader.getUniformFloat('u_iridescence'),
      glow = shader.getUniformFloat('u_glow'),
      bgMode = shader.getUniformFloat('u_bgMode'),
      hasTexture = shader.getUniformFloat('u_hasTexture'),
      gradTopColor = shader.getUniformVec4('u_gradTopColor'),
      gradMidColor = shader.getUniformVec4('u_gradMidColor'),
      gradBotColor = shader.getUniformVec4('u_gradBotColor'),
      gradRange = shader.getUniformVec2('u_gradRange'),
      bgOffsetPx = shader.getUniformVec2('u_bgOffsetPx'),
      bgRectSize = shader.getUniformVec2('u_bgRectSize'),
      ringGlobalY = shader.getUniformFloat('u_ringGlobalY'),
      bgMixMax = shader.getUniformFloat('u_bgMixMax'),
      particleDensity = shader.getUniformFloat('u_particleDensity'),
      progress = shader.getUniformFloat('u_progress'),
      lobes1 = shader.getUniformVec4('u_lobes1'),
      lobes2 = shader.getUniformVec4('u_lobes2'),
      wobA = shader.getUniformVec4('u_wobA'),
      wobB = shader.getUniformVec4('u_wobB'),
      p0 = shader.getUniformVec4('u_packet0'),
      p1 = shader.getUniformVec4('u_packet1'),
      p2 = shader.getUniformVec4('u_packet2'),
      p3 = shader.getUniformVec4('u_packet3'),
      finePhase = shader.getUniformVec4('u_finePhase'),
      particleTime = shader.getUniformFloat('u_particleTime'),
      particleDrift = shader.getUniformVec2('u_particleDrift'),
      half1 = shader.getUniformVec4('u_half1'),
      half2 = shader.getUniformVec4('u_half2'),
      _samplerIndex = shader.getImageSampler('u_texture').shaderIndex;

  final ui.FragmentShader shader;
  final ui.UniformVec2Slot canvasSize;
  final ui.UniformVec2Slot ringCenter;
  final ui.UniformFloatSlot ringScale;
  final ui.UniformVec2Slot texSize;
  final ui.UniformFloatSlot intro;
  final ui.UniformFloatSlot intensity;
  final ui.UniformFloatSlot refraction;
  final ui.UniformFloatSlot dispersion;
  final ui.UniformFloatSlot iridescence;
  final ui.UniformFloatSlot glow;
  final ui.UniformFloatSlot bgMode;
  final ui.UniformFloatSlot hasTexture;
  final ui.UniformVec4Slot gradTopColor;
  final ui.UniformVec4Slot gradMidColor;
  final ui.UniformVec4Slot gradBotColor;
  final ui.UniformVec2Slot gradRange;
  final ui.UniformVec2Slot bgOffsetPx;
  final ui.UniformVec2Slot bgRectSize;
  final ui.UniformFloatSlot ringGlobalY;
  final ui.UniformFloatSlot bgMixMax;
  final ui.UniformFloatSlot particleDensity;
  final ui.UniformFloatSlot progress;
  final ui.UniformVec4Slot lobes1;
  final ui.UniformVec4Slot lobes2;
  final ui.UniformVec4Slot wobA;
  final ui.UniformVec4Slot wobB;
  final ui.UniformVec4Slot p0;
  final ui.UniformVec4Slot p1;
  final ui.UniformVec4Slot p2;
  final ui.UniformVec4Slot p3;
  final ui.UniformVec4Slot finePhase;
  final ui.UniformFloatSlot particleTime;
  final ui.UniformVec2Slot particleDrift;
  final ui.UniformVec4Slot half1;
  final ui.UniformVec4Slot half2;
  final int _samplerIndex;

  ui.Image? boundTexture;

  void bindTexture(ui.Image image) {
    if (identical(boundTexture, image)) return;
    shader.setImageSampler(_samplerIndex, image, filterQuality: FilterQuality.low);
    boundTexture = image;
  }
}
