import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/icons.dart';

/// Page-local inline feedback for persistent page state (scan/source/batch
/// summaries). Transient action feedback goes through the root overlay
/// (AppMessageOverlay), never an in-flow banner.
///
/// When [onDismiss] is provided the banner is closable and also auto-closes
/// after [autoDismissAfter] (default 5s), pausing while pressed or hovered,
/// and supports horizontal swipe left or right to dismiss.
class InlineFeedbackBanner extends StatefulWidget {
  const InlineFeedbackBanner({
    super.key,
    required this.text,
    this.tone = UndoTone.success,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
    this.autoDismissAfter,
  });

  final String text;
  final UndoTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;
  final Duration? autoDismissAfter;

  @override
  State<InlineFeedbackBanner> createState() => _InlineFeedbackBannerState();
}

class _InlineFeedbackBannerState extends State<InlineFeedbackBanner> {
  static const _stepMs = 50;
  Timer? _ticker;
  int _remainingMs = 0;
  var _fired = false;
  var _pointerDown = false;
  var _hovering = false;
  var _dx = 0.0;
  var _dragging = false;

  @override
  void initState() {
    super.initState();
    _arm();
  }

  @override
  void didUpdateWidget(covariant InlineFeedbackBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onDismiss == null) {
      _cancelTimer();
      return;
    }
    if (widget.text != oldWidget.text) {
      _dx = 0;
      _dragging = false;
    }
    if (widget.text != oldWidget.text ||
        oldWidget.onDismiss == null ||
        widget.autoDismissAfter != oldWidget.autoDismissAfter) {
      _arm();
    }
  }

  @override
  void dispose() {
    _cancelTimer();
    super.dispose();
  }

  void _arm() {
    _cancelTimer();
    _fired = false;
    if (widget.onDismiss == null) return;
    _remainingMs = (widget.autoDismissAfter ?? const Duration(seconds: 5)).inMilliseconds;
    if (_remainingMs <= 0) {
      _fireOnce();
      return;
    }
    if (!_pointerDown && !_hovering) _startTicker();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: _stepMs), (timer) {
      _remainingMs -= _stepMs;
      if (_remainingMs <= 0) {
        _cancelTimer();
        _fireOnce();
      }
    });
  }

  void _cancelTimer() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _syncPause() {
    if (_fired || widget.onDismiss == null) return;
    if (_pointerDown || _hovering) {
      _cancelTimer();
    } else if (_ticker == null && _remainingMs > 0) {
      _startTicker();
    }
  }

  void _fireOnce() {
    if (_fired || !mounted) return;
    _fired = true;
    widget.onDismiss?.call();
  }

  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (_dx.abs() >= 64 || velocity.abs() >= 500) {
      _cancelTimer();
      if (mounted) {
        setState(() {
          _dragging = false;
          _dx = 0;
        });
      }
      widget.onDismiss?.call();
      return;
    }
    setState(() {
      _dragging = false;
      _dx = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final l10n = AppLocalizations.of(context)!;
    final warning = widget.tone == UndoTone.warning;
    return Semantics(
      liveRegion: true,
      child: MouseRegion(
        onEnter: (_) {
          _hovering = true;
          _syncPause();
        },
        onExit: (_) {
          _hovering = false;
          _syncPause();
        },
        child: Listener(
          behavior: HitTestBehavior.deferToChild,
          onPointerDown: (_) {
            _pointerDown = true;
            _syncPause();
          },
          onPointerUp: (_) {
            _pointerDown = false;
            _syncPause();
          },
          onPointerCancel: (_) {
            _pointerDown = false;
            _syncPause();
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (_) => setState(() => _dragging = true),
            onHorizontalDragUpdate: (details) => setState(() => _dx += details.delta.dx),
            onHorizontalDragEnd: _onDragEnd,
            onHorizontalDragCancel: () => setState(() {
              _dragging = false;
              _dx = 0;
            }),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: _dx, end: _dx),
              duration: _dragging ? Duration.zero : const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              builder: (context, dx, child) => Transform.translate(
                offset: Offset(dx, 0),
                child: Opacity(opacity: 1 - (dx.abs() / 180).clamp(0.0, 0.85), child: child),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: colors.opaqueSurface,
                  border: Border.all(color: warning ? colors.accentFg : colors.line),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    MinusicIcon(
                      warning ? MinusicIcons.circleAlert : MinusicIcons.circleCheck,
                      size: 18,
                      color: colors.accentFg,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(widget.text, style: TextStyle(color: colors.text, fontSize: 12)),
                    ),
                    if (widget.actionLabel != null)
                      UiButton(
                        label: widget.actionLabel!,
                        variant: UiButtonVariant.text,
                        onPressed: widget.onAction,
                      ),
                    if (widget.onDismiss != null)
                      UiIconButton(
                        icon: MinusicIcons.close,
                        plain: true,
                        iconSize: 18,
                        size: 48,
                        semanticLabel: l10n.close,
                        tooltip: l10n.close,
                        onPressed: () {
                          _cancelTimer();
                          widget.onDismiss?.call();
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
