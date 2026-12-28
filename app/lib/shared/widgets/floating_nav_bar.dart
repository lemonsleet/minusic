import 'dart:io';
import 'dart:math' as math;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';

const navShellKey = Key('nav-shell');
const navTabbarLayerKey = Key('nav-tabbar-layer');
const navLeftKey = Key('nav-left');
const navLeftCapsuleKey = Key('nav-left-capsule');
const navCenterKey = Key('nav-center');
const navRightKey = Key('nav-right');
const navRightCapsuleKey = Key('nav-right-capsule');
const navDiscProgressKey = Key('nav-disc-progress');
const navDiscSurfaceKey = Key('nav-disc-surface');
const navDiscCoverKey = Key('nav-disc-cover');
const navPlayerButtonKey = Key('nav-player-button');
const vinylRotationKey = Key('vinyl-rotation');

/// Prototype geometry (docs/design/prototype.html, .nav / .disc / .disc-progress).
const double navShellWidth = 208;
const double navShellHeight = 62;
const double navBottomGap = 12;
const double navSlotWidth = 56;
const double navSlotHeight = 48;
const double navSlotTop = 7;
const double navSlotInset = 8;
const double navCapsuleWidth = 44;
const double navCapsuleHeight = 34;
const double navDiscSize = 56;
const double navDiscLeft = 76;
const double navDiscTop = -28;
const double navDiscCoverInset = 4;
const double navRingDiameter = 76;
const double navRingRadius = 30.5;
const double navRingTrackStroke = 3.6;
const double navRingProgressStroke = 2.6;
const int navSpinPeriodSeconds = 24;

/// Bottom navigation states (prototype .mode-tabbar / .mode-fab / .mode-player).
/// Settings hides the whole widget from [AppShell] instead of using a mode.
enum NavMode { tabbar, fab, player }

/// Shell silhouette: 208x62 capsule with the R34 cradle and cubic shoulders.
Path buildNavShellPath() {
  return Path()
    ..moveTo(42, 0)
    ..cubicTo(66, 0, 72.10, 12.43, 73.98, 15.96)
    ..arcToPoint(const Offset(134.02, 15.96), radius: const Radius.circular(34), clockwise: false)
    ..cubicTo(135.90, 12.43, 142, 0, 166, 0)
    ..lineTo(177, 0)
    ..arcToPoint(const Offset(208, 31), radius: const Radius.circular(31), clockwise: true)
    ..arcToPoint(const Offset(177, 62), radius: const Radius.circular(31), clockwise: true)
    ..lineTo(31, 62)
    ..arcToPoint(const Offset(0, 31), radius: const Radius.circular(31), clockwise: true)
    ..arcToPoint(const Offset(31, 0), radius: const Radius.circular(31), clockwise: true)
    ..close();
}

