import 'dart:io';
import 'dart:math' as math;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/ui/icons.dart';

const navGradientKey = Key('nav-gradient');
const navShellKey = Key('nav-shell');
const navTabbarLayerKey = Key('nav-tabbar-layer');
const navLeftKey = Key('nav-left');
const navActiveBgKey = Key('nav-active-bg');
const navCenterKey = Key('nav-center');
const navRightKey = Key('nav-right');
const navDiscProgressKey = Key('nav-disc-progress');
const navDiscSurfaceKey = Key('nav-disc-surface');
const navDiscCoverKey = Key('nav-disc-cover');
const navPlayerButtonKey = Key('nav-player-button');
const vinylRotationKey = Key('vinyl-rotation');

/// Prototype geometry (docs/design/prototype.html, .nav / .disc / .disc-progress).
const double navShellWidth = 204;
const double navShellHeight = 58;
const double navShellRadius = 29;
const double navBottomGap = 12;
const double navSlotWidth = 72;
const double navSlotHeight = 58;
const double navActiveBgWidth = 66;
const double navActiveBgHeight = 52;
const double navActiveBgInset = 3;
const double navActiveBgRadius = 26;
const double navDiscSize = 56;
const double navDiscLeft = 74;
const double navDiscTop = -17;
const double navDiscCoverInset = 3;
const double navRingDiameter = 56;
const double navRingRadius = 26.5;
const Duration navSqueezeDuration = Duration(milliseconds: 620);
const double navRingTrackStroke = 3.6;
const double navRingProgressStroke = 2.6;
const int navSpinPeriodSeconds = 24;

/// Bottom navigation states (prototype .mode-tabbar / .mode-fab / .mode-player).
/// Settings hides the whole widget from [AppShell] instead of using a mode.
enum NavMode { tabbar, fab, player }

/// Shell silhouette: 204x58 plain capsule (radius 29), no cradle cut-out.
Path buildNavShellPath() {
  return Path()..addRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, navShellWidth, navShellHeight),
      const Radius.circular(navShellRadius),
    ),
  );
}

/// Active-background squeeze keyframes (DESIGN.md / MOTION.md, 620ms):
/// returns (translateX factor of the old->new delta, scaleX, scaleY) at
/// eased progress [t]. The disc itself never moves; the background squashes
/// under the disc's blank area and recovers at the target slot.
(double, double, double) navSqueezeKeyframe(double t) {
  const stops = <(double, double, double, double)>[
    (0.0, 1.0, 1.0, 1.0),
    (0.32, 0.725, 1.22, 0.78),
    (0.5, 0.5, 1.42, 0.52),
    (0.68, 0.275, 1.22, 0.78),
    (0.88, 0.0, 1.03, 0.97),
    (1.0, 0.0, 1.0, 1.0),
  ];
  final clamped = t.clamp(0.0, 1.0).toDouble();
  for (var i = 1; i < stops.length; i++) {
    if (clamped <= stops[i].$1) {
      final a = stops[i - 1];
      final b = stops[i];
      final f = (clamped - a.$1) / (b.$1 - a.$1);
      return (a.$2 + (b.$2 - a.$2) * f, a.$3 + (b.$3 - a.$3) * f, a.$4 + (b.$4 - a.$4) * f);
    }
  }
  return (0, 1, 1);
}

class FloatingNavBar extends StatefulWidget {
  const FloatingNavBar({
    super.key,
    required this.mode,
    required this.libraryActive,
    required this.mineActive,
    required this.hasTrack,
    required this.isPlaying,
    required this.isLoading,
    required this.isUnavailable,
    required this.onLibrary,
    required this.onMine,
    required this.onCenter,
    required this.trackTitle,
    this.artworkPath,
    this.progress = 0,
    this.showDisc = true,
  });

  final bool showDisc;
  final NavMode mode;
  final bool libraryActive;
  final bool mineActive;
  final bool hasTrack;
  final bool isPlaying;
  final bool isLoading;
  final bool isUnavailable;
  final VoidCallback onLibrary;
  final VoidCallback onMine;

