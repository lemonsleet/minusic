import 'dart:io';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/shared/widgets/floating_nav_bar.dart';

const navDiscFlightKey = Key('nav-disc-flight');

enum PlayerTabOrigin { library, mine }

const playerEnterDuration = Duration(milliseconds: 480);
const playerStandardEnterDuration = Duration(milliseconds: 300);

const playerButtonSize = 68.0;
const playerButtonBottom = 73.0;

/// Use the route clock for both layers. A pop during entry retraces the
/// partial slide without moving the underlying page.
class PlayerEntrance extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context)?.animation;
    if (route == null || MediaQuery.disableAnimationsOf(context)) return child;
    final colors = Theme.of(context).extension<AppColors>()!;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final height = MediaQuery.sizeOf(context).height;
    final origin = ModalRoute.of(context)?.settings.arguments;
    final tabTopInset = bottom + navBottomGap + navShellHeight;
    final discTopInset = tabTopInset - navDiscTop;
    final discCenterInset = discTopInset - navDiscSize / 2;
    final targetInset = bottom + playerButtonBottom + playerButtonSize / 2;
    // The shell stays below the incoming player. Its center is painted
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
                  hasTrack: true,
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
      child: child,
      builder: (context, content) {
        // The same route value always gives the same geometry, even on a partial pop.
        const contact = .625;
        final raw = route.value;
        final approach = (raw / contact).clamp(0.0, 1.0);
        final morph = Curves.easeInOut.transform(approach);
        final travel = const Cubic(.32, 0, .18, 1).transform(raw);
        final clearance = tabTopInset + 16;
        final push =
            clearance * const Interval(contact, 1, curve: Curves.easeOutQuad).transform(raw);
        final size = navDiscSize + (playerButtonSize - navDiscSize) * morph;
        // PlayerPage already translates by the live finger offset.
        final y = (height - drag).clamp(0.0, height) * (1 - travel);
        return Stack(
          fit: StackFit.expand,
          children: [
            if (shell != null && !route.isCompleted)
              Transform.translate(
                key: const ValueKey('player-entrance-shell'),
                offset: Offset(0, push),
                child: shell,
              ),
            IgnorePointer(
              key: const ValueKey('player-entrance-content'),
              ignoring: !route.isCompleted,
              child: Transform.translate(offset: Offset(0, y), child: content),
            ),
            if (!route.isCompleted)
              Positioned(
                bottom:
                    discCenterInset +
                    (targetInset - discCenterInset) * morph -
                    size / 2 -
                    drag * raw,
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
                                    painter: NavProgressRingPainter(
                                      progress: progress,
                                      trackColor: Theme.of(context).brightness == Brightness.dark
                                          ? const Color(0xEB1C252B)
                                          : const Color(0xE0FFFFFF),
                                      progressColor: colors.accent,
                                      elevated: false,
                                    ),
                                    child: _MiniDiscLook(
                                      size: navDiscSize,
                                      artworkPath: artworkPath,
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
                                  playing ? MinusicIcons.pause : MinusicIcons.play,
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
    final path = artworkPath;
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.vinyl,
        border: Border.all(color: colors.surface, width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0x38243A36), blurRadius: 18, offset: Offset(0, 8)),
          BoxShadow(color: Color(0x1F243A36), blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(navDiscCoverInset),
        child: ClipOval(
          child: path == null
              ? const ColoredBox(color: Color(0xFFE8C39A), child: SizedBox.expand())
              : Image.file(
                  File(path),
                  fit: BoxFit.cover,
                  cacheWidth: 168,
                  cacheHeight: 168,
                  errorBuilder: (context, error, stackTrace) =>
                      const ColoredBox(color: Color(0xFFE8C39A), child: SizedBox.expand()),
                ),
        ),
      ),
    );
  }
}
