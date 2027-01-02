import 'dart:math' as math;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/springs.dart';
import 'package:minusic/ui/tokens.dart';

/// Reusable press-feedback shell: 90ms background change only (MOTION.md),
/// min 48×48dp touch target, built-in [Semantics] button state, keyboard
/// Enter/Space activation and a 2dp focus ring with 2dp outer offset.
///
/// [builder] receives the current pressed state so the caller can pick a
/// semantic color instead of a hardcoded one.
class UiPressable extends StatefulWidget {
  const UiPressable({
    super.key,
    required this.builder,
    this.onTap,
    this.onLongPress,
    this.enabled = true,
    this.button = true,
    this.selected,
    this.semanticLabel,
    this.excludeSemantics = false,
    this.pressScale = 1.0,
    this.focusNode,
    this.autofocus = false,
    this.focusRing = true,
    this.focusRingCircle = false,
    this.focusRingInset = EdgeInsets.zero,
  });

  final Widget Function(BuildContext context, bool pressed) builder;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool enabled;
  final bool button;
  final bool? selected;
  final String? semanticLabel;
  final bool excludeSemantics;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool focusRing;
  final bool focusRingCircle;
  final EdgeInsets focusRingInset;

  /// Optional card press scale (0.97 for cards; 1.0 = no scale).
  final double pressScale;

  @override
  State<UiPressable> createState() => _UiPressableState();
}

class _UiPressableState extends State<UiPressable> with SingleTickerProviderStateMixin {
  var _pressed = false;
  var _focused = false;
  late final AnimationController _scaleController = AnimationController(vsync: this, value: 1);

  bool get _active => widget.enabled && (widget.onTap != null || widget.onLongPress != null);

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  void _activate() {
    if (!_active) return;
    widget.onTap?.call();
  }

  void _setPressed(bool value) {
    if (_pressed != value && mounted) setState(() => _pressed = value);
    if (!widget.enabled || widget.pressScale == 1.0) return;
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      _scaleController.value = 1;
      return;
    }
    if (value) {
      _scaleController.animateTo(
        widget.pressScale,
        duration: UiTokens.inline,
        curve: Curves.easeOut,
      );
    } else {
      _scaleController.animateWith(
        SpringSimulation(AppSprings.press, _scaleController.value, 1.0, 0),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final child = widget.builder(context, _active && _pressed);
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final visual = widget.pressScale == 1.0
        ? child
        : AnimatedBuilder(
            animation: _scaleController,
            child: child,
            builder: (context, inner) =>
                reduced ? inner! : Transform.scale(scale: _scaleController.value, child: inner),
          );
    final showRing = widget.focusRing && _focused && _active;
    final focusColor = UiColors.of(context).accentFg;
    final interactive = Semantics(
      button: widget.button,
      enabled: _active,
      selected: widget.selected,
      label: widget.semanticLabel,
      onTap: _active && widget.onTap != null ? _activate : null,
      child: CallbackShortcuts(
        bindings: _active
            ? {
                const SingleActivator(LogicalKeyboardKey.enter): _activate,
                const SingleActivator(LogicalKeyboardKey.space): _activate,
              }
            : const <ShortcutActivator, VoidCallback>{},
        child: Focus(
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          canRequestFocus: _active,
          skipTraversal: !_active,
          onFocusChange: (value) {
            if (_focused != value && mounted) setState(() => _focused = value);
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: _active ? (_) => _setPressed(true) : null,
            onTapUp: _active ? (_) => _setPressed(false) : null,
            onTapCancel: _active ? () => _setPressed(false) : null,
            onTap: _active ? widget.onTap : null,
            onLongPress: _active
                ? () {
                    _setPressed(false);
                    widget.onLongPress?.call();
                  }
                : null,
            child: CustomPaint(
              foregroundPainter: showRing
                  ? _FocusRingPainter(
                      color: focusColor,
                      circle: widget.focusRingCircle,
                      inset: widget.focusRingInset,
                    )
                  : null,
              child: visual,
            ),
          ),
        ),
      ),
    );
    return widget.excludeSemantics ? ExcludeSemantics(child: interactive) : interactive;
  }
}

class _FocusRingPainter extends CustomPainter {
  _FocusRingPainter({required this.color, required this.circle, required this.inset});

  final Color color;
  final bool circle;
  final EdgeInsets inset;

