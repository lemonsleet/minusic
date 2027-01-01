import 'dart:io';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/shared/widgets/floating_nav_bar.dart';

const navDiscFlightKey = Key('nav-disc-flight');

enum PlayerTabOrigin { library, mine }

const playerEnterDuration = Duration(milliseconds: 720);
const playerStandardEnterDuration = Duration(milliseconds: 420);

const playerButtonSize = 68.0;
const playerButtonBottom = 73.0;

/// Use the route clock for both layers. A pop during entry retraces the
/// partial slide instead of jumping from above the viewport to below it.
class PlayerEntrance extends StatefulWidget {
  const PlayerEntrance({
    super.key,
    required this.child,
    required this.artworkPath,
    required this.playing,
    required this.drag,
    required this.progress,
  });
  final Widget child;
  final String? artworkPath;
  final bool playing;
  final double drag;
  final double progress;
  @override
  State<PlayerEntrance> createState() => _PlayerEntranceState();
}

class _PlayerEntranceState extends State<PlayerEntrance> {
  bool _landed = false;
  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context)?.animation;
    if (route == null || MediaQuery.disableAnimationsOf(context)) return widget.child;
    final colors = Theme.of(context).extension<AppColors>()!;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final height = MediaQuery.sizeOf(context).height;
    final origin = ModalRoute.of(context)?.settings.arguments;
    final tabTopInset = bottom + navBottomGap + navShellHeight;
    final discTopInset = tabTopInset - navDiscTop;
    final discCenterInset = discTopInset - navDiscSize / 2;
    final targetInset = bottom + playerButtonBottom + playerButtonSize / 2;
    // The outgoing shell sits under the player sheet. Its center is painted
    // by the flight, and it cannot receive focus, taps or accessibility actions.
    final shell = origin is PlayerTabOrigin
        ? ExcludeFocus(
            child: ExcludeSemantics(
              child: IgnorePointer(
                child: FloatingNavBar(
                  mode: NavMode.tabbar,
                  showDisc: false,
                  libraryActive: origin == PlayerTabOrigin.library,
                  mineActive: origin == PlayerTabOrigin.mine,
                  hasTrack: false,
                  isPlaying: false,
                  isLoading: false,
                  isUnavailable: false,
                  trackTitle: '',
                  onCenter: () {},
                  onLibrary: () {},
                  onMine: () {},
                ),
              ),
            ),
          )
        : null;
    return AnimatedBuilder(
      animation: route,
      child: widget.child,
      builder: (context, child) {
        if (route.isCompleted) _landed = true;
        // The same route value always gives the same geometry, even on a partial pop.
        const contact = .625;
        final raw = route.value;
        final approach = (raw / contact).clamp(0.0, 1.0);
        final morph = Curves.easeInOut.transform(approach);
        final travel = const Cubic(.32, 0, .42, .85).transform(approach);
        final clearance = tabTopInset + 16;
        final push =
            clearance * const Interval(contact, 1, curve: Curves.easeOutQuad).transform(raw);
        final remaining = height - (height - clearance) * travel - push;
        final size = navDiscSize + (playerButtonSize - navDiscSize) * morph;
        final pulled = _landed && widget.drag > 0 && route.status == AnimationStatus.reverse;
        final y = pulled ? (height - widget.drag) * (1 - raw) : -remaining;
        return Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              ignoring: !route.isCompleted,
              child: Transform.translate(offset: Offset(0, y), child: child),
            ),
            if (shell != null && !route.isCompleted)
              Transform.translate(offset: Offset(0, push), child: shell),
            if (!route.isCompleted)
              Positioned(
                bottom:
                    discCenterInset +
                    (targetInset - discCenterInset) * morph -
                    size / 2 -
                    widget.drag * raw,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Center(
                    child: SizedBox.square(
                      key: navDiscFlightKey,
                      dimension: size,
                      child: DecoratedBox(
                        decoration: BoxDecoration(shape: BoxShape.circle, color: colors.accent),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Opacity(
                              opacity:
                                  1 -
                                  const Interval(.15, .9, curve: Curves.easeInOut).transform(morph),
                              child: FittedBox(
                                child: SizedBox.square(
                                  dimension: navDiscSize,
                                  child: CustomPaint(
                                    foregroundPainter: NavProgressRingPainter(
                                      progress: widget.progress,
                                      trackColor: colors.surface,
                                      progressColor: colors.accent,
                                      elevated: false,
                                    ),
                                    child: _MiniDiscLook(
                                      size: navDiscSize,
                                      artworkPath: widget.artworkPath,
                                      colors: colors,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Opacity(
                              opacity: const Interval(
                                .38,
                                1,
                                curve: Curves.easeInOut,
                              ).transform(morph),
                              child: Center(
                                child: MinusicIcon(
                                  widget.playing ? MinusicIcons.pause : MinusicIcons.play,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class PlayerReveal extends StatelessWidget {
  const PlayerReveal({super.key, required this.child, this.control = false});
  final Widget child;
  final bool control;
  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context)?.animation;
    if (route == null || MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedBuilder(
      animation: route,
      child: child,
      builder: (context, inner) {
        final exit = route.status == AnimationStatus.reverse;
        final curve = control
            ? Interval(exit ? .55 : .82, 1)
            : const Interval(.24, .85, curve: Curves.easeOut);
        return Opacity(opacity: curve.transform(route.value), child: inner);
      },
    );
  }
}

class _MiniDiscLook extends StatelessWidget {
  const _MiniDiscLook({required this.size, required this.artworkPath, required this.colors});

  final double size;
  final String? artworkPath;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    final coverInset = size * (navDiscCoverInset / navDiscSize);
    final path = artworkPath;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.vinyl,
        boxShadow: const [
          BoxShadow(color: Color(0x47101418), blurRadius: 22, offset: Offset(0, 6)),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(coverInset),
        child: ClipOval(
          child: path == null
              ? ColoredBox(color: colors.vinyl, child: const SizedBox.expand())
              : Image.file(
                  File(path),
                  fit: BoxFit.cover,
                  cacheWidth: 640,
                  cacheHeight: 640,
                  errorBuilder: (context, error, stackTrace) =>
                      ColoredBox(color: colors.vinyl, child: const SizedBox.expand()),
                ),
        ),
      ),
    );
  }
}
