// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/l10n/app_localizations.dart';

/// Confirmation for destructive actions. The safe choice is focused by default
/// (docs/design/PAGES.md 3), and the copy names the object and its impact.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool danger = false,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final result = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.cancel),
        ),
        TextButton(
          style: danger
              ? TextButton.styleFrom(foregroundColor: Theme.of(dialogContext).colorScheme.error)
              : null,
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
