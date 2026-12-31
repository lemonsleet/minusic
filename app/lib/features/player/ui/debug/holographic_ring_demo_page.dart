import 'dart:async';
import 'dart:ui' as ui;

// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:holographic_ring/holographic_ring.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/player/ui/debug/holographic_demo_backgrounds.dart';
import 'package:minusic/ui/ui.dart';

/// Standalone parameter-controlled Demo for [HolographicRing].
/// Used only by `lib/main_ring_demo.dart`, never mounted by the production app.
class HolographicRingDemoPage extends StatefulWidget {
  const HolographicRingDemoPage({super.key});

  static const bool cleanStart = bool.fromEnvironment('RING_DEMO_CLEAN');
  static const bool hideChrome = bool.fromEnvironment('RING_DEMO_HIDE_CHROME');
  static const int initialBg = int.fromEnvironment('RING_DEMO_BG');
  static const String _initialTimeRaw = String.fromEnvironment('RING_DEMO_TIME', defaultValue: '0');
  static final double initialTime = double.tryParse(_initialTimeRaw) ?? 0.0;
  static const bool fixedTime = bool.fromEnvironment('RING_DEMO_FIXED');

  @override
  State<HolographicRingDemoPage> createState() => _HolographicRingDemoPageState();
}

class _HolographicRingDemoPageState extends State<HolographicRingDemoPage> {
  List<ui.Image>? _backgrounds;
  Object? _bgError;

  int _bgIndex = HolographicRingDemoPage.initialBg;
  bool _isAnimating = !HolographicRingDemoPage.fixedTime;
  HolographicEndBehavior _endBehavior = HolographicEndBehavior.freeze;

  double _refraction = 1.0;
  double _dispersion = 1.0;
  double _iridescence = 1.0;
  double _glow = 1.0;
  double _intensity = 1.0;
  double _animationSpeed = 1.0;
  double _sizeFactor = 1.0;
  double _targetFps = 30.0;
  double _introTriggerCount = 0;
  bool _panelVisible = !HolographicRingDemoPage.cleanStart;
  bool _cleanMode = HolographicRingDemoPage.cleanStart || HolographicRingDemoPage.hideChrome;
  bool _reducedMotionOverride = false;
  late final RhythmController _rhythm = RhythmController()..useSynthetic(bpm: 120);
  bool _rhythmOff = false;
  HolographicRhythmMode _rhythmMode = HolographicRhythmMode.smoothTempo;
  double _rhythmBpm = 120;

