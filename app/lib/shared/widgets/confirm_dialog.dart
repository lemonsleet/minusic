// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/app_dialog.dart';

/// Confirmation for destructive actions. Contract Dialog (DESIGN.md v1.12):
/// safe choice autofocused, confirm names the consequence, danger uses the
/// danger token fill. No native AlertDialog.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool danger = false,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final result = await showAppDialog<bool>(
    context: context,
    builder: (dialogContext) => AppDialog(
      title: title,
      content: Text(message),
      actions: [
        AppDialogAction(
          label: l10n.cancel,
          autofocus: true,
          onPressed: () => Navigator.of(dialogContext).pop(false),
        ),
        AppDialogAction(
          label: confirmLabel,
          primary: !danger,
          danger: danger,
          onPressed: () => Navigator.of(dialogContext).pop(true),
        ),
      ],
    ),
  );
  return result ?? false;
}
