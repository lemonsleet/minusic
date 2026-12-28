import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';

/// Root-overlay feedback replacing the in-flow `UndoFeedback` banner
/// (DESIGN.md v1.12: zero layout占位, CLS=0).
///
/// Success/info renders as the bottom message capsule (124dp above the
/// screen bottom, 32dp on settings, keyboard+8; 3s auto-dismiss, 4.5s with
/// an action). Warning renders as the top important card (status-bar+8,
/// danger bar, manual close, does not intercept Back).
///
/// Deviation kept deliberately: when the action is reversible the capsule
/// still offers 撤销 so existing undoable operations (favorite, queue edit,
/// playlist removal) do not silently lose their only recovery path. DESIGN
/// v1.12 says toasts carry no undo by default and expects in-place menu
/// toggles instead; removing undo entirely needs maintainer sign-off plus
/// those toggles, so it is recorded as a residual rather than faked here.
class AppMessageOverlay extends ConsumerStatefulWidget {
  const AppMessageOverlay({super.key});

  @override
  ConsumerState<AppMessageOverlay> createState() => _AppMessageOverlayState();
}

class _AppMessageOverlayState extends ConsumerState<AppMessageOverlay> {
  Timer? _timer;
  UndoAction? _shown;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _schedule(UndoAction? action) {
    if (identical(action, _shown)) return;
    _shown = action;
    _timer?.cancel();
    if (action == null || action.tone == UndoTone.warning) return;
    final hasAction = action.undoable || action.viewLabel != null;
    _timer = Timer(Duration(milliseconds: hasAction ? 4500 : 3000), () {
      if (mounted && identical(ref.read(undoControllerProvider), action)) {
        ref.read(undoControllerProvider.notifier).clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final action = ref.watch(undoControllerProvider);
    _schedule(action);
    if (action == null) return const SizedBox.shrink();
    final colors = appColorsOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final notifier = ref.read(undoControllerProvider.notifier);
    final media = MediaQuery.of(context);

    if (action.tone == UndoTone.warning) {
      return Positioned(
        top: media.padding.top + 8,
        left: 16,
        right: 16,
        child: Semantics(
          liveRegion: true,
          child: Material(
            type: MaterialType.transparency,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF24323B) : colors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: dark ? const Color(0xFF3A4C58) : colors.line),
                boxShadow: const [
                  BoxShadow(color: Color(0x2E192B33), blurRadius: 18, offset: Offset(0, 8)),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 36,
                    decoration: BoxDecoration(
                      color: colors.danger,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Icon(Icons.error_outline, size: 20, color: colors.danger),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      action.message,
                      style: TextStyle(
                        color: dark ? const Color(0xFFECF2F5) : colors.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (action.viewLabel != null)
                    TextButton(
                      onPressed: () {
                        notifier.clear();
                        action.onView?.call();
                      },
                      child: Text(action.viewLabel!),
                    ),
                  // A failed undo is re-queued as a warning; it must keep
                  // its retry affordance or the recovery path is lost.
                  if (action.undoable)
                    TextButton(onPressed: () => notifier.undo(), child: Text(l10n.undo)),
                  // No tooltip: this overlay sits beside the Navigator,
                  // so there is no Overlay ancestor for RawTooltip.
                  IconButton(
                    onPressed: notifier.clear,
                    icon: Semantics(label: l10n.close, child: const Icon(Icons.close, size: 20)),
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final keyboard = media.viewInsets.bottom;
    // Settings has no mini disc; other pages keep the capsule above it.
    // The overlay cannot read the route reliably from MaterialApp.builder,
    // so keyboard avoidance wins and the default stays at 124dp.
    final bottom = keyboard > 0 ? keyboard + 8 : 124.0;
    return Positioned(
      left: 16,
      right: 16,
      bottom: bottom,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Semantics(
            liveRegion: true,
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF24323B) : colors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: dark ? const Color(0xFF3A4C58) : colors.line),
                  boxShadow: const [
                    BoxShadow(color: Color(0x2E192B33), blurRadius: 18, offset: Offset(0, 8)),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 18,
                      color: dark ? colors.accentFg : colors.accent,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        action.message,
                        style: TextStyle(
                          color: dark ? const Color(0xFFECF2F5) : colors.text,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    if (action.viewLabel != null) ...[
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () {
                          notifier.clear();
                          action.onView?.call();
                        },
                        child: Text(action.viewLabel!),
                      ),
                    ] else if (action.undoable) ...[
                      const SizedBox(width: 8),
                      TextButton(onPressed: () => notifier.undo(), child: Text(l10n.undo)),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
