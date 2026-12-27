import 'dart:async';

/// Immutable payload for the bottom message toast slot.
class MessageToastData {
  const MessageToastData({
    this.serial = 0,
    required this.message,
    this.actionLabel,
    this.onAction,
    required this.duration,
  });

  final int serial;
  final String message;
  final String? actionLabel;
  final FutureOr<void> Function()? onAction;
  final Duration duration;

  MessageToastData copyWith({
    int? serial,
    String? message,
    String? actionLabel,
    FutureOr<void> Function()? onAction,
    Duration? duration,
  }) {
    return MessageToastData(
      serial: serial ?? this.serial,
      message: message ?? this.message,
      actionLabel: actionLabel ?? this.actionLabel,
      onAction: onAction ?? this.onAction,
      duration: duration ?? this.duration,
    );
  }
}

/// Immutable payload for the top important alert slot.
class ImportantAlertData {
  const ImportantAlertData({
    this.serial = 0,
    required this.dedupKey,
    required this.title,
    this.message = '',
    this.actionLabel,
    this.onAction,
    this.keepOpenOnAction = false,
  });

  final int serial;
  final String dedupKey;
  final String title;
  final String message;
  final String? actionLabel;
  final FutureOr<void> Function()? onAction;
  final bool keepOpenOnAction;

  ImportantAlertData copyWith({
    int? serial,
    String? dedupKey,
    String? title,
    String? message,
    String? actionLabel,
    FutureOr<void> Function()? onAction,
    bool? keepOpenOnAction,
  }) {
    return ImportantAlertData(
      serial: serial ?? this.serial,
      dedupKey: dedupKey ?? this.dedupKey,
      title: title ?? this.title,
      message: message ?? this.message,
      actionLabel: actionLabel ?? this.actionLabel,
      onAction: onAction ?? this.onAction,
      keepOpenOnAction: keepOpenOnAction ?? this.keepOpenOnAction,
    );
  }
}