class FloatingNavBar extends StatelessWidget {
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
  });

  final NavMode mode;
  final bool libraryActive;
  final bool mineActive;
  final bool hasTrack;
  final bool isPlaying;
  final bool isLoading;
  final bool isUnavailable;
  final VoidCallback onLibrary;
  final VoidCallback onMine;

  /// Tabbar/fab: open Now Playing (starting all music when cold).
  /// Player: toggle play/pause for the current track.
  final VoidCallback onCenter;
  final String trackTitle;
  final String? artworkPath;

  /// Playback progress 0..1 drawn as the progress ring around the mini vinyl.
  final double progress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final material = theme.extension<AppMaterialStyle>()?.material ?? AppMaterial.standard;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final inPlayer = mode == NavMode.player;
    final root = mode == NavMode.tabbar;
    final shellColors = _shellColors(theme.brightness, material);
    final centerLabel = _centerLabel(l10n);
    final canTapCenter = inPlayer
        ? (hasTrack && !isLoading && !isUnavailable)
        : (hasTrack || !isLoading);
    final centerTap = canTapCenter ? onCenter : null;
    final shellFade = reducedMotion ? Duration.zero : const Duration(milliseconds: 160);
    final slotMotion = reducedMotion ? Duration.zero : const Duration(milliseconds: 140);

    return Padding(
      padding: EdgeInsets.only(bottom: navBottomGap + MediaQuery.viewPaddingOf(context).bottom),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: SizedBox(
          width: navShellWidth,
          // Include the protruding top half of the 56dp disc in this widget's
          // bounds so the whole disc is hit-testable, not just the part that
          // overlaps the 62dp shell.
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
                            Positioned(
                              left: navSlotInset,
                              top: navSlotTop,
                              width: navSlotWidth,
                              height: navSlotHeight,
                              child: _NavTabButton(
                                key: navLeftKey,
                                capsuleKey: navLeftCapsuleKey,
                                label: l10n.navMusic,
                                glyph: _NavGlyphType.music,
                                active: libraryActive,
                                duration: slotMotion,
                                onTap: root ? onLibrary : null,
                              ),
                            ),
                            Positioned(
                              right: navSlotInset,
                              top: navSlotTop,
                              width: navSlotWidth,
                              height: navSlotHeight,
                              child: _NavTabButton(
                                key: navRightKey,
                                capsuleKey: navRightCapsuleKey,
                                label: l10n.navMine,
                                glyph: _NavGlyphType.user,
                                active: mineActive,
                                duration: slotMotion,
                                onTap: root ? onMine : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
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
                  mode: mode,
                  hasTrack: hasTrack,
                  isPlaying: isPlaying,
                  isLoading: isLoading,
                  isUnavailable: isUnavailable,
                  artworkPath: artworkPath,
                  trackTitle: trackTitle,
                  progress: progress,
                  reducedMotion: reducedMotion,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _centerLabel(AppLocalizations l10n) {
    if (mode == NavMode.player) {
      if (!hasTrack) return l10n.openPlayerEmpty;
      if (isLoading) return l10n.loadingTrack(trackTitle);
      if (isUnavailable) return l10n.unavailableTrack(trackTitle);
      return isPlaying ? l10n.pauseTrack(trackTitle) : l10n.playTrack(trackTitle);
    }
    if (!hasTrack) return l10n.playAllMusic;
    return l10n.openPlayerForState(trackTitle, isPlaying ? l10n.nowPlaying : l10n.pausedState);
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

/// Paints the prototype's 208x62 navigation shell: path fill, 1dp stroke and
/// drop-shadow(0 10px 18px rgba(25,43,51,.18)).
class NavShellPainter extends CustomPainter {
  const NavShellPainter({
    required this.fillColor,
    required this.strokeColor,
    this.shadowColor = const Color(0x2E192B33),
    this.shadowOffset = const Offset(0, 10),
    this.shadowSigma = 9,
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
    required this.capsuleKey,
    required this.label,
    required this.glyph,
    required this.active,
    required this.duration,
    required this.onTap,
  });

  final Key capsuleKey;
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
    final foreground = widget.active ? const Color(0xFFFFFFFF) : colors.muted;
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
                child: AnimatedContainer(
                  key: widget.capsuleKey,
                  width: navCapsuleWidth,
                  height: navCapsuleHeight,
                  duration: widget.duration,
                  curve: Curves.easeOut,
                  decoration: BoxDecoration(
                    color: widget.active ? colors.accent : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    border: _focused ? Border.all(color: colors.text, width: 2) : null,
                  ),
                  child: Center(
                    child: _NavGlyph(type: widget.glyph, color: foreground, size: 24),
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
    final shadow = elevated
        ? const [BoxShadow(color: Color(0x47101418), blurRadius: 22, offset: Offset(0, 6))]
        : const [BoxShadow(color: Color(0x33101418), blurRadius: 10, offset: Offset(0, 3))];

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
                  color: colors.vinyl,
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
                            child: AnimatedBuilder(
                              animation: _controller,
                              builder: (context, child) => Transform.rotate(
                                key: vinylRotationKey,
                                angle: _controller.value * math.pi * 2,
                                child: child,
                              ),
                              child: _DiscArtwork(
                                artworkPath: widget.artworkPath,
                                fallbackColor: colors.vinyl,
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

/// Progress ring: r=30.5, track 3.6dp, progress 2.6dp with round caps.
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
