import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/tokens.dart';

/// Root-overlay feedback replacing the in-flow `UndoFeedback` banner
/// (DESIGN.md v1.12: zero layout占位, CLS=0).
///
/// Success/info renders as the bottom message capsule (124dp above the
/// screen bottom, keyboard+8; 3s auto-dismiss, 4.5s with an action, swipe
/// either way to dismiss). Warning renders as the top important card
/// (viewPadding.top + [UiTokens.importantToastTopOffset], danger bar,
/// 5s auto-close — 6s with an action, paused while held or hovered — plus
/// left/right swipe and close X; never intercepts Back).
///
/// Deviation kept deliberately: when the action is reversible the capsule
/// still offers 撤销 so existing undoable operations (favorite, queue edit,
/// playlist removal) do not silently lose their only recovery path.
class AppMessageOverlay extends ConsumerStatefulWidget {
  const AppMessageOverlay({super.key});

  @override
  ConsumerState<AppMessageOverlay> createState() => _AppMessageOverlayState();
}

class _AppMessageOverlayState extends ConsumerState<AppMessageOverlay> {
  Timer? _bottomTimer;
  final _warningCountdown = _PauseableCountdown();
  UndoAction? _shownWarning;
  UndoAction? _shownBottom;
  var _warningPointerDown = false;
  var _warningHovering = false;

