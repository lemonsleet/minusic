import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/haptics.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/scroll_behavior.dart';
import 'package:minusic/ui/tokens.dart';

/// Themed card surface honoring [AppMaterialStyle] (flat / neumorphic /
/// glass). Provides optional tap handling with press-state tint.
class UiCard extends StatelessWidget {
  const UiCard({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.onTap,
    this.selected = false,
    this.radius = UiTokens.radiusCard,
    this.allowBlur = true,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool selected;
  final double radius;
  final bool allowBlur;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = UiColors.of(context);
    final style = UiColors.materialOf(context);
    final borderRadius = BorderRadius.circular(radius);
    final useBlur = style?.isGlass == true && (style?.blurSigma ?? 0) > 0 && allowBlur;

    final fill = UiColors.cardFill(context);
    Widget content = UiMistSurface(
      context: context,
      insideCard: true,
      child: Padding(padding: padding, child: child),
    );

    if (onTap != null) {
      // Capture the padded child before assigning the wrapper. Referencing
      // `content` inside the builder would otherwise reference the wrapper
      // itself and recursively rebuild UiCard's pressable subtree.
      final pressableChild = content;
      content = UiPressable(
        onTap: onTap,
        pressScale: 0.97,
        semanticLabel: semanticLabel,
        builder: (context, pressed) => AnimatedContainer(
          duration: UiTokens.pressMotion(context),
          decoration: BoxDecoration(
            color: pressed ? UiColors.pressed(context, Colors.transparent) : Colors.transparent,
            borderRadius: borderRadius,
          ),
          child: pressableChild,
        ),
      );
    } else if (semanticLabel != null) {
      content = Semantics(label: semanticLabel, child: content);
    }

    final body = useBlur
        ? ClipRRect(
            borderRadius: borderRadius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: style!.blurSigma, sigmaY: style.blurSigma),
              child: ColoredBox(color: fill, child: content),
            ),
          )
        : Material(
            color: fill,
            borderRadius: borderRadius,
            clipBehavior: Clip.antiAlias,
            child: content,
          );

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        border: (selected || style == null || (style.hasBorder && style.mist.needsOutline))
            ? Border.all(
                color: selected ? colors.accentFg : UiColors.cardLine(context),
                width: selected ? 1.6 : 1,
              )
            : null,
        boxShadow: style?.cardShadows,
      ),
      child: body,
    );
  }
}

/// Semantic list row replacing bare `ListTile`. Min 56dp touch height (48
/// dense), R12 ink, selected uses accentSoft plus a check affordance.
class UiListRow extends StatelessWidget {
  const UiListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.selected = false,
    this.dense = false,
    this.contentPadding,
    this.semanticLabel,
    this.showSelectedCheck = false,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool selected;
  final bool dense;
  final EdgeInsetsGeometry? contentPadding;
  final String? semanticLabel;
  final bool showSelectedCheck;

  @override
  Widget build(BuildContext context) {
    final colors = UiColors.of(context);
    final row = Container(
      constraints: BoxConstraints(
        minHeight: dense ? UiTokens.controlMinHeight : UiTokens.rowMinHeight,
      ),
      padding:
          contentPadding ??
          const EdgeInsets.symmetric(horizontal: UiTokens.space4, vertical: UiTokens.space2),
      decoration: BoxDecoration(
        color: selected ? colors.accentSoft.withValues(alpha: 0.55) : Colors.transparent,
        borderRadius: BorderRadius.circular(UiTokens.radiusRow),
      ),
      child: Row(
        children: [
          if (leading != null) ...[
            ExcludeSemantics(child: leading!),
            const SizedBox(width: UiTokens.space3),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                DefaultTextStyle.merge(
                  style: UiTypography.title(context).copyWith(fontWeight: FontWeight.w500),
                  child: title,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  DefaultTextStyle.merge(style: UiTypography.secondary(context), child: subtitle!),
                ],
              ],
            ),
          ),
          if (selected && showSelectedCheck) ...[
            const SizedBox(width: UiTokens.space2),
            MinusicIcon(MinusicIcons.check, size: UiTokens.iconSizeMd, color: colors.accentFg),
          ],
          if (trailing != null) ...[const SizedBox(width: UiTokens.space2), trailing!],
        ],
      ),
    );

    if (onTap == null && onLongPress == null) {
      return semanticLabel == null ? row : Semantics(label: semanticLabel, child: row);
    }

    return UiPressable(
      onTap: onTap,
      onLongPress: onLongPress == null
          ? null
          : () {
              AppHaptics.mediumImpact();
              onLongPress!();
            },
      selected: selected,
      semanticLabel: semanticLabel,
      builder: (context, pressed) => AnimatedContainer(
        duration: UiTokens.pressMotion(context),
        decoration: BoxDecoration(
          color: pressed ? UiColors.pressed(context, Colors.transparent) : Colors.transparent,
          borderRadius: BorderRadius.circular(UiTokens.radiusRow),
        ),
        child: row,
      ),
    );
  }
}

