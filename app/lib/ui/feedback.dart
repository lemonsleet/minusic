import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/tokens.dart';

enum UiToastTone { info, success, important }

/// A single toast entry. [important] tone pins to the top slot with a danger
/// bar and manual close; [info] / [success] use the bottom message capsule.
@immutable
class UiToast {
  const UiToast({
    required this.message,
    this.tone = UiToastTone.success,
    this.actionLabel,
    this.onAction,
    this.icon,
  });

  final String message;
  final UiToastTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final MinusicIconData? icon;
}

/// Root-overlay toast host. Mount once above the [Navigator] (e.g. in
/// `MaterialApp.builder`). Bottom and top slots are independent: one
/// bottom capsule and one important card can coexist without overlap.
///
/// Usage:
/// ```dart
/// final key = GlobalKey<UiToastHostState>();
/// MaterialApp(builder: (c, child) => UiToastHost(key: key, child: child));
/// key.currentState!.show(const UiToast(message: '已加入队列'));
/// ```
class UiToastHost extends StatefulWidget {
  const UiToastHost({super.key, this.child});

  final Widget? child;

  @override
  State<UiToastHost> createState() => UiToastHostState();
}

class UiToastHostState extends State<UiToastHost> {
  UiToast? _bottom;
  UiToast? _important;
  Timer? _bottomTimer;

  @override
  void dispose() {
    _bottomTimer?.cancel();
    super.dispose();
  }

  /// Shows a toast. Info/success replaces the bottom capsule; important
  /// replaces the top card. Bottom auto-dismisses in 3s (4.5s with action);
  /// important requires manual close or [dismissImportant].
  void show(UiToast toast) {
    if (toast.tone == UiToastTone.important) {
      setState(() => _important = toast);
      return;
    }
    setState(() => _bottom = toast);
    _scheduleBottom(toast);
  }

  void _scheduleBottom(UiToast? toast) {
    _bottomTimer?.cancel();
    if (toast == null) return;
    final hasAction = toast.actionLabel != null;
    _bottomTimer = Timer(Duration(milliseconds: hasAction ? 4500 : 3000), () {
      if (mounted && identical(_bottom, toast)) {
        setState(() => _bottom = null);
      }
    });
  }

  void pauseBottomTimer() => _bottomTimer?.cancel();

  void resumeBottomTimer() => _scheduleBottom(_bottom);

  void dismissBottom() {
    _bottomTimer?.cancel();
    if (_bottom != null) setState(() => _bottom = null);
  }

  void dismissImportant() {
    if (_important != null) setState(() => _important = null);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final bottom = keyboard > 0 ? keyboard + 8 : UiTokens.toastBottomOffset;

    return Stack(
      textDirection: Directionality.of(context),
      children: [
        if (widget.child != null) widget.child!,
        if (_bottom != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: bottom,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: UiTokens.toastMaxWidth),
                child: UiToastCard(
                  toast: _bottom!,
                  onDismiss: dismissBottom,
                  onHover: (hovering) {
                    if (hovering) {
                      pauseBottomTimer();
                    } else {
                      resumeBottomTimer();
                    }
                  },
                ),
              ),
            ),
          ),
        if (_important != null)
          Positioned(
            top: media.padding.top + UiTokens.importantToastTopOffset,
            left: 16,
            right: 16,
            child: UiToastCard(toast: _important!, onDismiss: dismissImportant),
          ),
      ],
    );
  }
}

/// Visual toast card used by [UiToastHost]; also usable standalone in tests.
/// Supports horizontal swipe-to-dismiss (pointer drag).
class UiToastCard extends StatefulWidget {
  const UiToastCard({super.key, required this.toast, this.onDismiss, this.onHover});

  final UiToast toast;
  final VoidCallback? onDismiss;
  final ValueChanged<bool>? onHover;

  @override
  State<UiToastCard> createState() => _UiToastCardState();
}

