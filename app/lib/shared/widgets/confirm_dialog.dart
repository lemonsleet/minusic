// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/overlay/app_dialog.dart';

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool danger = false,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final result = await showAppDialog<bool>(
    context,
    builder: (dialogContext) => AppDialogShell(
      title: title,
      message: message,
      primaryLabel: confirmLabel,
      secondaryLabel: l10n.cancel,
      primaryTone: danger ? AppDialogPrimaryTone.danger : AppDialogPrimaryTone.accent,
      onPrimary: () => Navigator.of(dialogContext).pop(true),
      onSecondary: () => Navigator.of(dialogContext).pop(false),
    ),
  );
  return result ?? false;
}
