import 'package:minusic/shared/widgets/app_surface_card.dart';
import 'package:minusic/shared/widgets/collection_art.dart';
// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/features/backup/ui/backup_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';
import 'package:minusic/ui/icons.dart';

/// Backup entry: export the five user-data sets or open restore. All results use
/// inline feedback, never a toast (AGENTS.md 5).
class BackupPage extends ConsumerStatefulWidget {
  const BackupPage({super.key});
  @override
  ConsumerState<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends ConsumerState<BackupPage> {
  var _busy = false;
  String? _notice;
  var _warning = false;

  Future<void> _export() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    final repository = ref.read(backupRepositoryProvider);
    final gateway = ref.read(backupFileGatewayProvider);
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final artifact = await repository.exportBackup(
        'export-${DateTime.now().microsecondsSinceEpoch}',
      );
      final uri = await gateway.createDocument(artifact.suggestedFilename, artifact.content);
      if (!mounted) return;
      setState(() {
        _warning = false;
        _notice = uri == null ? l10n.backupCancelled : l10n.backupExported;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _warning = true;
          _notice = backupErrorMessage(l10n, error, fallback: l10n.backupFailed);
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(8, 8, 8, 32 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          Row(
            children: [
              BackButton(onPressed: () => Navigator.maybePop(context)),
              Expanded(
                child: Text(
                  l10n.backupTitle,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const CollectionArt(),
          Text(
            l10n.backupLocal,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              l10n.backupIncludes,
              textAlign: TextAlign.center,
              style: const TextStyle(height: 1.6),
            ),
          ),
          if (_notice != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: InlineFeedbackBanner(
                text: _notice!,
                tone: _warning ? UndoTone.warning : UndoTone.success,
                onDismiss: () => setState(() => _notice = null),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
              onPressed: _busy ? null : _export,
              icon: const MinusicIcon(MinusicIcons.upload, size: 20),
              label: Text(_busy ? l10n.backupExporting : l10n.backupExport),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
              onPressed: _busy
                  ? null
                  : () {
                      final prefix = GoRouterState.of(context).uri.path.startsWith('/mine')
                          ? '/mine'
                          : '/library';
                      context.push('$prefix/settings/restore');
                    },
              icon: const MinusicIcon(MinusicIcons.download, size: 20),
              label: Text(l10n.restoreTitle),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: AppSurfaceCard(
              radius: 18,
              padding: const EdgeInsets.all(16),
              child: Text(l10n.backupSafetyHint),
            ),
          ),
        ],
      ),
    );
  }
}