class _UiToastCardState extends State<UiToastCard> {
  double _dragX = 0;

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    setState(() => _dragX += details.delta.dx);
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (_dragX.abs() > 60 || (details.primaryVelocity?.abs() ?? 0) > 500) {
      widget.onDismiss?.call();
    } else {
      setState(() => _dragX = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = UiColors.of(context);
    final dark = UiColors.isDark(context);
    final important = widget.toast.tone == UiToastTone.important;

    final icon =
        widget.toast.icon ??
        (important
            ? MinusicIcons.alert
            : widget.toast.tone == UiToastTone.success
            ? MinusicIcons.check
            : MinusicIcons.info);
    final iconColor = important
        ? colors.danger
        : dark
        ? colors.accentFg
        : colors.accent;

    final card = MouseRegion(
      onEnter: widget.onHover == null ? null : (_) => widget.onHover!(true),
      onExit: widget.onHover == null ? null : (_) => widget.onHover!(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: _onHorizontalDragUpdate,
        onHorizontalDragEnd: _onHorizontalDragEnd,
        child: Transform.translate(
          offset: Offset(_dragX, 0),
          child: AnimatedOpacity(
            opacity: (_dragX.abs() / 160).clamp(0.0, 1.0) > 0
                ? (1 - (_dragX.abs() / 160).clamp(0.0, 0.9))
                : 1,
            duration: UiTokens.short,
            child: Container(
              constraints: BoxConstraints(minHeight: important ? 56 : UiTokens.controlMinHeight),
              padding: important
                  ? const EdgeInsets.fromLTRB(14, 10, 6, 10)
                  : const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              decoration: BoxDecoration(
                color: UiColors.elevatedSurface(context),
                borderRadius: BorderRadius.circular(
                  important ? UiTokens.radiusAlert : UiTokens.radiusToast,
                ),
                border: Border.all(color: UiColors.elevatedBorder(context)),
                boxShadow: [
                  BoxShadow(
                    color: colors.text.withValues(alpha: 0.18),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: important ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  if (important)
                    Container(
                      width: 4,
                      height: 36,
                      decoration: BoxDecoration(
                        color: colors.danger,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  if (important) const SizedBox(width: UiTokens.space2 + 2),
                  MinusicIcon(icon, size: important ? 20 : 18, color: iconColor),
                  const SizedBox(width: UiTokens.space2),
                  Flexible(
                    fit: important ? FlexFit.tight : FlexFit.loose,
                    child: Text(
                      widget.toast.message,
                      style: UiTypography.body(context)
                          .copyWith(fontWeight: important ? FontWeight.w600 : FontWeight.w400),
                    ),
                  ),
                  if (widget.toast.actionLabel != null) ...[
                    const SizedBox(width: UiTokens.space2),
                    GestureDetector(
                      onTap: widget.toast.onAction,
                      child: Text(
                        widget.toast.actionLabel!,
                        style: UiTypography.body(context)
                            .copyWith(color: colors.accentFg, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                  if (important) ...[
                    const SizedBox(width: UiTokens.space1),
                    Semantics(
                      button: true,
                      label: MaterialLocalizations.of(context).closeButtonTooltip,
                      child: GestureDetector(
                        onTap: widget.onDismiss,
                        child: SizedBox(
                          width: UiTokens.touchMin,
                          height: UiTokens.touchMin,
                          child: Center(
                            child: MinusicIcon(
                              MinusicIcons.close,
                              size: UiTokens.iconSizeMd,
                              color: colors.muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return Semantics(
      liveRegion: true,
      child: Material(type: MaterialType.transparency, child: card),
    );
  }
}

enum UiInlineTone { success, warning, info }

/// Page-local inline feedback for persistent page state (scan/source/batch
/// summaries). Transient action feedback goes through [UiToastHost].
class UiInlineFeedback extends StatelessWidget {
  const UiInlineFeedback({
    super.key,
    required this.text,
    this.tone = UiInlineTone.success,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
  });

  final String text;
  final UiInlineTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = UiColors.of(context);
    final warning = tone == UiInlineTone.warning;
    final icon = switch (tone) {
      UiInlineTone.warning => MinusicIcons.alert,
      UiInlineTone.info => MinusicIcons.info,
      UiInlineTone.success => MinusicIcons.check,
    };

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: UiTokens.space3,
          vertical: UiTokens.space2 + 2,
        ),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border.all(color: warning ? colors.danger : colors.line),
          borderRadius: BorderRadius.circular(UiTokens.radiusRow),
        ),
        child: Row(
          children: [
            MinusicIcon(
              icon,
              size: UiTokens.iconSizeSm,
              color: warning ? colors.danger : colors.accentFg,
            ),
            const SizedBox(width: UiTokens.space2),
            Expanded(
              child: Text(
                text,
                style: UiTypography.secondary(context).copyWith(color: colors.text),
              ),
            ),
            if (actionLabel != null)
              GestureDetector(
                onTap: onAction,
                child: Padding(
                  padding: const EdgeInsets.all(UiTokens.space2),
                  child: Text(
                    actionLabel!,
                    style: UiTypography.secondary(context)
                        .copyWith(color: colors.accentFg, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            if (onDismiss != null)
              UiPressable(
                onTap: onDismiss,
                semanticLabel: MaterialLocalizations.of(context).closeButtonTooltip,
                builder: (context, pressed) => SizedBox(
                  width: UiTokens.touchMin,
                  height: UiTokens.touchMin,
                  child: Center(
                    child: MinusicIcon(
                      MinusicIcons.close,
                      size: UiTokens.iconSizeSm,
                      color: pressed ? colors.text : colors.muted,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