  @override
  void initState() {
    super.initState();
    // Initial sync outside build so mounting over an existing pending action
    // still arms the auto-close countdown without build side effects.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _schedule(ref.read(undoControllerProvider));
    });
  }

  @override
  void dispose() {
    _bottomTimer?.cancel();
    _warningCountdown.cancel();
    super.dispose();
  }

  void _schedule(UndoAction? action) {
    final isWarning = action != null && action.tone == UndoTone.warning;
    if (!isWarning) {
      _warningCountdown.cancel();
      _shownWarning = null;
    } else if (!identical(action, _shownWarning)) {
      _shownWarning = action;
      _warningCountdown.cancel();
      final hasAction = action.viewLabel != null || action.undoable;
      final target = action;
      _warningCountdown.start(Duration(seconds: hasAction ? 6 : 5), () {
        if (mounted && identical(ref.read(undoControllerProvider), target)) {
          ref.read(undoControllerProvider.notifier).clear();
        }
      });
      if (_warningPointerDown || _warningHovering) {
        _warningCountdown.pause();
      }
    }

    if (action == null || action.tone == UndoTone.warning) {
      _bottomTimer?.cancel();
      _shownBottom = null;
    } else if (!identical(action, _shownBottom)) {
      _shownBottom = action;
      _bottomTimer?.cancel();
      final hasAction = action.undoable || action.viewLabel != null;
      final target = action;
      _bottomTimer = Timer(Duration(milliseconds: hasAction ? 4500 : 3000), () {
        if (mounted && identical(ref.read(undoControllerProvider), target)) {
          ref.read(undoControllerProvider.notifier).clear();
        }
      });
    }
  }

  void _syncWarningPause() {
    if (_warningPointerDown || _warningHovering) {
      _warningCountdown.pause();
    } else {
      _warningCountdown.resume();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<UndoAction?>(undoControllerProvider, (previous, next) => _schedule(next));
    final action = ref.watch(undoControllerProvider);
    if (action == null) return const SizedBox.shrink();
    final colors = appColorsOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final notifier = ref.read(undoControllerProvider.notifier);
    final media = MediaQuery.of(context);

    if (action.tone == UndoTone.warning) {
      return Positioned(
        top: media.viewPadding.top + UiTokens.importantToastTopOffset,
        left: 16,
        right: 16,
        child: Semantics(
          liveRegion: true,
          child: Material(
            type: MaterialType.transparency,
            child: _SwipeDismiss(
              resetToken: action,
              onDismiss: notifier.clear,
              onHoldChanged: (holding) {
                _warningPointerDown = holding;
                _syncWarningPause();
              },
              onHoverChanged: (hovering) {
                _warningHovering = hovering;
                _syncWarningPause();
              },
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                decoration: BoxDecoration(
                  color: UiColors.elevatedSurface(context),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: UiColors.elevatedBorder(context)),
                  boxShadow: const [
                    BoxShadow(color: Color(0x2E192B33), blurRadius: 18, offset: Offset(0, 8)),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 36,
                      decoration: BoxDecoration(
                        color: colors.danger,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 10),
                    MinusicIcon(MinusicIcons.circleAlert, size: 20, color: colors.danger),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        action.message,
                        style: TextStyle(
                          color: dark ? const Color(0xFFECF2F5) : colors.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (action.viewLabel != null)
                      TextButton(
                        onPressed: () {
                          notifier.clear();
                          action.onView?.call();
                        },
                        child: Text(action.viewLabel!),
                      ),
                    // A failed undo is re-queued as a warning; it must keep
                    // its retry affordance or the recovery path is lost.
                    if (action.undoable)
                      TextButton(onPressed: () => notifier.undo(), child: Text(l10n.undo)),
                    // No tooltip: this overlay sits beside the Navigator,
                    // so there is no Overlay ancestor for RawTooltip.
                    UiIconButton(
                      icon: MinusicIcons.close,
                      plain: true,
                      iconSize: 20,
                      size: 48,
                      semanticLabel: l10n.close,
                      onPressed: notifier.clear,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final keyboard = media.viewInsets.bottom;
    // Settings has no mini disc; other pages keep the capsule above it.
    final bottom = keyboard > 0 ? keyboard + 8 : 124.0;
    return Positioned(
      left: 16,
      right: 16,
      bottom: bottom,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Semantics(
            liveRegion: true,
            child: Material(
              type: MaterialType.transparency,
              child: _SwipeDismiss(
                resetToken: action,
                onDismiss: notifier.clear,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                  decoration: BoxDecoration(
                    color: colors.opaqueSurface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: colors.line),
                    boxShadow: const [
                      BoxShadow(color: Color(0x2E192B33), blurRadius: 18, offset: Offset(0, 8)),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MinusicIcon(
                        MinusicIcons.circleCheck,
                        size: 18,
                        color: dark ? colors.accentFg : colors.accent,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          action.message,
                          style: TextStyle(
                            color: dark ? const Color(0xFFECF2F5) : colors.text,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      if (action.viewLabel != null) ...[
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () {
                            notifier.clear();
                            action.onView?.call();
                          },
                          child: Text(action.viewLabel!),
                        ),
                      ] else if (action.undoable) ...[
                        const SizedBox(width: 8),
                        TextButton(onPressed: () => notifier.undo(), child: Text(l10n.undo)),
                      ],
                    ],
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

/// Auto-close countdown driven by fixed 50ms ticks so it pauses/resumes with
/// exact remaining duration and behaves deterministically under test clock.
class _PauseableCountdown {
  static const _stepMs = 50;
  Timer? _ticker;
  int _remainingMs = 0;
  VoidCallback? _onDone;

  void start(Duration duration, VoidCallback onDone) {
    cancel();
    _remainingMs = duration.inMilliseconds;
    _onDone = onDone;
    _startTicker();
  }

  void _startTicker() {
    if (_remainingMs <= 0 || _onDone == null) return;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: _stepMs), (timer) {
      _remainingMs -= _stepMs;
      if (_remainingMs <= 0) {
        timer.cancel();
        _ticker = null;
        final done = _onDone;
        _onDone = null;
        done?.call();
      }
    });
  }

  void pause() {
    _ticker?.cancel();
    _ticker = null;
  }

  void resume() {
    if (_ticker == null && _remainingMs > 0 && _onDone != null) {
      _startTicker();
    }
  }

  void cancel() {
    _ticker?.cancel();
    _ticker = null;
    _remainingMs = 0;
    _onDone = null;
  }
}

/// Shared horizontal swipe-to-dismiss wrapper: tracks finger 1:1 with zero
/// duration while dragging, fades opacity with displacement, dismisses on
/// |dx| >= 64 or |velocity| >= 500, otherwise springs back in 180ms easeOut.
class _SwipeDismiss extends StatefulWidget {
  const _SwipeDismiss({
    required this.child,
    required this.onDismiss,
    this.resetToken,
    this.onHoldChanged,
    this.onHoverChanged,
  });

  final Widget child;
  final VoidCallback onDismiss;
  final Object? resetToken;
  final ValueChanged<bool>? onHoldChanged;
  final ValueChanged<bool>? onHoverChanged;

  @override
  State<_SwipeDismiss> createState() => _SwipeDismissState();
}

class _SwipeDismissState extends State<_SwipeDismiss> {
  var _dx = 0.0;
  var _dragging = false;

  @override
  void didUpdateWidget(covariant _SwipeDismiss oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.resetToken, oldWidget.resetToken) && _dx != 0) {
      _dx = 0;
      _dragging = false;
    }
  }

  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (_dx.abs() >= 64 || velocity.abs() >= 500) {
      if (mounted) {
        setState(() {
          _dragging = false;
          _dx = 0;
        });
      }
      widget.onDismiss();
      return;
    }
    setState(() {
      _dragging = false;
      _dx = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: widget.onHoverChanged == null ? null : (_) => widget.onHoverChanged!(true),
      onExit: widget.onHoverChanged == null ? null : (_) => widget.onHoverChanged!(false),
      child: Listener(
        behavior: HitTestBehavior.deferToChild,
        onPointerDown: widget.onHoldChanged == null ? null : (_) => widget.onHoldChanged!(true),
        onPointerUp: widget.onHoldChanged == null ? null : (_) => widget.onHoldChanged!(false),
        onPointerCancel: widget.onHoldChanged == null ? null : (_) => widget.onHoldChanged!(false),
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
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
