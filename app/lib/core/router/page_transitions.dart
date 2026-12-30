// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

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

/// Incoming page slides from the right; the page underneath moves left,
/// scales to 0.98 and receives a 12% black scrim. Reduced motion returns the
/// child untouched.
Widget buildLayeredTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  if (MediaQuery.disableAnimationsOf(context)) return child;

  final underlay = AnimatedBuilder(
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