  /// Tabbar/fab: enter Now Playing only (never starts/resumes playback).
  /// Player: toggle play/pause for the current track.
  final VoidCallback onCenter;
  final String trackTitle;
  final String? artworkPath;

  /// Playback progress 0..1 drawn as the progress ring around the mini vinyl.
  final double progress;

  @override
  State<FloatingNavBar> createState() => _FloatingNavBarState();
}

class _FloatingNavBarState extends State<FloatingNavBar> with SingleTickerProviderStateMixin {
  late final AnimationController _squeeze = AnimationController(
    vsync: this,
    duration: navSqueezeDuration,
  );
  double _squeezeDelta = 0;

  @override
  void didUpdateWidget(covariant FloatingNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasRoot = oldWidget.mode == NavMode.tabbar;
    final isRoot = widget.mode == NavMode.tabbar;
    if (wasRoot && isRoot && oldWidget.mineActive != widget.mineActive) {
      // Latest switch wins: cancel any in-flight squeeze and restart.
      _squeezeDelta = _activeBgLeft(oldWidget.mineActive) - _activeBgLeft(widget.mineActive);
      if (MediaQuery.disableAnimationsOf(context)) {
        _squeeze.value = 1;
      } else {
        _squeeze.forward(from: 0);
      }
    } else if (!isRoot) {
      _squeeze.stop();
      _squeeze.value = 1;
    }
  }

  @override
  void dispose() {
    _squeeze.dispose();
    super.dispose();
  }

  double _activeBgLeft(bool mine) =>
      mine ? navShellWidth - navActiveBgInset - navActiveBgWidth : navActiveBgInset;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;
    final material = theme.extension<AppMaterialStyle>()?.material ?? AppMaterial.standard;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final inPlayer = widget.mode == NavMode.player;
    final root = widget.mode == NavMode.tabbar;
    final shellColors = _shellColors(theme.brightness, material);
    final centerLabel = _centerLabel(l10n);
    final canTapCenter = inPlayer ? widget.hasTrack : true;
    final centerTap = canTapCenter ? widget.onCenter : null;
    final shellFade = reducedMotion ? Duration.zero : const Duration(milliseconds: 160);
    final slotMotion = reducedMotion ? Duration.zero : const Duration(milliseconds: 140);
    // Light active background: accent mixed 13% into the surface (DESIGN.md).
    final activeBgColor = Color.lerp(shellColors.fill, colors.accent, 0.13)!;