/// Icon badge: a soft-accent rounded square with an accent-foreground vector
/// icon, used in "mine" cards and sheet action rows.
class UiIconBadge extends StatelessWidget {
  const UiIconBadge({
    super.key,
    required this.icon,
    this.size = 40,
    this.radius = 13,
    this.accent = true,
    this.iconSize = UiTokens.iconSizeMd + 1,
  });

  final MinusicIconData icon;
  final double size;
  final double radius;
  final bool accent;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final colors = UiColors.of(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: accent ? colors.accentSoft : Color.lerp(colors.surface, colors.accentSoft, 0.62),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: MinusicIcon(icon, size: iconSize, color: accent ? colors.accentFg : colors.text),
    );
  }
}

/// Bottom-sheet host with drag handle. Use [showUiSheet] to present.
class UiSheet extends StatelessWidget {
  const UiSheet({super.key, required this.child, this.title, this.actions});

  final Widget child;
  final Widget? title;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final colors = UiColors.of(context);
    final radius = BorderRadius.circular(UiTokens.radiusSheet)
        .copyWith(bottomLeft: Radius.zero, bottomRight: Radius.zero);

    return Material(
      color: colors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: colors.line.withValues(alpha: 0.85)),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: UiTokens.space2),
            ExcludeSemantics(
              child: Container(
                width: UiTokens.sheetHandleWidth,
                height: UiTokens.sheetHandleHeight,
                decoration: BoxDecoration(
                  color: colors.muted.withValues(alpha: 0.34),
                  borderRadius: BorderRadius.circular(UiTokens.sheetHandleHeight),
                ),
              ),
            ),
            if (title != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  UiTokens.space6,
                  UiTokens.space4,
                  UiTokens.space3,
                  UiTokens.space2,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: DefaultTextStyle.merge(
                        style: UiTypography.h2(context).copyWith(fontSize: 18),
                        child: title!,
                      ),
                    ),
                    ...?actions,
                  ],
                ),
              ),
            Flexible(child: child),
          ],
        ),
      ),
    );
  }
}

/// Present a themed modal bottom sheet. Replaces `showModalBottomSheet`'s
/// default visuals while reusing the platform route/animation mechanics.
/// Theme semantics come from [UiColors.scrim] and [UiSheet]; motion honors
/// the route's own transition (MOTION.md 220ms / reduced-motion 100ms).
Future<T?> showUiSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool useRootNavigator = true,
  bool isScrollControlled = true,
  BoxConstraints? constraints,
}) {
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
    barrierColor: UiColors.scrim(context),
    constraints: constraints ?? const BoxConstraints(maxWidth: 640),
    builder: (sheetContext) => ScrollConfiguration(
      behavior: const AppClampingScrollBehavior(),
      child: builder(sheetContext),
    ),
  );
}

