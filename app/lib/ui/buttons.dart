// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/springs.dart';
import 'package:minusic/ui/tokens.dart';

/// Reusable press-feedback shell: 90ms background change only (MOTION.md),
/// min 48×48dp touch target, built-in [Semantics] button state.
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
  });

  final Widget Function(BuildContext context, bool pressed) builder;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool enabled;
  final bool button;
  final bool? selected;
  final String? semanticLabel;
  final bool excludeSemantics;

  /// Optional card press scale (0.97 for cards; 1.0 = no scale).
  final double pressScale;

  @override
  State<UiPressable> createState() => _UiPressableState();
}

class _UiPressableState extends State<UiPressable> with SingleTickerProviderStateMixin {
  var _pressed = false;
  late final AnimationController _scaleController = AnimationController(vsync: this, value: 1);

  bool get _active => widget.enabled && (widget.onTap != null || widget.onLongPress != null);

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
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
    final interactive = Semantics(
      button: widget.button,
      enabled: _active,
      selected: widget.selected,
      label: widget.semanticLabel,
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
        child: visual,
      ),
    );
    return widget.excludeSemantics ? ExcludeSemantics(child: interactive) : interactive;
  }
}

enum UiButtonVariant { primary, secondary, text, icon }

/// Themed button with primary / secondary / text / icon variants.
///
/// Uses only semantic [AppColors] tokens, has a 48dp minimum touch target,
/// press-state tint (≤100ms), disabled state and [Semantics] labeling.
class UiButton extends StatelessWidget {
  const UiButton({
    super.key,
    required this.label,
    this.icon,
    this.variant = UiButtonVariant.primary,
    this.onPressed,
    this.semanticLabel,
    this.danger = false,
    this.selected = false,
    this.expanded = false,
    this.minHeight = UiTokens.buttonHeight,
    this.padding = const EdgeInsets.symmetric(
      horizontal: UiTokens.space4 + 2,
      vertical: UiTokens.space3,
    ),
  });

  final String label;
  final MinusicIconData? icon;
  final UiButtonVariant variant;
  final VoidCallback? onPressed;
  final String? semanticLabel;
  final bool danger;
  final bool selected;
  final bool expanded;
  final double minHeight;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = UiColors.of(context);
    final enabled = onPressed != null;
    final fill = !enabled
        ? UiColors.disabledSurface(context)
        : danger
        ? colors.danger
        : variant == UiButtonVariant.primary
        ? UiColors.primaryFill(context)
        : variant == UiButtonVariant.secondary
        ? UiColors.secondaryFill(context)
        : variant == UiButtonVariant.text && selected
        ? colors.accentSoft
        : Colors.transparent;

    final fg = !enabled
        ? colors.muted.withValues(alpha: 0.65)
        : variant == UiButtonVariant.primary || danger
        ? danger
              ? UiColors.onDanger(context)
              : UiColors.primaryText(context)
        : variant == UiButtonVariant.text
        ? colors.accentFg
        : variant == UiButtonVariant.secondary
        ? UiColors.secondaryText(context, fill)
        : colors.text;

    final border = !enabled
        ? Border.all(color: colors.line.withValues(alpha: 0.5))
        : variant == UiButtonVariant.secondary && selected
        ? Border.all(color: colors.accentFg)
        : null;

    return UiPressable(
      onTap: onPressed,
      selected: selected,
      semanticLabel: semanticLabel ?? label,
      builder: (context, pressed) {
        final background = pressed ? UiColors.pressed(context, fill) : fill;
        return AnimatedContainer(
          duration: UiTokens.pressMotion(context),
          constraints: BoxConstraints(minWidth: UiTokens.touchMin, minHeight: minHeight),
          padding: padding,
          decoration: BoxDecoration(
            color: background,
            border: border,
            borderRadius: BorderRadius.circular(UiTokens.radiusAction),
          ),
          child: Row(
            mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                MinusicIcon(icon!, size: UiTokens.iconSizeMd, color: fg),
                const SizedBox(width: UiTokens.space2),
              ],
              Flexible(
                fit: expanded ? FlexFit.tight : FlexFit.loose,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: UiTypography.body(context)
                      .copyWith(color: fg, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Themed icon button. [semanticLabel] is required so every icon button has
/// an accessible name (DESIGN.md §3).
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

  @override
  Widget build(BuildContext context) {
    final colors = UiColors.of(context);
    final enabled = onPressed != null;
    final fill = plain
        ? Colors.transparent
        : !enabled
        ? UiColors.disabledSurface(context)
        : filled
        ? danger
              ? colors.danger
              : colors.accent
        : selected
        ? colors.accentSoft
        : Colors.transparent;
    final fg = !enabled
        ? colors.muted.withValues(alpha: 0.55)
        : filled
        ? danger
              ? UiColors.onDanger(context)
              : UiColors.onAccent(context)
        : danger
        ? colors.danger
        : selected
        ? colors.accentFg
        : colors.text;

    final button = UiPressable(
      onTap: onPressed,
      selected: selected,
      semanticLabel: semanticLabel,
      builder: (context, pressed) => AnimatedContainer(
        duration: UiTokens.pressMotion(context),
        width: size < UiTokens.touchMin ? UiTokens.touchMin : size,
        height: size < UiTokens.touchMin ? UiTokens.touchMin : size,
        decoration: BoxDecoration(
          color: pressed ? UiColors.pressed(context, fill) : fill,
          shape: BoxShape.circle,
          border: plain || filled || selected
              ? null
              : Border.all(color: colors.line.withValues(alpha: enabled ? 0.7 : 0.4)),
        ),
        child: Center(
          child: MinusicIcon(icon, size: iconSize, color: fg),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}
