import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/app_dialog.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/tokens.dart';

/// Root-overlay feedback with independent top and bottom slots.
///
/// Top important card: slides in from above the screen (320ms easeOutCubic)
/// and exits to the top (200ms); reduced motion uses a 100ms pure fade.
/// Horizontal swipe dismiss slides out along the swipe direction (180ms)
/// instead of snapping back first. Bottom capsule:
/// pure fade in/out (180ms / 140ms; reduced 100ms), pauses while held or
/// hovered, and sits 32dp above the bottom on pages without a mini disc and
/// 124dp elsewhere (keyboard + 8dp when the keyboard is visible).
///
/// Reversible actions keep their undo affordance deliberately so existing
/// recovery paths (favorites, playlist removal, failed undo retry) stay intact.
class AppMessageOverlay extends ConsumerStatefulWidget {
  const AppMessageOverlay({super.key, this.routeInformationProvider});

  /// Optional route source for tests or custom router setups. Production falls
  /// back to `appRouterProvider`'s route information provider.
  final RouteInformationProvider? routeInformationProvider;

  @override
  ConsumerState<AppMessageOverlay> createState() => _AppMessageOverlayState();
}

class _AppMessageOverlayState extends ConsumerState<AppMessageOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _topAnim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    reverseDuration: const Duration(milliseconds: 200),
  );
  late final AnimationController _bottomAnim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
    reverseDuration: const Duration(milliseconds: 140),
  );

  final _topCountdown = _PauseableCountdown();
  final _bottomCountdown = _PauseableCountdown();

  UndoAction? _topSlot;
  UndoAction? _bottomSlot;
  var _topActive = false;
  var _bottomActive = false;
  var _topPointerDown = false;
  var _topHovering = false;
  var _bottomPointerDown = false;
  var _bottomHovering = false;

  RouteInformationProvider? _routeInfo;
  var _location = '';
  var _routeInitialized = false;

  @override
  void initState() {
    super.initState();
    _routeInfo = widget.routeInformationProvider;
    _bindRouteInfo();
    appDialogOpenCount.addListener(_onDialogOpenCountChanged);
    _topAnim.addStatusListener(_onTopStatus);
    _bottomAnim.addStatusListener(_onBottomStatus);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _applyIncoming(ref.read(undoControllerProvider));
    });
  }

  void _bindRouteInfo() {
    final info = _routeInfo;
    if (info == null) return;
    _location = info.value.uri.path;
    info.addListener(_onRouteInfoChanged);
    _routeInitialized = true;
  }

  void _onRouteInfoChanged() {
    final info = _routeInfo;
    if (info == null || !mounted) return;
    final next = info.value.uri.path;
    if (next != _location) setState(() => _location = next);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    _topAnim
      ..duration = Duration(milliseconds: reduced ? 100 : 320)
      ..reverseDuration = Duration(milliseconds: reduced ? 100 : 200);
    _bottomAnim
      ..duration = Duration(milliseconds: reduced ? 100 : 180)
      ..reverseDuration = Duration(milliseconds: reduced ? 100 : 140);
    if (!_routeInitialized && widget.routeInformationProvider == null) {
      _routeInfo = ref.read(appRouterProvider).routeInformationProvider;
      _bindRouteInfo();
    }
  }

  @override
  void didUpdateWidget(covariant AppMessageOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.routeInformationProvider, widget.routeInformationProvider) &&
        widget.routeInformationProvider != null) {
      _routeInfo?.removeListener(_onRouteInfoChanged);
      _routeInfo = widget.routeInformationProvider;
      _bindRouteInfo();
    }
  }

  @override
  void dispose() {
    appDialogOpenCount.removeListener(_onDialogOpenCountChanged);
    _routeInfo?.removeListener(_onRouteInfoChanged);
    _topCountdown.cancel();
    _bottomCountdown.cancel();
    _topAnim.dispose();
    _bottomAnim.dispose();
    super.dispose();
  }

  void _onTopStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && !_topActive && mounted && _topSlot != null) {
      setState(() => _topSlot = null);
    }
  }

  void _onBottomStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && !_bottomActive && mounted && _bottomSlot != null) {
      setState(() => _bottomSlot = null);
    }
  }

  void _handleProviderEvent(UndoAction? previous, UndoAction? next) {
    if (next == null) {
      if (previous != null) {
        if (identical(_topSlot, previous)) _closeTop(previous);
        if (identical(_bottomSlot, previous)) _closeBottom(previous);
      }
      return;
    }
    _applyIncoming(next);
  }

  void _applyIncoming(UndoAction? action) {
    if (action == null || !mounted) return;
    if (action.tone == UndoTone.warning) {
      if (_topActive && identical(_topSlot, action)) return;
      setState(() {
        _topSlot = action;
        _topActive = true;
      });
      final hasAction = action.viewLabel != null || action.undoable;
      final target = action;
      _topCountdown.start(Duration(seconds: hasAction ? 6 : 5), () => _closeTop(target));
      _syncTopPause();
      _topAnim.forward(from: 0);
      return;
    }

    final dialogOpen = appDialogOpenCount.value > 0;
    if (dialogOpen) {
      // Suppressed messages are dropped, never queued for after the dialog.
      _closeBottom(null, false);
      _dismissFromProvider(action);
      return;
    }
    if (_bottomActive && identical(_bottomSlot, action)) return;
    setState(() {
      _bottomSlot = action;
      _bottomActive = true;
    });
    final hasAction = action.undoable || action.viewLabel != null;
    final durationMs = action.tone == UndoTone.info ? 3000 : (hasAction ? 4500 : 3000);
    final target = action;
    _bottomCountdown.start(Duration(milliseconds: durationMs), () => _closeBottom(target));
    _syncBottomPause();
    _bottomAnim.forward(from: 0);
  }

  void _dismissFromProvider(UndoAction target) {
    if (!identical(ref.read(undoControllerProvider), target)) return;
    ref.read(undoControllerProvider.notifier).dismiss(target);
  }

  void _closeTop([UndoAction? target]) {
    final current = _topSlot;
    if (!_topActive || current == null) return;
    if (target != null && !identical(current, target)) return;
    setState(() => _topActive = false);
    _topCountdown.cancel();
    _topAnim.reverse();
    _dismissFromProvider(current);
  }

  void _closeBottom([UndoAction? target, bool syncProvider = true]) {
    final current = _bottomSlot;
    if (!_bottomActive || current == null) return;
    if (target != null && !identical(current, target)) return;
    setState(() => _bottomActive = false);
    _bottomCountdown.cancel();
    _bottomAnim.reverse();
    if (syncProvider) _dismissFromProvider(current);
  }

  void _undoSlot(UndoAction action) {
    unawaited(ref.read(undoControllerProvider.notifier).undoAction(action));
  }

  void _syncTopPause() {
    if (_topPointerDown || _topHovering) {
      _topCountdown.pause();
    } else {
      _topCountdown.resume();
    }
  }

  void _onDialogOpenCountChanged() {
    if (!mounted) return;
    if (appDialogOpenCount.value > 0) _closeBottom();
  }

  void _syncBottomPause() {
    if (_bottomPointerDown || _bottomHovering) {
      _bottomCountdown.pause();
    } else {
      _bottomCountdown.resume();
    }
  }

  bool get _hasMiniDisc {
    final path = _location;
    if (RegExp(r'^/(library|mine)/settings(/|$)').hasMatch(path)) return false;
    if (RegExp(r'^/(library|mine)/sources$').hasMatch(path) || path == '/sources') return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<UndoAction?>(undoControllerProvider, _handleProviderEvent);
    final colors = appColorsOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final media = MediaQuery.of(context);
    final reduced = media.disableAnimations;

    final topAction = _topSlot;
    final bottomAction = _bottomSlot;

    final keyboard = media.viewInsets.bottom;
    final bottomOffset = keyboard > 0
        ? keyboard + 8
        : (_hasMiniDisc ? 124.0 : 32.0) + media.viewPadding.bottom;
    final topOffset = media.viewPadding.top + UiTokens.importantToastTopOffset;
    // Start just above the viewport (safeTop offset + card height margin) so
    // most of the 320ms entry is visible travel rather than offscreen motion.
    final slideDistance = topOffset + 160;

    return Positioned.fill(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (topAction != null)
            Positioned(
              top: topOffset,
              left: 16,
              right: 16,
              child: AnimatedBuilder(
                animation: _topAnim,
                builder: (context, child) {
                  final rawValue = _topAnim.value.clamp(0.0, 1.0);
                  final value = _topAnim.status == AnimationStatus.reverse
                      ? 1 - Curves.easeIn.transform(1 - rawValue)
                      : Curves.easeOutCubic.transform(rawValue);
                  return Transform.translate(
                    offset: reduced ? Offset.zero : Offset(0, -(1 - value) * slideDistance),
                    child: Opacity(opacity: reduced ? value : 1, child: child),
                  );
                },
                child: Semantics(
                  liveRegion: true,
                  child: Material(
                    type: MaterialType.transparency,
                    child: _SwipeDismiss(
                      resetToken: topAction,
                      onDismiss: () => _closeTop(topAction),
                      onSwipeExitStart: () {
                        _topCountdown.cancel();
                        _topPointerDown = false;
                      },
                      onHoldChanged: (holding) {
                        _topPointerDown = holding;
                        _syncTopPause();
                      },
                      onHoverChanged: (hovering) {
                        _topHovering = hovering;
                        _syncTopPause();
                      },
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                        decoration: BoxDecoration(
                          color: UiColors.elevatedSurface(context),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: UiColors.elevatedBorder(context)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x2E192B33),
                              blurRadius: 18,
                              offset: Offset(0, 8),
                            ),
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
                            Expanded(
                              child: Text(
                                topAction.message,
                                style: TextStyle(
                                  color: dark ? const Color(0xFFECF2F5) : colors.text,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (topAction.viewLabel != null)
                              UiButton(
                                label: topAction.viewLabel!,
                                variant: UiButtonVariant.text,
                                onPressed: () {
                                  _closeTop(topAction);
                                  topAction.onView?.call();
                                },
                              ),
                            if (topAction.undoable)
                              UiButton(
                                label: l10n.undo,
                                variant: UiButtonVariant.text,
                                onPressed: () => _undoSlot(topAction),
                              ),
                            UiIconButton(
                              icon: MinusicIcons.close,
                              plain: true,
                              iconSize: 20,
                              size: 48,
                              semanticLabel: l10n.close,
                              onPressed: () => _closeTop(topAction),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (bottomAction != null)
            ValueListenableBuilder<int>(
              valueListenable: appDialogOpenCount,
              builder: (context, dialogCount, _) => dialogCount > 0
                  ? const SizedBox.shrink()
                  : Positioned(
                      bottom: bottomOffset,
                      left: 16,
                      right: 16,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 360),
                          child: Semantics(
                            liveRegion: true,
                            child: Material(
                              type: MaterialType.transparency,
                              child: FadeTransition(
                                opacity: CurvedAnimation(
                                  parent: _bottomAnim,
                                  curve: Curves.easeOut,
                                ),
                                child: _SwipeDismiss(
                                  resetToken: bottomAction,
                                  onDismiss: () => _closeBottom(bottomAction),
                                  onSwipeExitStart: () {
                                    _bottomCountdown.cancel();
                                    _bottomPointerDown = false;
                                  },
                                  onHoldChanged: (holding) {
                                    _bottomPointerDown = holding;
                                    _syncBottomPause();
                                  },
                                  onHoverChanged: (hovering) {
                                    _bottomHovering = hovering;
                                    _syncBottomPause();
                                  },
                                  child: Container(
                                    constraints: const BoxConstraints(minHeight: 48),
                                    padding: EdgeInsets.fromLTRB(
                                      18,
                                      (bottomAction.viewLabel != null || bottomAction.undoable)
                                          ? 0
                                          : 11,
                                      (bottomAction.viewLabel != null || bottomAction.undoable)
                                          ? 8
                                          : 18,
                                      (bottomAction.viewLabel != null || bottomAction.undoable)
                                          ? 0
                                          : 11,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colors.opaqueSurface,
                                      borderRadius: BorderRadius.circular(24),
                                      border: Border.all(color: colors.line),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x2E192B33),
                                          blurRadius: 18,
                                          offset: Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        MinusicIcon(
                                          bottomAction.tone == UndoTone.info
                                              ? MinusicIcons.info
                                              : MinusicIcons.circleCheck,
                                          size: 18,
                                          color: dark ? colors.accentFg : colors.accent,
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Padding(
                                            padding: EdgeInsets.symmetric(
                                              vertical:
                                                  (bottomAction.viewLabel != null ||
                                                      bottomAction.undoable)
                                                  ? 8
                                                  : 0,
                                            ),
                                            child: Text(
                                              bottomAction.message,
                                              style: TextStyle(
                                                color: dark ? const Color(0xFFECF2F5) : colors.text,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ),
                                        ),
                                        if (bottomAction.viewLabel != null) ...[
                                          const SizedBox(width: 8),
                                          UiButton(
                                            label: bottomAction.viewLabel!,
                                            variant: UiButtonVariant.text,
                                            onPressed: () {
                                              _closeBottom(bottomAction);
                                              bottomAction.onView?.call();
                                            },
                                          ),
                                        ] else if (bottomAction.undoable) ...[
                                          const SizedBox(width: 8),
                                          UiButton(
                                            label: l10n.undo,
                                            variant: UiButtonVariant.text,
                                            onPressed: () => _undoSlot(bottomAction),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
        ],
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

/// Shared horizontal swipe-to-dismiss wrapper: tracks finger 1:1 while
/// dragging. Releasing past threshold slides out horizontally along the
/// swipe direction (180ms easeOut) and fades out before calling [onDismiss];
/// shorter drags spring back to center in 180ms easeOut.
class _SwipeDismiss extends StatefulWidget {
  const _SwipeDismiss({
    required this.child,
    required this.onDismiss,
    this.resetToken,
    this.onHoldChanged,
    this.onHoverChanged,
    this.onSwipeExitStart,
  });

  final Widget child;
  final VoidCallback onDismiss;
  final Object? resetToken;
  final ValueChanged<bool>? onHoldChanged;
  final ValueChanged<bool>? onHoverChanged;
  final VoidCallback? onSwipeExitStart;

  @override
  State<_SwipeDismiss> createState() => _SwipeDismissState();
}

class _SwipeDismissState extends State<_SwipeDismiss> with SingleTickerProviderStateMixin {
  late final AnimationController _settleController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );

  var _dx = 0.0;
  var _startDx = 0.0;
  var _targetDx = 0.0;
  Curve _curve = Curves.easeOut;
  var _exiting = false;

  @override
  void initState() {
    super.initState();
    _settleController.addListener(_onSettleTick);
    _settleController.addStatusListener(_onSettleStatus);
  }

  @override
  void dispose() {
    _settleController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _SwipeDismiss oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.resetToken, oldWidget.resetToken)) {
      _settleController.stop();
      _exiting = false;
      if (_dx != 0) _dx = 0;
    }
  }

  void _onSettleTick() {
    final t = _curve.transform(_settleController.value).clamp(0.0, 1.0);
    setState(() => _dx = _startDx + (_targetDx - _startDx) * t);
  }

  void _onSettleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _exiting && mounted) {
      widget.onDismiss();
    }
  }

  void _startSpringBack() {
    _exiting = false;
    _startDx = _dx;
    _targetDx = 0;
    _curve = Curves.easeOut;
    _settleController.duration = const Duration(milliseconds: 180);
    _settleController.forward(from: 0);
  }

  void _onDragStart() {
    if (_exiting) return;
    _settleController.stop();
    setState(() {});
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_exiting) return;
    setState(() => _dx += details.delta.dx);
  }

  void _onDragEnd(DragEndDetails details) {
    if (_exiting) return;
    final velocity = details.primaryVelocity ?? 0;
    if (_dx.abs() < 64 && velocity.abs() < 500) {
      _startSpringBack();
      return;
    }
    widget.onSwipeExitStart?.call();
    if (MediaQuery.disableAnimationsOf(context)) {
      widget.onDismiss();
      return;
    }
    final direction = velocity.abs() >= 500 ? velocity.sign : (_dx != 0 ? _dx.sign : 1.0);
    _exiting = true;
    _startDx = _dx;
    _targetDx = direction * (MediaQuery.sizeOf(context).width + 64);
    _curve = Curves.easeOut;
    _settleController.duration = const Duration(milliseconds: 180);
    _settleController.forward(from: 0);
  }

  void _onDragCancel() {
    if (_exiting) return;
    _startSpringBack();
  }

  @override
  Widget build(BuildContext context) {
    final opacity = _exiting
        ? (1 - _settleController.value).clamp(0.0, 1.0)
        : 1 - (_dx.abs() / 180).clamp(0.0, 0.85);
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
          onHorizontalDragStart: (_) => _onDragStart(),
          onHorizontalDragUpdate: _onDragUpdate,
          onHorizontalDragEnd: _onDragEnd,
          onHorizontalDragCancel: _onDragCancel,
          child: Transform.translate(
            offset: Offset(_dx, 0),
            child: Opacity(opacity: opacity, child: widget.child),
          ),
        ),
      ),
    );
  }
}