/// Dialog action descriptor. Set [primary] for the accent-filled main action,
/// [danger] for destructive actions.
class UiDialogAction {
  const UiDialogAction({
    required this.label,
    required this.onPressed,
    this.primary = false,
    this.danger = false,
    this.autofocus = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  final bool danger;
  final bool autofocus;
}

/// Themed dialog surface (width min(320, screen-48), R24, 24dp padding).
/// Buttons are 42dp capsule visuals in 48dp equal-width touch targets; narrow
/// or large-text layouts stack with the primary action at the bottom.
class UiDialog extends StatelessWidget {
  const UiDialog({super.key, required this.title, this.content, this.actions = const []});

  final Widget title;
  final Widget? content;
  final List<UiDialogAction> actions;

  @override
  Widget build(BuildContext context) {
    final colors = UiColors.of(context);
    final dark = UiColors.isDark(context);
    final media = MediaQuery.of(context);
    final width = math.min(UiTokens.dialogMaxWidth, media.size.width - 48);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        width: width,
        constraints: BoxConstraints(maxHeight: media.size.height - media.viewInsets.bottom - 48),
        padding: const EdgeInsets.all(UiTokens.space6),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(UiTokens.radiusDialog),
          border: dark ? Border.all(color: colors.line) : null,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DefaultTextStyle.merge(
                style: UiTypography.title(context)
                    .copyWith(fontSize: 17, fontWeight: FontWeight.w700),
                child: title,
              ),
              if (content != null) ...[
                const SizedBox(height: UiTokens.space3),
                DefaultTextStyle.merge(
                  style: UiTypography.body(context).copyWith(color: colors.muted, height: 1.45),
                  child: content!,
                ),
              ],
              if (actions.isNotEmpty) ...[
                const SizedBox(height: UiTokens.space3),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final slot =
                        (constraints.maxWidth - UiTokens.space3 * (actions.length - 1)) /
                        actions.length;
                    final buttonStyle = UiTypography.body(context).copyWith(
                      fontSize: UiTokens.buttonStandardFontSize,
                      fontWeight: FontWeight.w600,
                    );
                    final textScale = MediaQuery.textScalerOf(context).scale(1);
                    final stack =
                        slot < 96 ||
                        textScale >= 1.8 ||
                        actions.any((action) {
                          final painter = TextPainter(
                            text: TextSpan(text: action.label, style: buttonStyle),
                            textDirection: Directionality.of(context),
                            textScaler: MediaQuery.textScalerOf(context),
                          )..layout();
                          final overflow = painter.width + 40 > slot;
                          painter.dispose();
                          return overflow;
                        });
                    final ordered = stack
                        ? (List<UiDialogAction>.of(actions)..sort((a, b) {
                            int rank(UiDialogAction item) => (item.primary || item.danger) ? 1 : 0;
                            return rank(a).compareTo(rank(b));
                          }))
                        : actions;
                    return Flex(
                      direction: stack ? Axis.vertical : Axis.horizontal,
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: stack
                          ? CrossAxisAlignment.stretch
                          : CrossAxisAlignment.center,
                      children: [
                        for (var i = 0; i < ordered.length; i++) ...[
                          if (i > 0)
                            const SizedBox(width: UiTokens.space3, height: UiTokens.space3),
                          if (stack)
                            _actionButton(context, ordered[i])
                          else
                            Expanded(child: _actionButton(context, ordered[i])),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionButton(BuildContext context, UiDialogAction action) {
    return UiButton(
      label: action.label,
      variant: action.primary || action.danger
          ? UiButtonVariant.primary
          : UiButtonVariant.secondary,
      danger: action.danger,
      autofocus: action.autofocus,
      onPressed: action.onPressed,
      expanded: true,
    );
  }
}

/// Present a themed dialog. 160ms fade + 4dp rise; reduced-motion 100ms
/// pure fade. Replaces `AlertDialog`.
Future<T?> showUiDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  final reduced = MediaQuery.disableAnimationsOf(context);
  return showGeneralDialog<T>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: UiColors.scrim(context),
    transitionDuration: Duration(milliseconds: reduced ? 100 : 160),
    pageBuilder: (dialogContext, animation, secondary) => builder(dialogContext),
    transitionBuilder: (context, animation, secondary, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOut);
      return FadeTransition(
        opacity: curved,
        child: reduced
            ? child
            : AnimatedBuilder(
                animation: curved,
                builder: (context, inner) =>
                    Transform.translate(offset: Offset(0, 4 * (1 - curved.value)), child: inner),
                child: child,
              ),
      );
    },
  );
}
