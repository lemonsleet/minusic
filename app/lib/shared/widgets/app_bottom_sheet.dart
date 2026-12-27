import 'package:flutter/gestures.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';

/// Single modal entry for every bottom sheet in the app.
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool useRootNavigator = true,
  bool isScrollControlled = true,
  BoxConstraints? constraints,
}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: useRootNavigator,
    isScrollControlled: isScrollControlled,
    useSafeArea: true,
    enableDrag: false,
    showDragHandle: false,
    isDismissible: true,
    elevation: 0,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: dark ? 0.56 : 0.36),
    constraints: constraints ?? const BoxConstraints(maxWidth: 640),
    builder: (sheetContext) => AppBottomSheet(child: builder(sheetContext)),
  );
}

/// Shared surface + unified vertical pull handling.
///
/// Non-scroll regions use a normal arena recognizer (so winning cancels InkWell
/// taps cleanly). Scrollable regions stay driven by the list's own recognizer
/// and convert start-edge overscroll deltas into sheet movement, avoiding two
/// recognizers dragging at once. Curve linearization and release Split curves
/// go through BottomSheet's own onDragStart/onDragEnd hooks.
class AppBottomSheet extends StatefulWidget {
  const AppBottomSheet({super.key, required this.child});

  final Widget child;

  @override
  State<AppBottomSheet> createState() => _AppBottomSheetState();
}

class _AppBottomSheetState extends State<AppBottomSheet> {
  var _draggingSheet = false;
  var _overscrollSession = false;
  int? _pointer;
  VelocityTracker? _velocityTracker;

  static const _dismissFlingVelocity = 700.0;
  static const _closeThreshold = 0.5;

  BottomSheet? get _sheet => context.findAncestorWidgetOfExactType<BottomSheet>();

  @override
  void dispose() {
    _draggingSheet = false;
    _overscrollSession = false;
    _pointer = null;
    super.dispose();
  }

  bool _routeSafeToMove() {
    if (!mounted) return false;
    final sheet = _sheet;
    final controller = sheet?.animationController;
    final route = ModalRoute.of(context);
    return sheet != null &&
        controller != null &&
        route != null &&
        route.isCurrent &&
        controller.status != AnimationStatus.reverse;
  }

  double get _sheetHeight => (context.size?.height ?? 560).clamp(240.0, 2000.0);

  void _applyPullDelta(double dy) {
    if (!_routeSafeToMove()) return;
    final controller = _sheet!.animationController!;
    final next = (controller.value - dy / _sheetHeight).clamp(0.0, 1.0);
    if (controller.value != next) controller.value = next;
  }

  void _settleOrClose(double velocityY) {
    if (!_routeSafeToMove()) return;
    final sheet = _sheet!;
    final controller = sheet.animationController!;
    final height = _sheetHeight;
    var closing = false;
    if (velocityY > _dismissFlingVelocity && controller.value > 0.0) {
      final flingVelocity = -velocityY / height;
      controller.fling(velocity: flingVelocity);
      if (flingVelocity < 0) closing = true;
    } else if (controller.value < _closeThreshold) {
      if (controller.value > 0.0) controller.fling(velocity: -1.0);
      closing = true;
    } else {
      controller.forward();
    }
    final details = DragEndDetails(
      primaryVelocity: velocityY,
      velocity: Velocity(pixelsPerSecond: Offset(0, velocityY)),
    );
    sheet.onDragEnd?.call(details, isClosing: closing);
    if (closing && (ModalRoute.of(context)?.isCurrent ?? false)) {
      sheet.onClosing();
    }
  }

  // Raw pointer lifecycle is only used for velocity sampling and for ending
  // overscroll-driven sessions; moves are never applied here.
  void _onPointerDown(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _overscrollSession = false;
    _velocityTracker = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    _velocityTracker?.addPosition(event.timeStamp, event.position);
  }

  void _onPointerUp(PointerUpEvent event) {
    if (event.pointer != _pointer) return;
    _velocityTracker?.addPosition(event.timeStamp, event.position);
    final velocityY = _velocityTracker?.getVelocity().pixelsPerSecond.dy ?? 0.0;
    final wasOverscroll = _overscrollSession;
    _clearPointer();
    if (wasOverscroll) _settleOrClose(velocityY);
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (event.pointer != _pointer) return;
    final wasOverscroll = _overscrollSession;
    _clearPointer();
    if (wasOverscroll) _settleOrClose(0);
  }

