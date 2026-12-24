import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/features/backup/ui/backup_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';

/// P0 settings: only 外观 → 本地备份与恢复 → 关于. No source-scan, 30s filter,
/// background, reduced-motion or dark-mode entries (approved density spec).
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final restoreResult = ref.watch(lastRestoreResultProvider);
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(8, 8, 8, 122 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          Row(
            children: [
              BackButton(
                onPressed: () {
                  ref.read(lastRestoreResultProvider.notifier).clear();
                  Navigator.maybePop(context);
                },
              ),
              Expanded(
                child: Text(
                  l10n.settingsTitle,
                  maxLines: 2,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          if (restoreResult != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
              child: InlineFeedbackBanner(
                text: [
                  l10n.restoreSuccess,
                  if (restoreResult.safetyBackupUri != null)
                    l10n.restoreSafetyNote(restoreResult.safetyBackupUri!),
                  if (restoreResult.pendingSourceNames.isNotEmpty)
                    '${l10n.restorePendingSources}: ${restoreResult.pendingSourceNames.join('、')}',
                ].join('\n'),
                tone: restoreResult.pendingSourceNames.isEmpty
                    ? UndoTone.success
                    : UndoTone.warning,
                onDismiss: () => ref.read(lastRestoreResultProvider.notifier).clear(),
              ),
            ),
          const SizedBox(height: 12),
          _Entry(
            icon: Icons.palette_outlined,
            title: l10n.appearanceTitle,
            note: l10n.appearanceNote,
          ),
          _Entry(
            icon: Icons.backup_outlined,
            title: l10n.backupRestoreTitle,
            note: l10n.backupRestoreNote,
            onTap: () => _push(context, '/settings/backup'),
          ),
          _Entry(
            icon: Icons.info_outline,
            title: l10n.aboutTitle,
            note: l10n.aboutNote,
            onTap: () => _push(context, '/settings/about'),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(l10n.privacyNote, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }

  void _push(BuildContext context, String suffix) {
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    final prefix = GoRouterState.of(context).uri.path.startsWith('/mine') ? '/mine' : '/library';
    router.push('$prefix$suffix');
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.icon, required this.title, required this.note, this.onTap});

  final IconData icon;
  final String title;
  final String note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: title,
      container: true,
      child: ListTile(
        minVerticalPadding: 20,
        leading: Icon(icon, size: 30),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(note, maxLines: 3),
        trailing: onTap == null ? null : const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