    return Stack(
      children: [
        if (root)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 106 + MediaQuery.viewPaddingOf(context).bottom,
            child: IgnorePointer(
              child: DecoratedBox(
                key: navGradientKey,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [colors.background.withValues(alpha: 0), colors.background],
                    stops: const [0, .72],
                  ),
                ),
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.only(bottom: navBottomGap + MediaQuery.viewPaddingOf(context).bottom),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: navShellWidth,
              // Include the protruding part of the 56dp disc (top:-17dp) in this
              // widget's bounds so the whole disc stays hit-testable.
              height: navShellHeight - navDiscTop,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    top: -navDiscTop,
                    width: navShellWidth,
                    height: navShellHeight,
                    child: IgnorePointer(
                      ignoring: !root,
                      child: ExcludeSemantics(
                        excluding: !root,
                        child: ExcludeFocus(
                          excluding: !root,
                          child: AnimatedOpacity(
                            key: navTabbarLayerKey,
                            opacity: root ? 1 : 0,
                            duration: shellFade,
                            curve: Curves.easeOut,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Positioned.fill(
                                  child: CustomPaint(
                                    key: navShellKey,
                                    painter: NavShellPainter(
                                      fillColor: shellColors.fill,
                                      strokeColor: shellColors.stroke,
                                    ),
                                  ),
                                ),
                                if (widget.libraryActive || widget.mineActive)
                                  Positioned(
                                    left: _activeBgLeft(widget.mineActive),
                                    top: navActiveBgInset,
                                    width: navActiveBgWidth,
                                    height: navActiveBgHeight,
                                    child: AnimatedBuilder(
                                      animation: _squeeze,
                                      builder: (context, child) {
                                        final t = const Cubic(
                                          0.45,
                                          0,
                                          0.25,
                                          1,
                                        ).transform(_squeeze.value);
                                        final (factor, scaleX, scaleY) = navSqueezeKeyframe(t);
                                        return Transform.translate(
                                          offset: Offset(_squeezeDelta * factor, 0),
                                          child: Transform(
                                            alignment: Alignment.bottomCenter,
                                            transform: Matrix4.diagonal3Values(scaleX, scaleY, 1),
                                            child: child,
                                          ),
                                        );
                                      },
                                      child: DecoratedBox(
                                        key: navActiveBgKey,
                                        decoration: BoxDecoration(
                                          color: activeBgColor,
                                          borderRadius: BorderRadius.circular(navActiveBgRadius),
                                        ),
                                      ),
                                    ),
                                  ),
                                Positioned(
                                  left: 0,
                                  top: 0,
                                  width: navSlotWidth,
                                  height: navSlotHeight,
                                  child: _NavTabButton(
                                    key: navLeftKey,
                                    label: l10n.navMusic,
                                    glyph: _NavGlyphType.music,
                                    active: widget.libraryActive,
                                    duration: slotMotion,
                                    onTap: root ? widget.onLibrary : null,
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  top: 0,
                                  width: navSlotWidth,
                                  height: navSlotHeight,
                                  child: _NavTabButton(
                                    key: navRightKey,
                                    label: l10n.navMine,
                                    glyph: _NavGlyphType.user,
                                    active: widget.mineActive,
                                    duration: slotMotion,
                                    onTap: root ? widget.onMine : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (widget.showDisc)
                    Positioned(
                      left: navDiscLeft,
                      top: 0,
                      width: navDiscSize,
                      height: navDiscSize,
                      child: _NavDiscButton(
                        semanticsKey: navCenterKey,
                        enabled: canTapCenter,
                        label: centerLabel,
                        onTap: centerTap,
                        mode: widget.mode,
                        hasTrack: widget.hasTrack,
                        isPlaying: widget.isPlaying,
                        isLoading: widget.isLoading,
                        isUnavailable: widget.isUnavailable,
                        artworkPath: widget.artworkPath,
                        trackTitle: widget.trackTitle,
                        progress: widget.progress,
                        reducedMotion: reducedMotion,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _centerLabel(AppLocalizations l10n) {
    if (widget.mode == NavMode.player) {
      if (!widget.hasTrack) return l10n.openPlayerEmpty;
      if (widget.isLoading) return l10n.loadingTrack(widget.trackTitle);
      if (widget.isUnavailable) return l10n.unavailableTrack(widget.trackTitle);
      return widget.isPlaying
          ? l10n.pauseTrack(widget.trackTitle)
          : l10n.playTrack(widget.trackTitle);
    }
    if (!widget.hasTrack) return l10n.openPlayerEmpty;
    return l10n.openPlayerForState(
      widget.trackTitle,
      widget.isPlaying ? l10n.nowPlaying : l10n.pausedState,
    );
  }
}

({Color fill, Color stroke}) _shellColors(Brightness brightness, AppMaterial material) {
  final dark = brightness == Brightness.dark;
  switch (material) {
    case AppMaterial.glass:
      return dark
          ? (fill: const Color(0xD61C252B), stroke: const Color(0x29FFFFFF))
          : (fill: const Color(0xD1FFFFFF), stroke: const Color(0xE6FFFFFF));
    case AppMaterial.neumorphic:
      return dark
          ? (fill: const Color(0xFF202B33), stroke: const Color(0xD9465863))
          : (fill: const Color(0xFFF2F7F9), stroke: const Color(0xD9BECACF));
    case AppMaterial.standard:
      return dark
          ? (fill: const Color(0xFA1C252B), stroke: const Color(0xD9465863))
          : (fill: const Color(0xFAFFFFFF), stroke: const Color(0xD9BECACF));
  }
}

/// Paints the 204x58 plain capsule: fill, hairline stroke and the design
/// shadow 0 16px 34px rgba(36,58,54,.22), 0 2px 8px rgba(36,58,54,.10).
class NavShellPainter extends CustomPainter {
  const NavShellPainter({
    required this.fillColor,
    required this.strokeColor,
    this.shadowColor = const Color(0x38243A36),
    this.shadowOffset = const Offset(0, 16),
    this.shadowSigma = 17,
  });

  final Color fillColor;
  final Color strokeColor;
  final Color shadowColor;
  final Offset shadowOffset;
  final double shadowSigma;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / navShellWidth;
    final sy = size.height / navShellHeight;
    canvas.save();
    if (sx != 1 || sy != 1) canvas.scale(sx, sy);
    final path = buildNavShellPath();
    canvas.save();
    canvas.translate(shadowOffset.dx, shadowOffset.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = shadowColor
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, shadowSigma),
    );
    canvas.restore();
    canvas.save();
    canvas.translate(0, 2);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x1A243A36)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.restore();
    canvas.drawPath(
      path,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant NavShellPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.shadowColor != shadowColor ||
      oldDelegate.shadowOffset != shadowOffset ||
      oldDelegate.shadowSigma != shadowSigma;
}

class _NavTabButton extends StatefulWidget {
  const _NavTabButton({
    super.key,
    required this.label,
    required this.glyph,
    required this.active,
    required this.duration,
    required this.onTap,
  });

  final String label;
  final _NavGlyphType glyph;
  final bool active;
  final Duration duration;
  final VoidCallback? onTap;

  @override
  State<_NavTabButton> createState() => _NavTabButtonState();
}

class _NavTabButtonState extends State<_NavTabButton> {
  var _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final enabled = widget.onTap != null;
    final foreground = widget.active ? colors.accentFg : colors.muted;
    return FocusableActionDetector(
      enabled: enabled,
      onShowFocusHighlight: (value) {
        if (_focused != value) setState(() => _focused = value);
      },
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onTap?.call();
            return null;
          },
        ),
      },
      child: Semantics(
        button: true,
        selected: widget.active,
        label: widget.label,
        onTap: widget.onTap,
        child: ExcludeSemantics(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: SizedBox(
              width: navSlotWidth,
              height: navSlotHeight,
              child: Center(
                child: Container(
                  width: navActiveBgWidth,
                  height: navActiveBgHeight,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(navActiveBgRadius),
                    border: _focused ? Border.all(color: colors.text, width: 2) : null,
                  ),
                  child: Center(
                    child: AnimatedScale(
                      scale: widget.active ? 1.05 : 1.0,
                      duration: widget.duration,
                      curve: Curves.easeOut,
                      child: _NavGlyph(type: widget.glyph, color: foreground, size: 24),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavDiscButton extends StatefulWidget {
  const _NavDiscButton({
    required this.semanticsKey,
    required this.enabled,
    required this.label,
    required this.onTap,
    required this.mode,
    required this.hasTrack,
    required this.isPlaying,
    required this.isLoading,
    required this.isUnavailable,
    required this.trackTitle,
    required this.progress,
    required this.reducedMotion,
    this.artworkPath,
  });

  final Key semanticsKey;
  final bool enabled;
  final String label;
  final VoidCallback? onTap;
  final NavMode mode;
  final bool hasTrack;
  final bool isPlaying;
  final bool isLoading;
  final bool isUnavailable;
  final String trackTitle;
  final String? artworkPath;
  final double progress;
  final bool reducedMotion;

  @override
  State<_NavDiscButton> createState() => _NavDiscButtonState();
}

class _NavDiscButtonState extends State<_NavDiscButton> {
  var _focused = false;

  @override
  Widget build(BuildContext context) {
    return FocusableActionDetector(
      enabled: widget.enabled,
      onShowFocusHighlight: (value) {
        if (_focused != value) setState(() => _focused = value);
      },
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onTap?.call();
            return null;
          },
        ),
      },
      child: Semantics(
        key: widget.semanticsKey,
        button: true,
        enabled: widget.enabled,
        label: widget.label,
        onTap: widget.onTap,
        child: widget.mode == NavMode.player
            ? _PlayerPlayPauseButton(
                isPlaying: widget.isPlaying,
                enabled: widget.enabled,
                reducedMotion: widget.reducedMotion,
                focused: _focused,
                onTap: widget.onTap,
              )
            : _VinylButton(
                mode: widget.mode,
                hasTrack: widget.hasTrack,
                isPlaying: widget.isPlaying,
                isLoading: widget.isLoading,
                isUnavailable: widget.isUnavailable,
                artworkPath: widget.artworkPath,
                trackTitle: widget.trackTitle,
                progress: widget.progress,
                reducedMotion: widget.reducedMotion,
                focused: _focused,
                onTap: widget.onTap,
              ),
      ),
    );
  }
}

/// Player-page bottom control: no mini vinyl, no cover, no progress ring —
/// only a solid accent play/pause button at the original disc anchor.
class _PlayerPlayPauseButton extends StatelessWidget {
  const _PlayerPlayPauseButton({
    required this.isPlaying,
    required this.enabled,
    required this.reducedMotion,
    required this.focused,
    required this.onTap,
  });

  final bool isPlaying;
  final bool enabled;
  final bool reducedMotion;
  final bool focused;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final motion = reducedMotion ? Duration.zero : const Duration(milliseconds: 140);
    final entryMotion = reducedMotion ? Duration.zero : const Duration(milliseconds: 180);
    return ExcludeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedOpacity(
          opacity: enabled ? 1 : 0.65,
          duration: motion,
          curve: Curves.easeOut,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: entryMotion,
            curve: Curves.easeOutCubic,
            builder: (context, t, child) => Opacity(
              opacity: t,
              child: Transform.scale(scale: 0.84 + 0.16 * t, child: child),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                AnimatedContainer(
                  key: navPlayerButtonKey,
                  width: navDiscSize,
                  height: navDiscSize,
                  duration: reducedMotion ? Duration.zero : const Duration(milliseconds: 160),
                  curve: Curves.easeOut,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.accent,
                    boxShadow: const [
                      BoxShadow(color: Color(0x47101418), blurRadius: 22, offset: Offset(0, 6)),
                    ],
                  ),
                  child: Center(
                    child: _NavGlyph(
                      type: isPlaying ? _NavGlyphType.pause : _NavGlyphType.play,
                      color: const Color(0xFFFFFFFF),
                      size: 24,
                    ),
                  ),
                ),
                if (focused)
                  Positioned(
                    left: -5,
                    top: -5,
                    width: navDiscSize + 10,
                    height: navDiscSize + 10,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: colors.text, width: 2),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VinylButton extends StatefulWidget {
  const _VinylButton({
    required this.mode,
    required this.hasTrack,
    required this.isPlaying,
    required this.isLoading,
    required this.isUnavailable,
    required this.trackTitle,
    required this.progress,
    required this.reducedMotion,
    required this.focused,
    required this.onTap,
    this.artworkPath,
  });

  final NavMode mode;
  final bool hasTrack;
  final bool isPlaying;
  final bool isLoading;
  final bool isUnavailable;
  final String trackTitle;
  final String? artworkPath;
  final double progress;
  final bool reducedMotion;
  final bool focused;
  final VoidCallback? onTap;

  @override
  State<_VinylButton> createState() => _VinylButtonState();
}

class _VinylButtonState extends State<_VinylButton>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: navSpinPeriodSeconds),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _VinylButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _sync();
    } else {
      _controller.stop();
    }
  }

  void _sync() {
    final reduced = widget.reducedMotion || MediaQuery.disableAnimationsOf(context);
    final shouldSpin =
        widget.hasTrack &&
        widget.isPlaying &&
        !widget.isLoading &&
        !widget.isUnavailable &&
        !reduced &&
        _controller.duration != null;
    if (shouldSpin) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;
    final elevated = widget.mode != NavMode.tabbar;
    final motion = widget.reducedMotion ? Duration.zero : const Duration(milliseconds: 140);
    final backgroundMotion = widget.reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 160);
    final trackColor = theme.brightness == Brightness.dark
        ? const Color(0xEB1C252B)
        : const Color(0xE0FFFFFF);
    final canTap = widget.onTap != null;
    // No page-background moat ring: the disc visibly rests ON TOP of the
    // plain capsule with a 2dp surface separator and soft drop shadow.
    final idle = !widget.hasTrack;
    final shadow = elevated
        ? const [BoxShadow(color: Color(0x47101418), blurRadius: 22, offset: Offset(0, 6))]
        : const [
            BoxShadow(color: Color(0x38243A36), blurRadius: 18, offset: Offset(0, 8)),
            BoxShadow(color: Color(0x1F243A36), blurRadius: 4, offset: Offset(0, 2)),
          ];

    return ExcludeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedOpacity(
          opacity: canTap ? 1 : 0.65,
          duration: motion,
          curve: Curves.easeOut,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Positioned(
                left: (navDiscSize - navRingDiameter) / 2,
                top: (navDiscSize - navRingDiameter) / 2,
                width: navRingDiameter,
                height: navRingDiameter,
                child: IgnorePointer(
                  child: CustomPaint(
                    key: navDiscProgressKey,
                    painter: NavProgressRingPainter(
                      progress: widget.progress,
                      trackColor: trackColor,
                      progressColor: colors.accent,
                      elevated: elevated,
                    ),
                  ),
                ),
              ),
              AnimatedContainer(
                key: navDiscSurfaceKey,
                width: navDiscSize,
                height: navDiscSize,
                duration: backgroundMotion,
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: idle ? colors.accentSoft : colors.vinyl,
                  border: Border.all(color: colors.surface, width: 2),
                  boxShadow: shadow,
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: Padding(
                        padding: const EdgeInsets.all(navDiscCoverInset),
                        child: AnimatedOpacity(
                          key: navDiscCoverKey,
                          opacity: 1,
                          duration: motion,
                          curve: Curves.easeOut,
                          child: ClipOval(
                            child: idle
                                ? _IdleMiniDiscFace(
                                    key: const Key('nav-idle-disc-face'),
                                    color: colors.accentFg,
                                  )
                                : AnimatedBuilder(
                                    animation: _controller,
                                    builder: (context, child) => Transform.rotate(
                                      key: vinylRotationKey,
                                      angle: _controller.value * math.pi * 2,
                                      child: child,
                                    ),
                                    child: _DiscArtwork(
                                      artworkPath: widget.artworkPath,
                                      fallbackColor: const Color(0xFFE8C39A),
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.focused)
                Positioned(
                  left: -5,
                  top: -5,
                  width: navDiscSize + 10,
                  height: navDiscSize + 10,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: colors.text, width: 2),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Non-black idle mini disc shown when there is no current track / queue:
/// theme accentSoft face, subtle concentric vinyl grooves and a Lucide music
/// glyph. Reads as a vinyl you can tap to start the library, not a black puck.
class _IdleMiniDiscFace extends StatelessWidget {
  const _IdleMiniDiscFace({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _IdleGroovePainter(color: color),
      child: Center(child: MinusicIcon(MinusicIcons.music, size: 20, color: color)),
    );
  }
}

class _IdleGroovePainter extends CustomPainter {
  _IdleGroovePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    for (final f in const [0.92, 0.78, 0.64]) {
      canvas.drawCircle(
        center,
        r * f,
        Paint()
          ..color = color.withValues(alpha: 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _IdleGroovePainter oldDelegate) => oldDelegate.color != color;
}

class _DiscArtwork extends StatelessWidget {
  const _DiscArtwork({required this.artworkPath, required this.fallbackColor});

  final String? artworkPath;
  final Color fallbackColor;

  @override
  Widget build(BuildContext context) {
    final path = artworkPath;
    if (path == null) return ColoredBox(color: fallbackColor, child: const SizedBox.expand());
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      cacheWidth: 168,
      cacheHeight: 168,
      errorBuilder: (context, error, stackTrace) =>
          ColoredBox(color: fallbackColor, child: const SizedBox.expand()),
    );
  }
}

/// Progress ring inside the 56dp disc: r=26.5, track 3.6dp, progress 2.6dp.
/// In floating (fab/player) states it carries the prototype's soft drop-shadow.
class NavProgressRingPainter extends CustomPainter {
  const NavProgressRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    this.elevated = false,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;
  final bool elevated;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final clamped = progress.clamp(0.0, 1.0).toDouble();
    final sweep = clamped * math.pi * 2;
    final rect = Rect.fromCircle(center: center, radius: navRingRadius);
    if (elevated) {
      final shadow = Paint()
        ..color = const Color(0x2E101418)
        ..style = PaintingStyle.stroke
        ..strokeWidth = navRingTrackStroke
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
      canvas.save();
      canvas.translate(0, 1);
      canvas.drawCircle(center, navRingRadius, shadow);
      if (sweep > 0) {
        shadow
          ..strokeWidth = navRingProgressStroke
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(rect, -math.pi / 2, sweep, false, shadow);
      }
      canvas.restore();
    }
    canvas.drawCircle(
      center,
      navRingRadius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = navRingTrackStroke,
    );
    if (sweep <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = progressColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = navRingProgressStroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant NavProgressRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.progressColor != progressColor ||
      oldDelegate.elevated != elevated;
}

enum _NavGlyphType { music, user, play, pause }

class _NavGlyph extends StatelessWidget {
  const _NavGlyph({required this.type, required this.color, required this.size});

  final _NavGlyphType type;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _NavGlyphPainter(type: type, color: color),
        ),
      ),
    );
  }
}

/// Stroke icons matching the prototype's 24x24, 1.5dp round-cap/join paths.
class _NavGlyphPainter extends CustomPainter {
  const _NavGlyphPainter({required this.type, required this.color});

  final _NavGlyphType type;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.save();
    canvas.scale(scale, scale);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    switch (type) {
      case _NavGlyphType.music:
        final stem = Path()
          ..moveTo(9, 18)
          ..lineTo(9, 5)
          ..lineTo(21, 3)
          ..lineTo(21, 16)
          ..moveTo(9, 9)
          ..lineTo(21, 7);
        canvas.drawPath(stem, paint);
        final heads = Path()
          ..addOval(Rect.fromCircle(center: const Offset(6, 18), radius: 3))
          ..addOval(Rect.fromCircle(center: const Offset(18, 16), radius: 3));
        canvas.drawPath(heads, paint);
      case _NavGlyphType.user:
        final shoulders = Path()
          ..moveTo(20, 21)
          ..arcToPoint(const Offset(4, 21), radius: const Radius.circular(8), clockwise: false);
        canvas.drawPath(shoulders, paint);
        canvas.drawCircle(const Offset(12, 8), 5, paint);
      case _NavGlyphType.play:
        final triangle = Path()
          ..moveTo(8, 5)
          ..lineTo(19, 12)
          ..lineTo(8, 19)
          ..close();
        canvas.drawPath(triangle, paint);
      case _NavGlyphType.pause:
        canvas.drawLine(const Offset(9, 5), const Offset(9, 19), paint);
        canvas.drawLine(const Offset(15, 5), const Offset(15, 19), paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _NavGlyphPainter oldDelegate) =>
      oldDelegate.type != type || oldDelegate.color != color;
}