  Timer? _statsTimer;
  final List<double> _recentRasterMs = <double>[];
  int _shaderPaintsWindow = 0;
  int _measuredShaderFps = 0;
  double _rasterP50 = 0;
  double _rasterP90 = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addTimingsCallback(_onTimings);
    _syncStatsTimer();
    HolographicDemoBackgrounds.generateAll()
        .then((images) {
          if (!mounted) {
            for (final im in images) {
              im.dispose();
            }
            return;
          }
          setState(() => _backgrounds = images);
        })
        .catchError((Object e) {
          if (mounted) setState(() => _bgError = e);
        });
  }

  void _onTimings(List<ui.FrameTiming> timings) {
    if (!mounted || !_panelVisible) return;
    var count = 0;
    for (final ft in timings) {
      final rMs = ft.rasterDuration.inMicroseconds / 1000.0;
      if (rMs > 0.001) {
        _recentRasterMs.add(rMs);
        count++;
      }
    }
    if (count > 0) {
      if (_recentRasterMs.length > 180) {
        _recentRasterMs.removeRange(0, _recentRasterMs.length - 180);
      }
    }
  }

  void _syncStatsTimer() {
    final shouldRun = _panelVisible && !_cleanMode;
    if (shouldRun && _statsTimer == null) {
      _shaderPaintsWindow = 0;
      _recentRasterMs.clear();
      _statsTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        final sorted = List<double>.from(_recentRasterMs)..sort();
        final p50 = sorted.isEmpty ? 0.0 : sorted[sorted.length ~/ 2];
        final p90 = sorted.isEmpty
            ? 0.0
            : sorted[(sorted.length * 0.9).floor().clamp(0, sorted.length - 1)];
        setState(() {
          _measuredShaderFps = _shaderPaintsWindow;
          _rasterP50 = p50;
          _rasterP90 = p90;
          _shaderPaintsWindow = 0;
        });
      });
    } else if (!shouldRun && _statsTimer != null) {
      _statsTimer?.cancel();
      _statsTimer = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeTimingsCallback(_onTimings);
    _statsTimer?.cancel();
    _rhythm.dispose();
    final list = _backgrounds;
    if (list != null) {
      for (final im in list) {
        im.dispose();
      }
    }
    super.dispose();
  }

  void _resetDefaults() {
    setState(() {
      _refraction = 1.0;
      _dispersion = 1.0;
      _iridescence = 1.0;
      _glow = 1.0;
      _intensity = 1.0;
      _animationSpeed = 1.0;
      _sizeFactor = 1.0;
      _targetFps = 30.0;
    });
  }

  void _setPanelVisible(bool visible) {
    setState(() {
      _panelVisible = visible;
      if (visible) _cleanMode = false;
      _syncStatsTimer();
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final images = _backgrounds;
    final useNoTexture = _bgIndex >= 4;
    final uiImage = (images != null && !useNoTexture && _bgIndex < images.length)
        ? images[_bgIndex]
        : null;
    final bgReady = _bgIndex >= 4 || images != null;

    final ringSize = screenSize.width * _sizeFactor;
    final ring = HolographicRing(
      backgroundImage: uiImage,
      rhythm: _rhythmOff ? null : _rhythm,
      rhythmMode: _rhythmMode,
      rhythmAmount: 1.0,
      size: ringSize,
      progress: 0.56,
      initialTime: HolographicRingDemoPage.initialTime,
      introTrigger: _introTriggerCount.round(),
      isAnimating: _isAnimating && !HolographicRingDemoPage.fixedTime,
      animationSpeed: _animationSpeed,
      intensity: _intensity,
      targetFrameRate: _targetFps,
      onShaderFramePainted: (_) {
        _shaderPaintsWindow++;
      },
      refractionStrength: _refraction,
      dispersionStrength: _dispersion,
      iridescenceStrength: _iridescence,
      glowStrength: _glow,
      endBehavior: _endBehavior,
      backgroundMode: HolographicBackgroundMode.canvasImage,
      backgroundCoverRect: Offset.zero & screenSize,
      semanticsLabel: '全息玻璃充电环演示',
    );

    final content = MediaQuery(
      data: _reducedMotionOverride
          ? MediaQuery.of(context).copyWith(disableAnimations: true)
          : MediaQuery.of(context),
      child: ColoredBox(
        color: const Color(0xFF10141C),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (uiImage != null)
              Positioned.fill(
                child: RawImage(
                  image: uiImage,
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  filterQuality: FilterQuality.low,
                ),
              ),
            if (!bgReady)
              Positioned(
                top: 120,
                child: Text(
                  _bgError == null ? '正在生成高细节测试背景…' : '背景生成失败：$_bgError',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ),
            Center(child: ring),
            if (!_cleanMode && !_panelVisible)
              Positioned(
                top: MediaQuery.viewPaddingOf(context).top + 10,
                right: 12,
                child: SafeArea(
                  child: UiButton(
                    label: '调参面板',
                    variant: UiButtonVariant.secondary,
                    minHeight: 36,
                    onPressed: () => _setPanelVisible(true),
                  ),
                ),
              ),
            if (_panelVisible && !_cleanMode)
              Positioned(
                left: 10,
                right: 10,
                bottom: MediaQuery.viewPaddingOf(context).bottom + 8,
                child: _buildControlPanel(screenSize),
              ),
            if (_cleanMode)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onDoubleTap: () => _setPanelVisible(true),
                ),
              ),
          ],
        ),
      ),
    );

    return PopScope(
      canPop: !_cleanMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _cleanMode && mounted) _setPanelVisible(true);
      },
      child: Scaffold(backgroundColor: const Color(0xFF10141C), body: content),
    );
  }

  Widget _buildControlPanel(Size screenSize) {
    final panelH = (screenSize.height * 0.44).clamp(260.0, 390.0);
    return Material(
      color: const Color(0xE6141B26),
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Container(
        height: panelH,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white24, width: 1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '着色器 ${_measuredShaderFps.toString()}fps · 光栅p50 ${_rasterP50.toStringAsFixed(2)}ms p90 ${_rasterP90.toStringAsFixed(2)}ms',
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                  UiButton(
                    label: '重置',
                    variant: UiButtonVariant.text,
                    minHeight: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    onPressed: _resetDefaults,
                  ),
                  UiButton(
                    label: '纯净视图',
                    variant: UiButtonVariant.text,
                    minHeight: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    onPressed: () {
                      _cleanMode = true;
                      _setPanelVisible(false);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),
              UiSegmentedCapsule<double>(
                value: _targetFps,
                segments: const [
                  UiSegment(value: 30.0, label: '30帧省电'),
                  UiSegment(value: 45.0, label: '45帧均衡'),
                  UiSegment(value: 60.0, label: '60帧高刷'),
                ],
                onChanged: (v) => setState(() => _targetFps = v),
                semanticLabel: '动画帧率上限',
              ),
              const SizedBox(height: 8),
              const Text(
                '节拍律动（RhythmController · 模拟鼓机）',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  UiButton(
                    label: '律动：关闭',
                    variant: UiButtonVariant.secondary,
                    selected: _rhythmOff,
                    minHeight: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    onPressed: () => setState(() => _rhythmOff = true),
                  ),
                  UiButton(
                    label: '变速呼吸',
                    variant: UiButtonVariant.secondary,
                    selected: !_rhythmOff && _rhythmMode == HolographicRhythmMode.smoothTempo,
                    minHeight: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    onPressed: () => setState(() {
                      _rhythmOff = false;
                      _rhythmMode = HolographicRhythmMode.smoothTempo;
                    }),
                  ),
                  UiButton(
                    label: '鼓点波纹',
                    variant: UiButtonVariant.secondary,
                    selected: !_rhythmOff && _rhythmMode == HolographicRhythmMode.beatWave,
                    minHeight: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    onPressed: () => setState(() {
                      _rhythmOff = false;
                      _rhythmMode = HolographicRhythmMode.beatWave;
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              UiSegmentedCapsule<double>(
                value: _rhythmBpm,
                segments: const [
                  UiSegment(value: 90.0, label: '90 BPM'),
                  UiSegment(value: 120.0, label: '120 BPM'),
                  UiSegment(value: 160.0, label: '160 BPM'),
                ],
                onChanged: (v) => setState(() {
                  _rhythmBpm = v;
                  _rhythm.useSynthetic(bpm: v);
                }),
                semanticLabel: '模拟鼓机 BPM',
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < HolographicDemoBackgrounds.labels.length; i++)
                    UiButton(
                      label: HolographicDemoBackgrounds.labels[i].substring(0, 3),
                      variant: UiButtonVariant.secondary,
                      selected: _bgIndex == i,
                      minHeight: 32,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      onPressed: () => setState(() => _bgIndex = i),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              _sliderRow('折射强度', _refraction, 0, 2.5, (v) => setState(() => _refraction = v)),
              _sliderRow('色散强度', _dispersion, 0, 3.0, (v) => setState(() => _dispersion = v)),
              _sliderRow('虹彩强度', _iridescence, 0, 2.5, (v) => setState(() => _iridescence = v)),
              _sliderRow('光晕强度', _glow, 0, 2.5, (v) => setState(() => _glow = v)),
              _sliderRow('整体强度', _intensity, 0, 2.0, (v) => setState(() => _intensity = v)),
              _sliderRow(
                '动画速度',
                _animationSpeed,
                0.0,
                3.0,
                (v) => setState(() => _animationSpeed = v),
              ),
              _sliderRow('环形尺寸', _sizeFactor, 0.55, 1.12, (v) => setState(() => _sizeFactor = v)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  UiButton(
                    label: _isAnimating ? '暂停动画' : '播放动画',
                    icon: _isAnimating ? MinusicIcons.pause : MinusicIcons.play,
                    variant: UiButtonVariant.primary,
                    minHeight: 40,
                    onPressed: () => setState(() => _isAnimating = !_isAnimating),
                  ),
                  UiButton(
                    label: '重播入场',
                    variant: UiButtonVariant.secondary,
                    minHeight: 40,
                    onPressed: () => setState(() => _introTriggerCount += 1),
                  ),
                  UiButton(
                    label: '结束过渡：${_endBehavior == HolographicEndBehavior.freeze ? '冻结' : '淡出'}',
                    variant: UiButtonVariant.secondary,
                    minHeight: 40,
                    onPressed: () => setState(() {
                      _endBehavior = _endBehavior == HolographicEndBehavior.freeze
                          ? HolographicEndBehavior.fadeOut
                          : HolographicEndBehavior.freeze;
                    }),
                  ),
                  UiButton(
                    label: _reducedMotionOverride ? '减少动态：开' : '减少动态：关',
                    variant: UiButtonVariant.secondary,
                    minHeight: 40,
                    onPressed: () =>
                        setState(() => _reducedMotionOverride = !_reducedMotionOverride),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sliderRow(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        children: [
          SizedBox(
            width: 58,
            child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
          ),
          Expanded(
            child: UiSlider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              onChanged: onChanged,
              semanticLabel: label,
            ),
          ),
          SizedBox(
            width: 36,
            child: Text(
              value.toStringAsFixed(2),
              textAlign: TextAlign.end,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

class HolographicDemoApp extends StatelessWidget {
  const HolographicDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Ring Lab',
      theme: AppTheme.build(brightness: Brightness.dark),
      home: const HolographicRingDemoPage(),
    );
  }
}
