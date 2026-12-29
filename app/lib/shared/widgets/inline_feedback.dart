// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';

/// Page-local inline feedback for persistent page state (scan/source/batch
/// summaries). Transient action feedback goes through the root overlay
/// (AppMessageOverlay), never an in-flow banner.
class InlineFeedbackBanner extends StatelessWidget {
  const InlineFeedbackBanner({
    super.key,
    required this.text,
    this.tone = UndoTone.success,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
  });

  final String text;
  final UndoTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final warning = tone == UndoTone.warning;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border.all(color: warning ? colors.accentFg : colors.line),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              warning ? Icons.error_outline : Icons.check_circle_outline,
              size: 18,
              color: warning ? colors.accentFg : colors.accentFg,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text, style: TextStyle(color: colors.text, fontSize: 12)),
            ),
            if (actionLabel != null) TextButton(onPressed: onAction, child: Text(actionLabel!)),
            if (onDismiss != null)
              IconButton(
                onPressed: onDismiss,
                icon: const Icon(Icons.close, size: 18),
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              ),
          ],
        ),
      ),
    );
  }
}
