// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';

enum FeedbackTone { success, warning }

/// Inline feedback banner for errors and status that need attention. The app
/// never uses Toast or Snackbar (AGENTS.md 5), and operation results no
/// longer show an undo banner (2026-12-26 maintainer decision): feedback sits
/// next to the control that caused it and is announced politely to TalkBack
/// through a live region.
class InlineFeedbackBanner extends StatelessWidget {
  const InlineFeedbackBanner({
    super.key,
    required this.text,
    this.tone = FeedbackTone.success,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
  });

  final String text;
  final FeedbackTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final warning = tone == FeedbackTone.warning;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: warning ? colors.surface : const Color(0xFFF9FBFB),
          border: Border.all(color: warning ? colors.accent : const Color(0xFFD8E3E6)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              warning ? Icons.error_outline : Icons.check_circle_outline,
              size: 18,
              color: warning ? colors.accent : colors.muted,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text, style: TextStyle(color: colors.muted, fontSize: 12)),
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