  @override
  void paint(Canvas canvas, Size size) {
    final base = Rect.fromLTWH(
      inset.left,
      inset.top,
      math.max(0, size.width - inset.horizontal),
      math.max(0, size.height - inset.vertical),
    );
    final ringRect = base.inflate(UiTokens.focusRingOffset + UiTokens.focusRingWidth / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = UiTokens.focusRingWidth
      ..color = color;
    final radius = circle
        ? Radius.circular(ringRect.shortestSide / 2)
        : Radius.circular(ringRect.height / 2);
    canvas.drawRRect(RRect.fromRectAndRadius(ringRect, radius), paint);
  }

  @override
  bool shouldRepaint(covariant _FocusRingPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.circle != circle || oldDelegate.inset != inset;
}

enum UiButtonVariant { primary, secondary, text, icon }

enum UiButtonSize { standard, compact }

class _UiButtonSpec {
  const _UiButtonSpec({
    required this.visualHeight,
    required this.fontSize,
    required this.lineHeight,
    required this.paddingH,
    required this.iconSize,
    required this.iconGap,
    required this.hitInset,
  });

  final double visualHeight;
  final double fontSize;
  final double lineHeight;
  final double paddingH;
  final double iconSize;
  final double iconGap;
  final double hitInset;
}

/// Themed capsule button with primary / secondary / text roles and standard
/// (42dp visual) or compact (38dp visual) sizing inside a ≥48×48dp touch target.
///
/// Uses only semantic [AppColors] tokens: primary uses `accent` (light) or
/// `accentFg` (dark) with the paired `onAccentButton` foreground, secondary
/// uses a surface-adjusted soft fill without border, text is transparent with
/// `accentFg`, and `danger` uses solid `danger` + `onDanger`.
class UiButton extends StatelessWidget {
  const UiButton({
    super.key,
    required this.label,
    this.icon,
    this.variant = UiButtonVariant.primary,
    this.size = UiButtonSize.standard,
    this.onPressed,
    this.semanticLabel,
    this.danger = false,
    this.selected = false,
    this.expanded = false,
    this.playAll = false,
    this.minHeight,
    this.padding,
    this.autofocus = false,
    this.focusNode,
    this.foregroundColor,
  });

  final String label;
  final MinusicIconData? icon;
  final UiButtonVariant variant;
  final UiButtonSize size;
  final VoidCallback? onPressed;
  final String? semanticLabel;
  final bool danger;
  final bool selected;
  final bool expanded;

  /// 「播放全部」契约：默认 132×38 视觉、132×48 热区，大字时扩宽。
  final bool playAll;
  final double? minHeight;
  final EdgeInsetsGeometry? padding;
  final bool autofocus;
  final FocusNode? focusNode;

  /// Optional foreground for text/icon variants on fixed-dark immersive
  /// surfaces. Solid buttons always use their role's paired foreground.
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final colors = UiColors.of(context);
    final enabled = onPressed != null;
    final textLike = variant == UiButtonVariant.text || variant == UiButtonVariant.icon;
    final effectiveSize = textLike ? UiButtonSize.standard : size;
    final spec = switch (effectiveSize) {
      UiButtonSize.standard when textLike => const _UiButtonSpec(
        visualHeight: UiTokens.buttonTextHeight,
        fontSize: UiTokens.buttonTextFontSize,
        lineHeight: UiTokens.buttonTextLineHeight,
        paddingH: UiTokens.buttonTextPaddingH,
        iconSize: UiTokens.buttonCompactIconSize,
        iconGap: UiTokens.buttonCompactIconGap,
        hitInset: UiTokens.buttonTextHitInset,
      ),
      UiButtonSize.standard => const _UiButtonSpec(
        visualHeight: UiTokens.buttonStandardHeight,
        fontSize: UiTokens.buttonStandardFontSize,
        lineHeight: UiTokens.buttonStandardLineHeight,
        paddingH: UiTokens.buttonStandardPaddingH,
        iconSize: UiTokens.buttonStandardIconSize,
        iconGap: UiTokens.buttonStandardIconGap,
        hitInset: UiTokens.buttonStandardHitInset,
      ),
      UiButtonSize.compact => const _UiButtonSpec(
        visualHeight: UiTokens.buttonCompactHeight,
        fontSize: UiTokens.buttonCompactFontSize,
        lineHeight: UiTokens.buttonCompactLineHeight,
        paddingH: UiTokens.buttonCompactPaddingH,
        iconSize: UiTokens.buttonCompactIconSize,
        iconGap: UiTokens.buttonCompactIconGap,
        hitInset: UiTokens.buttonCompactHitInset,
      ),
    };

    final solid = danger || variant == UiButtonVariant.primary;
    final fill = !enabled
        ? (textLike ? Colors.transparent : UiColors.disabledSurface(context))
        : danger
        ? colors.danger
        : variant == UiButtonVariant.primary
        ? UiColors.accentButtonFill(context)
        : variant == UiButtonVariant.secondary || selected
        ? colors.accentSoft
        : Colors.transparent;

    final fg = !enabled
        ? colors.muted
        : solid
        ? (danger ? UiColors.onDanger(context) : UiColors.onAccentButton(context))
        : variant == UiButtonVariant.secondary
        ? UiColors.secondaryText(context, fill)
        : (foregroundColor ?? colors.accentFg);

    final minVisualWidth = textLike
        ? 0.0
        : math.max(spec.visualHeight, playAll ? UiTokens.buttonPlayAllWidth : 0.0);
    final minVisualHeight = math.max(spec.visualHeight, minHeight ?? 0);
    final textStyle = UiTypography.body(context).copyWith(
      color: fg,
      fontSize: spec.fontSize,
      height: spec.lineHeight / spec.fontSize,
      fontWeight: FontWeight.w600,
    );

    final minOuterWidth = math.max(UiTokens.touchMin, playAll ? UiTokens.buttonPlayAllWidth : 0.0);
    return UiPressable(
      onTap: onPressed,
      enabled: enabled,
      selected: selected,
      semanticLabel: semanticLabel ?? label,
      autofocus: autofocus,
      focusNode: focusNode,
      focusRingInset: EdgeInsets.symmetric(vertical: spec.hitInset),
      builder: (context, pressed) {
        final background = pressed
            ? UiColors.pressed(
                context,
                textLike && fill == Colors.transparent
                    ? colors.accentSoft.withValues(alpha: 0.65)
                    : fill,
              )
            : fill;
        return ConstrainedBox(
          constraints: BoxConstraints(minWidth: minOuterWidth, minHeight: UiTokens.touchMin),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: spec.hitInset),
            child: Align(
              alignment: Alignment.center,
              widthFactor: expanded ? null : 1,
              heightFactor: 1,
              child: AnimatedContainer(
                duration: UiTokens.pressMotion(context),
                constraints: BoxConstraints(minWidth: minVisualWidth, minHeight: minVisualHeight),
                padding: padding ?? EdgeInsets.symmetric(horizontal: spec.paddingH),
                decoration: ShapeDecoration(color: background, shape: const StadiumBorder()),
                child: Row(
                  mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      MinusicIcon(icon!, size: spec.iconSize, color: fg),
                      SizedBox(width: spec.iconGap),
                    ],
                    Flexible(
                      fit: FlexFit.loose,
                      child: ExcludeSemantics(
                        child: Text(label, textAlign: TextAlign.center, style: textStyle),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Themed icon button: 40×40dp circular visual inside a ≥48×48dp touch target,
/// transparent and borderless at rest, with keyboard focus and semantics.
/// [size] is treated as a minimum touch extent (never below 48dp).
class UiIconButton extends StatelessWidget {
  const UiIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    this.onPressed,
    this.size = UiTokens.touchMin,
    this.iconSize = UiTokens.iconSizeMd,
    this.filled = false,
    this.plain = false,
    this.selected = false,
    this.danger = false,
    this.tooltip,
    this.autofocus = false,
    this.focusNode,
    this.color,
  });

  final MinusicIconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;
  final bool filled;
  final bool plain;
  final bool selected;
  final bool danger;
  final String? tooltip;
  final bool autofocus;
  final FocusNode? focusNode;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = UiColors.of(context);
    final enabled = onPressed != null;
    final touchExtent = math.max(UiTokens.touchMin, size);
    final fill = !enabled
        ? Colors.transparent
        : filled
        ? danger
              ? colors.danger
              : UiColors.accentButtonFill(context)
        : selected
        ? colors.accentSoft
        : Colors.transparent;
    final fg = !enabled
        ? colors.muted.withValues(alpha: 0.65)
        : filled
        ? (danger ? UiColors.onDanger(context) : UiColors.onAccentButton(context))
        : color != null
        ? color!
        : danger
        ? colors.danger
        : selected
        ? colors.accentFg
        : colors.text;

    final button = UiPressable(
      onTap: onPressed,
      enabled: enabled,
      selected: selected,
      semanticLabel: semanticLabel,
      autofocus: autofocus,
      focusNode: focusNode,
      focusRingCircle: true,
      focusRingInset: const EdgeInsets.all(UiTokens.buttonIconHitInset),
      builder: (context, pressed) => SizedBox(
        width: touchExtent,
        height: touchExtent,
        child: Center(
          child: AnimatedContainer(
            duration: UiTokens.pressMotion(context),
            width: UiTokens.buttonIconVisualSize,
            height: UiTokens.buttonIconVisualSize,
            decoration: BoxDecoration(
              color: pressed
                  ? UiColors.pressed(context, fill == Colors.transparent ? colors.accentSoft : fill)
                  : fill,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: ExcludeSemantics(
                child: MinusicIcon(icon, size: iconSize, color: fg),
              ),
            ),
          ),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}