  void _clearPointer() {
    _pointer = null;
    _velocityTracker = null;
    _overscrollSession = false;
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification is OverscrollNotification &&
        notification.metrics.axis == Axis.vertical &&
        notification.dragDetails != null &&
        notification.overscroll < 0 &&
        notification.metrics.pixels <= notification.metrics.minScrollExtent + 1.0) {
      if (_pointer == null || _draggingSheet) return false;
      if (!_overscrollSession) {
        if (!_routeSafeToMove()) return false;
        _overscrollSession = true;
        final details = notification.dragDetails!;
        _sheet?.onDragStart?.call(DragStartDetails(globalPosition: details.globalPosition));
      }
      // Negative start-side overscroll corresponds to positive finger dy.
      _applyPullDelta(-notification.overscroll);
    }
    return false;
  }

  void _onRecognizedStart(Offset position) {
    if (!_routeSafeToMove()) return;
    _draggingSheet = true;
    _sheet?.onDragStart?.call(DragStartDetails(globalPosition: position));
  }

  void _onRecognizedUpdate(double dy) {
    if (_draggingSheet) _applyPullDelta(dy);
  }

  void _onRecognizedEnd(double velocityY) {
    if (!_draggingSheet) return;
    _draggingSheet = false;
    _settleOrClose(velocityY);
  }

  void _onRecognizedCancel() {
    if (!_draggingSheet) return;
    _draggingSheet = false;
    if (_routeSafeToMove()) {
      final sheet = _sheet!;
      sheet.animationController?.forward();
      sheet.onDragEnd?.call(
        DragEndDetails(primaryVelocity: 0, velocity: Velocity.zero),
        isClosing: false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    final l10n = AppLocalizations.of(context)!;
    final radius = BorderRadius.circular(28)
        .copyWith(bottomLeft: Radius.zero, bottomRight: Radius.zero);
    void closeSheet() {
      if (context.mounted) Navigator.of(context).maybePop();
    }

    final handle = Semantics(
      button: true,
      label: l10n.sheetDragHandleLabel,
      onTap: closeSheet,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: closeSheet,
          child: SizedBox(
            height: 40,
            width: double.infinity,
            child: Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.muted.withValues(alpha: 0.34),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return NotificationListener<ScrollNotification>(
      onNotification: _onScrollNotification,
      child: Listener(
        behavior: HitTestBehavior.deferToChild,
        onPointerDown: _onPointerDown,
        onPointerMove: _onPointerMove,
        onPointerUp: _onPointerUp,
        onPointerCancel: _onPointerCancel,
        child: RawGestureDetector(
          excludeFromSemantics: true,
          gestures: <Type, GestureRecognizerFactory>{
            _PanelPullGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<_PanelPullGestureRecognizer>(
                  () => _PanelPullGestureRecognizer(
                    onStart: _onRecognizedStart,
                    onUpdate: _onRecognizedUpdate,
                    onEnd: _onRecognizedEnd,
                    onCancel: _onRecognizedCancel,
                  ),
                  (_) {},
                ),
          },
          child: Material(
            color: colors.surface,
            elevation: 10,
            shadowColor: colors.text.withValues(alpha: 0.22),
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: BorderSide(color: colors.line.withValues(alpha: 0.85)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                handle,
                Flexible(child: widget.child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Arena participant that wins only when competing recognizers reject (e.g.
/// finger pull exceeds touch slop on non-scroll content or on header areas).
class _PanelPullGestureRecognizer extends OneSequenceGestureRecognizer {
  _PanelPullGestureRecognizer({
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
    required this.onCancel,
  });

  final void Function(Offset position) onStart;
  final void Function(double deltaY) onUpdate;
  final void Function(double velocityY) onEnd;
  final void Function() onCancel;

  int? _pointer;
  var _accepted = false;
  late Offset _lastPosition;
  VelocityTracker? _velocityTracker;
  var _totalDx = 0.0;
  var _totalDy = 0.0;

  @override
  String get debugDescription => 'panel-pull';

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (_pointer != null) return;
    super.addAllowedPointer(event);
    _pointer = event.pointer;
    _lastPosition = event.position;
    _velocityTracker = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
    _totalDx = 0;
    _totalDy = 0;
    _accepted = false;
  }

  @override
  void handleNonAllowedPointer(PointerDownEvent event) {}

  @override
  void handleEvent(PointerEvent event) {
    if (event.pointer != _pointer) return;
    if (event is PointerMoveEvent) {
      _velocityTracker?.addPosition(event.timeStamp, event.position);
      final delta = event.position - _lastPosition;
      _lastPosition = event.position;
      if (_accepted) {
        onUpdate(delta.dy);
      } else {
        _totalDx += delta.dx;
        _totalDy += delta.dy;
        // Yield early on clear upward/horizontal intent so scrolling/carousels win.
        if (_totalDy < -kTouchSlop || _totalDx.abs() > _totalDy.abs() * 1.2) {
          resolve(GestureDisposition.rejected);
          stopTrackingPointer(event.pointer);
        }
      }
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      var velocityY = 0.0;
      if (event is PointerUpEvent) {
        _velocityTracker?.addPosition(event.timeStamp, event.position);
        velocityY = _velocityTracker?.getVelocity().pixelsPerSecond.dy ?? 0;
      }
      final wasAccepted = _accepted;
      _accepted = false;
      if (wasAccepted) {
        onEnd(velocityY);
      } else {
        resolve(GestureDisposition.rejected);
      }
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void acceptGesture(int pointer) {
    if (pointer == _pointer && !_accepted) {
      _accepted = true;
      onStart(_lastPosition);
    }
  }

  @override
  void rejectGesture(int pointer) {
    if (pointer != _pointer) return;
    final wasAccepted = _accepted;
    _accepted = false;
    if (wasAccepted) onCancel();
    stopTrackingPointer(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    resolve(GestureDisposition.rejected);
    _pointer = null;
    _accepted = false;
    _velocityTracker = null;
    _totalDx = 0;
    _totalDy = 0;
  }
}

/// Icon container on the left, text immediately to its right (12–16dp gap).
class AppSheetActionRow extends StatelessWidget {
  const AppSheetActionRow({
    super.key,
    required this.icon,
    required this.label,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.enabled = true,
    this.accent = false,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool enabled;
  final bool accent;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    final active = enabled && onTap != null;
    final iconTint = !active
        ? colors.muted.withValues(alpha: 0.55)
        : iconColor != null
        ? iconColor!
        : accent
        ? colors.accentFg
        : colors.text;
    final boxColor = !active
        ? colors.line.withValues(alpha: 0.25)
        : accent
        ? colors.accentSoft
        : Color.lerp(colors.surface, colors.accentSoft, 0.62)!;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: active ? onTap : null,
          borderRadius: BorderRadius.circular(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 58),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: boxColor,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: ExcludeSemantics(child: Icon(icon, size: 21, color: iconTint)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: active ? colors.text : colors.muted,
                            fontWeight: FontWeight.w500,
                            height: 1.25,
                          ),
                        ),
                        if (subtitle != null && subtitle!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style: TextStyle(
                              color: accent && active ? colors.accentFg : colors.muted,
                              fontSize: 12,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (trailing != null) ...[const SizedBox(width: 10), trailing!],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

InputDecoration appInputDecoration({
  required BuildContext context,
  String? hintText,
  String? labelText,
  Widget? prefixIcon,
  Widget? suffixIcon,
  String? errorText,
  String? helperText,
  bool isDense = false,
}) {
  final colors = appColorsOf(context);
  final error = Theme.of(context).colorScheme.error;
  final borderRadius = BorderRadius.circular(16);
  return InputDecoration(
    hintText: hintText,
    counterText: '',
    labelText: labelText,
    errorText: errorText,
    helperText: helperText,
    filled: true,
    isDense: isDense,
    fillColor: Color.lerp(colors.surface, colors.accentSoft, 0.32),
    hintStyle: TextStyle(color: colors.muted, fontSize: 14),
    labelStyle: TextStyle(color: colors.muted, fontSize: 14),
    errorStyle: TextStyle(color: error, fontSize: 12, height: 1.3),
    helperStyle: TextStyle(color: colors.muted, fontSize: 12, height: 1.35),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    prefixIcon: prefixIcon,
    prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 48),
    suffixIcon: suffixIcon,
    enabledBorder: OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: BorderSide(color: colors.line.withValues(alpha: 0.95)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: BorderSide(color: colors.accent, width: 1.6),
    ),
    disabledBorder: OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: BorderSide(color: colors.line.withValues(alpha: 0.5)),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: BorderSide(color: error.withValues(alpha: 0.8)),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: BorderSide(color: error, width: 1.6),
    ),
  );
}

ButtonStyle appFilledButtonStyle(BuildContext context, {double minHeight = 52}) {
  final colors = appColorsOf(context);
  return FilledButton.styleFrom(
    minimumSize: Size(48, minHeight),
    backgroundColor: colors.accent,
    foregroundColor: Theme.of(context).colorScheme.onPrimary,
    disabledBackgroundColor: colors.muted.withValues(alpha: 0.28),
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
  );
}

Widget appSheetCheckboxTile({
  Key? key,
  required String label,
  String? subtitle,
  required bool? value,
  bool tristate = false,
  ValueChanged<bool?>? onChanged,
}) {
  return Builder(
    builder: (context) {
      final colors = appColorsOf(context);
      final checked = value == true;
      return CheckboxListTile(
        key: key,
        value: value,
        tristate: tristate,
        onChanged: onChanged,
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        tileColor: checked ? colors.accentSoft.withValues(alpha: 0.42) : Colors.transparent,
        activeColor: colors.accent,
        checkColor: Theme.of(context).colorScheme.onPrimary,
        title: Row(
          children: [
            ExcludeSemantics(
              child: Icon(Icons.category_outlined, size: 18, color: colors.accentFg),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: colors.text, fontSize: 15, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        subtitle: subtitle == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(left: 26, top: 2),
                child: Text(subtitle, style: TextStyle(color: colors.muted, fontSize: 12)),
              ),
      );
    },
  );
}
