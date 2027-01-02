import 'dart:ui' show ImageFilter;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/tokens.dart';

/// Shared card surface that consumes [AppMaterialStyle] and [AppColors]
/// (DESIGN.md:147): standard flat border, neumorphic double shadow, glass
/// translucent fill with local BackdropFilter blur (bounded non-long-list
/// surfaces only when [allowBlur] is true).
class AppSurfaceCard extends StatelessWidget {
  const AppSurfaceCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = EdgeInsets.zero,
    this.radius = 16,
    this.selected = false,
    this.allowBlur = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool selected;
  final bool allowBlur;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final style = Theme.of(context).extension<AppMaterialStyle>();
    final borderRadius = BorderRadius.circular(radius);
    final useBlur = style?.isGlass == true && (style?.blurSigma ?? 0) > 0 && allowBlur;

    final fill = UiColors.cardFill(context);
    Widget content = UiMistSurface(
      context: context,
      insideCard: true,
      child: Padding(padding: padding, child: child),
    );
    if (onTap != null) {
      final pressableChild = content;
      content = UiPressable(
        onTap: onTap,
        pressScale: 0.97,
        builder: (context, pressed) => AnimatedContainer(
          duration: UiTokens.pressMotion(context),
          decoration: BoxDecoration(
            color: pressed ? colors.accentSoft.withValues(alpha: 0.35) : Colors.transparent,
            borderRadius: borderRadius,
          ),
          child: pressableChild,
        ),
      );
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

    // Outer Container paints shadows and border outside its inset child so
    // inner ClipRRect / Material clipping never cuts off drop shadows.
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
