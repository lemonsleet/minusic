import 'dart:math' as math;

import 'package:flutter/physics.dart';

/// Shared spring parameters (MOTION.md 滚动物理与弹簧参数).
///
/// Business code uses these descriptions instead of hardcoding spring
/// durations/curves. Settlement springs are critically damped; press/slider
/// springs carry a small bounce and may only drive transform/scale.
abstract final class AppSprings {
  /// Finger-release settle: critically damped, converges within ~500ms.
  static final SpringDescription settle = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 700,
    ratio: 1.0,
  );

  /// Press release bounce (bounce ~0.35, within 0.2-0.45), scale only.
  static final SpringDescription press = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 650,
    ratio: 0.65,
  );

  /// Slider thumb settle (bounce ~0.15).
  static final SpringDescription slider = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 500,
    ratio: 0.85,
  );

  /// Clamps an initial spring velocity so a fast flick cannot overshoot a
  /// visible landing position.
  static double clampVelocity(double velocity, {double max = 6}) {
    if (velocity.isNaN || velocity.isInfinite) return 0;
    return velocity.clamp(-max, max).toDouble();
  }

  static SpringSimulation settleSimulation({
    required double from,
    required double to,
    double velocity = 0,
  }) => SpringSimulation(settle, from, to, clampVelocity(velocity));

  static SpringSimulation sliderSimulation({
    required double from,
    required double to,
    double velocity = 0,
  }) => SpringSimulation(slider, from, to, clampVelocity(velocity));

  /// Natural frequency helper used by tests/acceptance checks.
  static double omega(SpringDescription spring) => math.sqrt(spring.stiffness / spring.mass);
}
