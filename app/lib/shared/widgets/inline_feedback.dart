// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';

/// Inline feedback banner. The app never uses Toast or Snackbar (AGENTS.md 5):
/// feedback sits next to the control that caused it and is announced politely
/// to TalkBack through a live region.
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

/// Feedback for the whole app surface, driven by [undoControllerProvider].
class UndoFeedback extends ConsumerWidget {
  const UndoFeedback({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final action = ref.watch(undoControllerProvider);
    if (action == null) return const SizedBox.shrink();
    // Only the top-most surface shows the banner; a page under an open sheet
    // must not duplicate the sheet's own inline feedback.
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final notifier = ref.read(undoControllerProvider.notifier);
    return InlineFeedbackBanner(
      text: action.message,
      tone: action.tone,
      actionLabel: action.undoable ? (action.viewLabel ?? l10n.undo) : action.viewLabel,
      onAction: action.undoable && action.viewLabel == null ? () => notifier.undo() : action.onView,
      onDismiss: notifier.clear,
    );
  }
}
