// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/mist_background.dart';
import 'package:minusic/ui/tokens.dart';

/// Layered page transition timing (MOTION.md 页面层级转场).
const Duration layeredEnterDuration = Duration(milliseconds: 280);
const Duration layeredExitDuration = Duration(milliseconds: 240);
const Duration layeredUnderlayDuration = Duration(milliseconds: 220);
const Cubic layeredCurve = Cubic(0.2, 0.8, 0.2, 1);

const double _underlayShift = 24;
const double _underlayScaleDelta = 0.02;
const double _scrimOpacity = 0.12;

double _underlayProgress(Animation<double> secondaryAnimation) {
  final value = secondaryAnimation.value.clamp(0.0, 1.0).toDouble();
  if (secondaryAnimation.status == AnimationStatus.reverse) {
    final reverseSpan = layeredUnderlayDuration.inMilliseconds / layeredExitDuration.inMilliseconds;
    final elapsed = ((1 - value) / reverseSpan).clamp(0.0, 1.0);
    return 1 - layeredCurve.transform(elapsed);
  }
  final forwardSpan = layeredUnderlayDuration.inMilliseconds / layeredEnterDuration.inMilliseconds;
  final elapsed = (value / forwardSpan).clamp(0.0, 1.0);
  return layeredCurve.transform(elapsed);
}

/// Paints the app page background behind a routed page so the incoming page
/// stays opaque while sliding over the previous route. Without it, page roots
/// that rely on the shell/app background are transparent and let the outgoing
/// page's content bleed through (visually overlapping both pages).
class PageBackdrop extends StatelessWidget {
  const PageBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const MistBackground(),
        UiMistSurface(context: context, insideCard: false, child: child),
      ],
    );
  }
}

/// The underlay half of the layered transition: moves the page underneath
/// left by 24dp, scales it to 0.98 and fades in a 12% black scrim over 220ms.
/// Shared by layered child routes and fade-in branch roots.
Widget buildLayeredUnderlay(
  BuildContext context,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  if (MediaQuery.disableAnimationsOf(context)) return child;
  return AnimatedBuilder(
    animation: secondaryAnimation,
    child: child,
    builder: (context, page) {
      final t = _underlayProgress(secondaryAnimation);
      if (t <= 0) return page!;
      return Transform.translate(
        offset: Offset(-_underlayShift * t, 0),
        child: Transform.scale(
          scale: 1 - _underlayScaleDelta * t,
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              page!,
              Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(color: Colors.black.withValues(alpha: _scrimOpacity * t)),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Incoming page slides from the right; the page underneath moves left,
/// scales to 0.98 and receives a 12% black scrim. Reduced motion returns the
/// child untouched.
Widget buildLayeredTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  final opaquePage = PageBackdrop(child: child);
  if (MediaQuery.disableAnimationsOf(context)) return opaquePage;

  final underlay = buildLayeredUnderlay(context, secondaryAnimation, opaquePage);

  return AnimatedBuilder(
    animation: animation,
    child: underlay,
    builder: (context, page) {
      final progress = layeredCurve.transform(animation.value.clamp(0.0, 1.0));
      final width = MediaQuery.sizeOf(context).width;
      return Transform.translate(offset: Offset((1 - progress) * width, 0), child: page);
    },
  );
}

bool isGoRouterPage(BuildContext context) => (ModalRoute.of(context)?.settings) is Page<Object?>;

PageRoute<T> buildLayeredRoute<T>({required WidgetBuilder builder}) {
  final reduced =
      WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
  return PageRouteBuilder<T>(
    transitionDuration: reduced ? Duration.zero : layeredEnterDuration,
    reverseTransitionDuration: reduced ? Duration.zero : layeredExitDuration,
    pageBuilder: (context, animation, secondaryAnimation) => builder(context),
    transitionsBuilder: buildLayeredTransition,
  );
}

Page<void> buildLayeredPage(GoRouterState state, Widget child) {
  final reduced =
      WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: reduced ? Duration.zero : layeredEnterDuration,
    reverseTransitionDuration: reduced ? Duration.zero : layeredExitDuration,
    transitionsBuilder: buildLayeredTransition,
    child: child,
  );
}
