// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_overlay_colors.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/overlay/overlay_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppDialogPrimaryTone { accent, danger }

class AppDialogSummaryBox extends StatelessWidget {
  const AppDialogSummaryBox({super.key, required this.rows, this.note});

  final List<({String label, String value})> rows;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final t = AppOverlayColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: t.dlgSumBg, borderRadius: BorderRadius.circular(14)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      row.label,
                      style: TextStyle(fontSize: 13, height: 22 / 13, color: t.dlgMuted),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      row.value,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 13,
                        height: 22 / 13,
                        fontWeight: FontWeight.w700,
                        color: t.dlgText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (note != null && note!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                note!,
                style: TextStyle(fontSize: 12, height: 18 / 12, color: t.dlgMuted),
              ),
            ),
        ],
      ),
    );
  }
}

class AppDialogErrorBox extends StatelessWidget {
  const AppDialogErrorBox({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF2B1E20) : const Color(0xFFFBECEA),
          border: Border.all(color: dark ? const Color(0xFF5A3535) : const Color(0xFFEFD6D2)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12,
            height: 18 / 12,
            color: dark ? const Color(0xFFF3B7B0) : const Color(0xFFB4483C),
          ),
        ),
      ),
    );
  }
}

class AppDialogShell extends StatelessWidget {
  const AppDialogShell({
    super.key,
    required this.title,
    this.message = '',
    this.labelText,
    this.input,
    this.bodyExtra,
    this.errorText = '',
    required this.primaryLabel,
    this.secondaryLabel,
    this.primaryTone = AppDialogPrimaryTone.accent,
    this.defaultFocusSecondary = true,
    this.busy = false,
    required this.onPrimary,
    required this.onSecondary,
  });

  final String title;
  final String message;
  final String? labelText;
  final Widget? input;
  final Widget? bodyExtra;
  final String errorText;
  final String primaryLabel;
  final String? secondaryLabel;
  final AppDialogPrimaryTone primaryTone;
  final bool defaultFocusSecondary;
  final bool busy;
  final VoidCallback? onPrimary;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final t = AppOverlayColors.of(context);
    final kb = MediaQuery.viewInsetsOf(context).bottom;
    return Material(
      type: MaterialType.transparency,
      child: PopScope(
        canPop: !busy,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Align(
              alignment: kb > 0 ? Alignment.bottomCenter : Alignment.center,
              child: Padding(
                padding: EdgeInsets.fromLTRB(24, 24, 24, kb > 0 ? kb + 16 : 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: Container(
                    key: const Key('app-dialog-card'),
                    decoration: BoxDecoration(
                      color: t.dlgSurface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: t.dlgBorder),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                title,
                                style: TextStyle(
                                  fontSize: 18,
                                  height: 26 / 18,
                                  fontWeight: FontWeight.w700,
                                  color: t.dlgText,
                                ),
                              ),
                            ),
                            if (message.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Text(
                                  message,
                                  style: TextStyle(
                                    fontSize: 14,
                                    height: 22 / 14,
                                    color: t.dlgMuted,
                                  ),
                                ),
                              ),
                            if (bodyExtra != null)
                              Padding(padding: const EdgeInsets.only(top: 16), child: bodyExtra!),
                            if (labelText != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 16, bottom: 8),
                                child: Text(
                                  labelText!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: t.dlgMuted,
                                  ),
                                ),
                              ),
                            if (input != null)
                              Padding(
                                padding: EdgeInsets.only(top: labelText == null ? 16 : 0),
                                child: input!,
                              ),
                            if (errorText.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    errorText,
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 18 / 12,
                                      fontWeight: FontWeight.w500,
                                      color: t.dlgErrorText,
                                    ),
                                  ),
                                ),
                              ),
                            Padding(
                              padding: const EdgeInsets.only(top: 24),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final secondaryBtn = secondaryLabel == null
                                      ? null
                                      : _buildSecondary(context, t);
                                  final primaryBtn = _buildPrimary(context);
                                  if (secondaryBtn == null) {
                                    return SizedBox(width: double.infinity, child: primaryBtn);
                                  }
                                  if (constraints.maxWidth >= 200) {
                                    return Row(
                                      children: [
                                        Expanded(child: secondaryBtn),
                                        const SizedBox(width: 12),
                                        Expanded(child: primaryBtn),
                                      ],
                                    );
                                  }
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [secondaryBtn, const SizedBox(height: 8), primaryBtn],
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSecondary(BuildContext context, AppOverlayColors t) {
    return SizedBox(
      height: 48,
      child: OutlinedButton(
        autofocus: defaultFocusSecondary,
        onPressed: busy ? null : onSecondary,
        style: OutlinedButton.styleFrom(
          backgroundColor: t.dlgCancelBg,
          foregroundColor: t.dlgText,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          side: BorderSide(color: t.dlgCancelBorder),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Text(
          secondaryLabel!,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _buildPrimary(BuildContext context) {
    final fill = primaryTone == AppDialogPrimaryTone.danger
        ? const Color(0xFFB4483C)
        : const Color(0xFF477585);
    return SizedBox(
      height: 48,
      child: FilledButton(
        onPressed: busy ? null : onPrimary,
        style: FilledButton.styleFrom(
          backgroundColor: fill,
          foregroundColor: Colors.white,
          disabledBackgroundColor: busy ? fill.withValues(alpha: 0.75) : const Color(0xFFE8EEF0),
          disabledForegroundColor: busy ? Colors.white : const Color(0xFF8A979E),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: busy
            ? Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      primaryLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              )
            : Text(
                primaryLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
      ),
    );
  }
}

Future<T?> showAppDialog<T>(
  BuildContext context, {
  required Widget Function(BuildContext dialogContext) builder,
  bool barrierDismissible = true,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  container.read(activeDialogCountProvider.notifier).increment();
  try {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return await Navigator.of(context, rootNavigator: true).push<T>(
      PageRouteBuilder<T>(
        opaque: false,
        barrierDismissible: barrierDismissible,
        barrierLabel: '关闭对话框',
        barrierColor: AppOverlayColors.of(context).scrim,
        transitionDuration: Duration(milliseconds: reduced ? 100 : 160),
        reverseTransitionDuration: const Duration(milliseconds: 120),
        pageBuilder: (context, animation, secondaryAnimation) => builder(context),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  } finally {
    try {
      container.read(activeDialogCountProvider.notifier).decrement();
    } on StateError {
      // Container already disposed in test teardown.
    }
  }
}

Future<bool> showAppErrorDialog(
  BuildContext context, {
  required String title,
  required String message,
  String? detail,
  String? detailLabel,
  VoidCallback? onDetail,
  String? primaryLabel,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final result = await showAppDialog<bool>(
    context,
    builder: (dialogContext) => AppDialogShell(
      title: title,
      message: message,
      bodyExtra: detail != null && detail.isNotEmpty ? AppDialogErrorBox(text: detail) : null,
      primaryLabel: primaryLabel ?? l10n.gotIt,
      secondaryLabel: detailLabel,
      defaultFocusSecondary: detailLabel != null,
      onSecondary: detailLabel == null
          ? null
          : () {
              onDetail?.call();
              Navigator.of(dialogContext).pop(false);
            },
      onPrimary: () => Navigator.of(dialogContext).pop(true),
    ),
  );
  return result ?? false;
}
