import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/shared/overlay/overlay_models.dart';

export 'package:minusic/shared/overlay/overlay_models.dart';

final messageToastProvider = NotifierProvider<MessageToastNotifier, MessageToastData?>(
  MessageToastNotifier.new,
);

class MessageToastNotifier extends Notifier<MessageToastData?> {
  Timer? _timer;
  int _serial = 0;
  int _remainingMs = 0;
  bool _lifecyclePaused = false;

  @override
  MessageToastData? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  void show(
    String message, {
    String? actionLabel,
    FutureOr<void> Function()? onAction,
    Duration? duration,
  }) {
    if (ref.read(activeDialogCountProvider) > 0) return;
    final effectiveDuration = duration ?? Duration(milliseconds: actionLabel == null ? 3000 : 4500);
    final serial = ++_serial;
    _timer?.cancel();
    _remainingMs = effectiveDuration.inMilliseconds;
    state = MessageToastData(
      serial: serial,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: effectiveDuration,
    );
    _startTimer(serial);
  }

  static const int _tickMs = 50;

  void _startTimer(int serial) {
    _timer = Timer.periodic(const Duration(milliseconds: _tickMs), (timer) {
      _remainingMs -= _tickMs;
      if (_remainingMs <= 0 && state?.serial == serial) {
        timer.cancel();
        _timer = null;
        state = null;
      }
    });
  }

  void clear() {
    _timer?.cancel();
    _timer = null;
    _lifecyclePaused = false;
    if (state != null) state = null;
  }

  void pause() {
    if (_timer == null) return;
    if (_remainingMs < _tickMs) _remainingMs = _tickMs;
    _timer?.cancel();
    _timer = null;
  }

  void resume() {
    if (state == null || _timer != null || _lifecyclePaused) return;
    _startTimer(state!.serial);
  }

  void pauseForLifecycle() {
    _lifecyclePaused = true;
    pause();
  }

  void resumeFromLifecycle() {
    _lifecyclePaused = false;
    resume();
  }
}

final importantAlertProvider = NotifierProvider<ImportantAlertNotifier, ImportantAlertData?>(
  ImportantAlertNotifier.new,
);

class ImportantAlertNotifier extends Notifier<ImportantAlertData?> {
  final LinkedHashSet<String> _dismissedKeys = LinkedHashSet<String>();
  int _serial = 0;

  @override
  ImportantAlertData? build() => null;

  void show(ImportantAlertData data) {
    if (state?.dedupKey == data.dedupKey || _dismissedKeys.contains(data.dedupKey)) return;
    state = data.copyWith(serial: ++_serial);
  }

  void dismiss() {
    final current = state;
    if (current != null) {
      _dismissedKeys.add(current.dedupKey);
      while (_dismissedKeys.length > 32) {
        _dismissedKeys.remove(_dismissedKeys.first);
      }
    }
    state = null;
  }

  void resolve(String dedupKey) {
    _dismissedKeys.remove(dedupKey);
    if (state?.dedupKey == dedupKey) state = null;
  }

  void clear() {
    state = null;
  }
}

final activeDialogCountProvider = NotifierProvider<ActiveDialogCountNotifier, int>(
  ActiveDialogCountNotifier.new,
);

class ActiveDialogCountNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void increment() => state = state + 1;

  void decrement() => state = math.max(0, state - 1);
}

bool isSettingsLocation(String path) =>
    path == '/settings' || RegExp(r'^/(library|mine)/settings(/|$)').hasMatch(path);

double computeMessageBottom({
  required double baseBottom,
  required double viewPaddingBottom,
  required double viewInsetsBottom,
}) {
  return math.max(baseBottom + viewPaddingBottom, viewInsetsBottom + 8);
}

void showBatchResultFeedback(
  WidgetRef ref, {
  required String title,
  required String message,
  required int failedCount,
  String? actionLabel,
  FutureOr<void> Function()? onAction,
}) {
  if (failedCount > 0) {
    ref
        .read(importantAlertProvider.notifier)
        .show(
          ImportantAlertData(
            dedupKey: 'batch-result-$title',
            title: title,
            message: message,
            actionLabel: actionLabel,
            onAction: onAction,
            keepOpenOnAction: true,
          ),
        );
  } else {
    ref
        .read(messageToastProvider.notifier)
        .show(message, actionLabel: actionLabel, onAction: onAction);
  }
}
