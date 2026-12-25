// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/features/backup/domain/backup_models.dart';
import 'package:minusic/features/backup/ui/backup_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';

/// P0 settings: only 外观 → 本地备份与恢复 → 关于. No source-scan, 30s filter,
/// background, reduced-motion or dark-mode entries (approved density spec).
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  RestoreResult? _bannerResult;
  var _shownWhileCurrent = false;
  var _clearScheduled = false;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(lastRestoreResultProvider);
    if (initial != null) _adopt(initial);
    ref.listenManual<RestoreResult?>(lastRestoreResultProvider, (previous, next) {
      if (next != null && !identical(next, _bannerResult)) {
        setState(() => _adopt(next));
      }
    });
  }

  /// Takes ownership of a fresh restore result: this page instance shows it
  /// once on top of the stack, and the global holder is cleared so no later
  /// Settings visit can ever resurrect it (review N2).
  void _adopt(RestoreResult result) {
    _bannerResult = result;
    _shownWhileCurrent = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(lastRestoreResultProvider.notifier).consume(result);
    });
  }

  void _scheduleClearAfterLeaving() {
    if (_clearScheduled) return;
    _clearScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _clearScheduled = false;
      if (!mounted) return;
      final isCurrent = ModalRoute.of(context)?.isCurrent ?? true;
      if (!isCurrent && _shownWhileCurrent && _bannerResult != null) {
        setState(() {
          _bannerResult = null;
          _shownWhileCurrent = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    if (_bannerResult != null) {
      if (isCurrent) {
        _shownWhileCurrent = true;
      } else if (_shownWhileCurrent) {
        _scheduleClearAfterLeaving();
      }
    }
    final shownResult = isCurrent ? _bannerResult : null;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(8, 8, 8, 122 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          Row(
            children: [
              BackButton(onPressed: () => Navigator.maybePop(context)),
              Expanded(
                child: Text(
                  l10n.settingsTitle,
                  maxLines: 2,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          if (shownResult != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
              child: InlineFeedbackBanner(
                text: [
                  l10n.restoreSuccess,
                  if (shownResult.safetyBackupUri != null)
                    l10n.restoreSafetyNote(shownResult.safetyBackupUri!),
                  if (shownResult.pendingSourceNames.isNotEmpty)
                    '${l10n.restorePendingSources}: ${shownResult.pendingSourceNames.join('、')}',
                ].join('\n'),
                tone: shownResult.pendingSourceNames.isEmpty ? UndoTone.success : UndoTone.warning,
                onDismiss: () {
                  ref.read(lastRestoreResultProvider.notifier).clear();
                  setState(() {
                    _bannerResult = null;
                    _shownWhileCurrent = false;
                  });
                },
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
