import 'dart:math' as math;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';

/// Contract dialog (DESIGN.md v1.12 Dialog): width min(320, screen-48),
/// R24, 24dp padding, 48dp equal-width buttons, 160ms fade + 4dp rise
/// (reduced-motion: 100ms fade only). Replaces native `AlertDialog`.
Future<T?> showAppDialog<T>({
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
    barrierColor: Theme.of(context).brightness == Brightness.dark
        ? const Color(0x8C000000)
        : const Color(0x52172027),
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

class AppDialogAction {
  const AppDialogAction({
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

/// Dialog surface. [actions] render as equal-width 48dp buttons; pass an
/// empty list for content-only dialogs that provide their own controls.
class AppDialog extends StatelessWidget {
  const AppDialog({super.key, required this.title, this.content, this.actions = const []});

  final String title;
  final Widget? content;
  final List<AppDialogAction> actions;

  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final media = MediaQuery.of(context);
    final width = math.min(320.0, media.size.width - 48);
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        width: width,
        constraints: BoxConstraints(maxHeight: media.size.height - media.viewInsets.bottom - 48),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(24),
          border: dark ? Border.all(color: colors.line) : null,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: TextStyle(color: colors.text, fontSize: 17, fontWeight: FontWeight.w700),
              ),
              if (content != null) ...[
                const SizedBox(height: 12),
                DefaultTextStyle.merge(
                  style: TextStyle(color: colors.muted, fontSize: 14, height: 1.45),
                  child: content!,
                ),
              ],
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final slot =
                        (constraints.maxWidth - 12 * (actions.length - 1)) / actions.length;
                    final stack = actions.any((action) {
                      final painter = TextPainter(
                        text: TextSpan(
                          text: action.label,
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        textDirection: Directionality.of(context),
                        textScaler: MediaQuery.textScalerOf(context),
                      )..layout();
                      final overflow = painter.width + 48 > slot;
                      painter.dispose();
                      return overflow;
                    });
                    return Flex(
                      direction: stack ? Axis.vertical : Axis.horizontal,
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: stack
                          ? CrossAxisAlignment.stretch
                          : CrossAxisAlignment.center,
                      children: [
                        for (var i = 0; i < actions.length; i++) ...[
                          if (i > 0) const SizedBox(width: 12, height: 12),
                          if (stack)
                            _actionButton(context, colors, actions[i])
                          else
                            Expanded(child: _actionButton(context, colors, actions[i])),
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

  Widget _actionButton(BuildContext context, AppColors colors, AppDialogAction action) {
    final fill = action.danger ? colors.danger : colors.accent;
    if (action.primary || action.danger) {
      // White on light danger/accent; dark danger token is lighter, so pick
      // whichever foreground keeps contrast (DESIGN danger white 5.34:1).
      final fg = colorContrastRatio(Colors.white, fill) >= 4.5 ? Colors.white : colors.text;
      return FilledButton(
        autofocus: action.autofocus,
        onPressed: action.onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: fill,
          foregroundColor: fg,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Text(action.label, textAlign: TextAlign.center),
      );
    }
    return OutlinedButton(
      autofocus: action.autofocus,
      onPressed: action.onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: colors.text,
        side: BorderSide(color: colors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Text(action.label, textAlign: TextAlign.center),
    );
  }
}
