import 'dart:async';

import 'package:flutter/services.dart';

enum HapticLevel { soft, standard, crisp }

/// Unified haptic entry (docs/design/MOTION.md 触感反馈).
///
/// Business code must call this class instead of [HapticFeedback] directly.
/// Rapid synchronous bursts collapse to the latest trigger (microtask
/// batching); a short throttle prevents queued buzzes from piling up.
abstract final class AppHaptics {
  static HapticLevel level = HapticLevel.standard;
  static const int _minIntervalMs = 40;
  static String? _pending;
  static bool _flushScheduled = false;
  static int _lastEmitMs = 0;
  static bool _heavyUsedInFlow = false;

  static void selectionClick() => _queue('selectionClick');
  static void lightImpact() => _queue('lightImpact');
  static void mediumImpact() => _queue('mediumImpact');
  static void heavyImpact() => _queue('heavyImpact');

  /// Destructive confirmation: at most one heavy impact per flow.
  static void heavyImpactOnce() {
    if (_heavyUsedInFlow) return;
    _heavyUsedInFlow = true;
    heavyImpact();
  }

  /// Ends the current destructive flow so a later confirmation can fire again.
  static void endFlow() {
    _heavyUsedInFlow = false;
  }

  static void _queue(String type) {
    _pending = switch (level) {
      HapticLevel.standard => type,
      HapticLevel.soft => switch (type) {
        'heavyImpact' => 'mediumImpact',
        'mediumImpact' => 'lightImpact',
        _ => 'selectionClick',
      },
      HapticLevel.crisp => switch (type) {
        'selectionClick' => 'lightImpact',
        'lightImpact' => 'mediumImpact',
        _ => 'heavyImpact',
      },
    };
    if (_flushScheduled) return;
    _flushScheduled = true;
    scheduleMicrotask(_flush);
  }

  static void _flush() {
    _flushScheduled = false;
    final type = _pending;
    _pending = null;
    if (type == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastEmitMs < _minIntervalMs) return;
    _lastEmitMs = now;
    unawaited(_safeInvoke(type));
  }

  static Future<void> _safeInvoke(String type) async {
    try {
      await switch (type) {
        'selectionClick' => HapticFeedback.selectionClick(),
        'lightImpact' => HapticFeedback.lightImpact(),
        'mediumImpact' => HapticFeedback.mediumImpact(),
        _ => HapticFeedback.heavyImpact(),
      };
    } catch (_) {
      // Haptics are best-effort and must never break state updates or tests
      // running without a platform binding.
    }
  }

  /// Test hook: clears pending/throttle/flow state.
  static void resetForTest() {
    level = HapticLevel.standard;
    _pending = null;
    _flushScheduled = false;
    _lastEmitMs = 0;
    _heavyUsedInFlow = false;
  }
}
