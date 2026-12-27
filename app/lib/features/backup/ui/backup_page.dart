// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/features/backup/ui/backup_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/overlay/overlay_providers.dart';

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
  String? _lastShownNotice;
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

  void _syncNoticeOverlay(AppLocalizations l10n) {
    if (_notice == null) {
      _lastShownNotice = null;
      return;
    }
    if (_notice != _lastShownNotice) {
      _lastShownNotice = _notice;
      final text = _notice!;
      final warning = _warning;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (warning) {
          ref.read(importantAlertProvider.notifier).clear();
          ref
              .read(importantAlertProvider.notifier)
              .show(ImportantAlertData(dedupKey: 'backup-notice', title: text));
        } else {
          ref.read(messageToastProvider.notifier).show(text);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    _syncNoticeOverlay(l10n);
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
                  l10n.backupTitle,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          Padding(padding: const EdgeInsets.all(16), child: Text(l10n.backupIncludes)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
              onPressed: _busy ? null : _export,
              icon: const Icon(Icons.upload_outlined),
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
              icon: const Icon(Icons.download_outlined),
              label: Text(l10n.restoreTitle),
            ),
          ),
        ],
      ),
    );
  }
}
