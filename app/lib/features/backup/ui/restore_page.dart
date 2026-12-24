import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/backup/domain/backup_models.dart';
import 'package:minusic/features/backup/ui/backup_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';

/// Restore flow: pick → inspect/preview → safety backup + single-transaction
/// replace. Blocks when references are unresolved; never reports false success.
class RestorePage extends ConsumerStatefulWidget {
  const RestorePage({super.key});
  @override
  ConsumerState<RestorePage> createState() => _RestorePageState();
}

class _RestorePageState extends ConsumerState<RestorePage> {
  RestorePreview? _preview;
  var _busy = false;
  String? _notice;
  var _warning = false;

  Future<void> _pick() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    final gateway = ref.read(backupFileGatewayProvider);
    final repository = ref.read(backupRepositoryProvider);
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final uri = await gateway.pickDocument();
      if (uri == null) {
        if (mounted) {
          setState(() {
            _warning = false;
            _notice = l10n.backupCancelled;
          });
        }
        return;
      }
      final preview = await repository.inspectBackup(
        'inspect-${DateTime.now().microsecondsSinceEpoch}',
        uri,
      );
      if (mounted) setState(() => _preview = preview);
    } catch (_) {
      if (mounted) {
        setState(() {
          _warning = true;
          _notice = l10n.backupFailed;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirm() async {
    final preview = _preview;
    if (_busy || preview == null || !preview.canReplace) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      await ref
          .read(backupServiceProvider)
          .replaceAll('restore-${DateTime.now().microsecondsSinceEpoch}', preview.payload);
      if (mounted) {
        setState(() {
          _warning = false;
          _notice = l10n.restoreSuccess;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _warning = true;
          _notice = l10n.restoreFailed;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final preview = _preview;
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
                  l10n.restoreTitle,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              onPressed: _busy ? null : _pick,
              icon: const Icon(Icons.folder_open_outlined),
              label: Text(l10n.restorePick),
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
          if (preview != null) ...[
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.restorePreviewTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(l10n.restoreCounts),
                  Text(
                    l10n.restoreBackupCount(
                      preview.backupCounts.favorites,
                      preview.currentCounts.favorites,
                    ),
                  ),
                  if (preview.pendingSourceNames.isNotEmpty) Text(l10n.restorePendingSources),
                  if (!preview.canReplace)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        l10n.restoreUnresolved,
                        style: TextStyle(color: Theme.of(context).colorScheme.error),
                      ),
                    ),
                  if (preview.canReplace)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: FilledButton(
                        onPressed: _busy ? null : _confirm,
                        child: Text(_busy ? l10n.restoreWorking : l10n.restoreConfirm),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
