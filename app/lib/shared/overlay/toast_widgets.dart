// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_overlay_colors.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/overlay/overlay_models.dart';

const Key messageToastCardKey = Key('message-toast-card');
const Key importantAlertCardKey = Key('important-alert-card');

class MessageToastCard extends StatelessWidget {
  const MessageToastCard({super.key, required this.data, required this.onDismiss, this.onAction});

  final MessageToastData data;
  final VoidCallback onDismiss;
  final VoidCallback? onAction;

  Future<void> _handleAction(BuildContext context) async {
    if (onAction != null) {
      onAction!();
    } else {
      await data.onAction?.call();
    }
    if (context.mounted) onDismiss();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppOverlayColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      liveRegion: true,
      container: true,
      label: data.message,
      child: Dismissible(
        key: ValueKey('msg-${data.serial}'),
        direction: DismissDirection.horizontal,
        resizeDuration: null,
        background: const SizedBox.shrink(),
        onDismissed: (_) => onDismiss(),
        child: Material(
          color: Colors.transparent,
          child: Container(
            key: messageToastCardKey,
            constraints: const BoxConstraints(minHeight: 48, maxWidth: 360),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
            decoration: BoxDecoration(
              color: t.toastBg,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: t.toastBorder),
              boxShadow: [
                BoxShadow(
                  color: isDark ? const Color(0x7A000000) : const Color(0x2E172027),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(child: Icon(Icons.check_circle, size: 20, color: t.toastIcon)),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    data.message,
                    maxLines: data.message.contains('\n') ? 4 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      height: 20 / 14,
                      fontWeight: FontWeight.w600,
                      color: t.toastText,
                    ),
                  ),
                ),
                if (data.actionLabel != null) ...[
                  const SizedBox(width: 8),
                  Container(width: 1, height: 20, color: t.toastBorder),
                  Builder(
                    builder: (btnContext) => TextButton(
                      onPressed: () => _handleAction(context),
                      style: TextButton.styleFrom(
                        foregroundColor: t.toastAction,
                        minimumSize: const Size(0, 34),
                        tapTargetSize: MaterialTapTargetSize.padded,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      child: Text(
                        data.actionLabel!,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ImportantAlertCard extends StatelessWidget {
  const ImportantAlertCard({super.key, required this.data, required this.onDismiss, this.onAction});

  final ImportantAlertData data;
  final VoidCallback onDismiss;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = AppOverlayColors.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      liveRegion: true,
      container: true,
      label: data.message.isEmpty ? data.title : '${data.title}。${data.message}',
      child: Dismissible(
        key: ValueKey('alert-${data.serial}'),
        direction: DismissDirection.horizontal,
        resizeDuration: null,
        background: const SizedBox.shrink(),
        onDismissed: (_) => onDismiss(),
        child: Material(
          color: Colors.transparent,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Container(
              key: importantAlertCardKey,
              decoration: BoxDecoration(
                color: t.alertBg,
                border: Border.all(color: t.alertBorder),
                boxShadow: [
                  BoxShadow(
                    color: isDark ? const Color(0x7A000000) : const Color(0x29172027),
                    blurRadius: 30,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    child: ColoredBox(color: t.alertBar, child: SizedBox(width: 4)),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 16, right: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: ExcludeSemantics(
                                child: Icon(Icons.error_outline, size: 20, color: t.alertIcon),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  data.title,
                                  style: TextStyle(
                                    fontSize: 14,
                                    height: 20 / 14,
                                    fontWeight: FontWeight.w700,
                                    color: t.alertText,
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              constraints: const BoxConstraints.tightFor(width: 48, height: 48),
                              padding: EdgeInsets.zero,
                              style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                              iconSize: 18,
                              color: t.alertMuted,
                              tooltip: null,
                              onPressed: onDismiss,
                              icon: Semantics(
                                label: l10n.close,
                                button: true,
                                child: const Icon(Icons.close),
                              ),
                            ),
                          ],
                        ),
                        if (data.message.isNotEmpty || data.actionLabel != null)
                          Padding(
                            padding: const EdgeInsets.only(left: 28, right: 8, bottom: 10),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final messageWidget = data.message.isEmpty
                                    ? const SizedBox.shrink()
                                    : Text(
                                        data.message,
                                        style: TextStyle(
                                          fontSize: 12,
                                          height: 18 / 12,
                                          color: t.alertMuted,
                                        ),
                                      );
                                final actionWidget = data.actionLabel == null
                                    ? const SizedBox.shrink()
                                    : _ActionPill(
                                        label: data.actionLabel!,
                                        background: t.alertActionBg,
                                        foreground: t.alertActionText,
                                        onTap: onAction ?? () => data.onAction?.call(),
                                      );
                                if (constraints.maxWidth < 250) {
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      messageWidget,
                                      if (data.message.isNotEmpty && data.actionLabel != null)
                                        const SizedBox(height: 6),
                                      actionWidget,
                                    ],
                                  );
                                }
                                return Row(
                                  children: [
                                    if (data.message.isNotEmpty)
                                      Expanded(child: messageWidget)
                                    else
                                      const Spacer(),
                                    if (data.actionLabel != null) ...[
                                      const SizedBox(width: 8),
                                      actionWidget,
                                    ],
                                  ],
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.label,
    required this.background,
    required this.foreground,
    this.onTap,
  });

  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: SizedBox(
          height: 48,
          child: Center(
            child: Container(
              height: 34,
              constraints: const BoxConstraints(minWidth: 44),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(17)),
              child: Text(
                label,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: foreground),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
