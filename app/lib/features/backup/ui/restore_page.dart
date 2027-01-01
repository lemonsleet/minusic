import 'package:minusic/shared/widgets/app_surface_card.dart';
// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/features/backup/data/method_channel_backup_file_gateway.dart';
import 'package:minusic/features/backup/domain/backup_codec.dart';
import 'package:minusic/features/backup/domain/backup_models.dart';
import 'package:minusic/features/backup/domain/backup_service.dart';
import 'package:minusic/features/backup/ui/backup_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/app_dialog.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';
import 'package:minusic/ui/icons.dart';

class RestorePage extends ConsumerStatefulWidget {
  const RestorePage({super.key});
  @override
  ConsumerState<RestorePage> createState() => _RestorePageState();
}

class _RestorePageState extends ConsumerState<RestorePage> {
  RestorePreview? _preview;
  String? _previewUri;
  var _busy = false;
  String? _notice;
  var _warning = false;

  @override
  void initState() {
    super.initState();
    final container = ProviderScope.containerOf(context, listen: false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      container.read(lastRestoreResultProvider.notifier).clear();
    });
  }

  void _clearPreview() {
    _preview = null;
    _previewUri = null;
  }

  Future<void> _pick() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    final gateway = ref.read(backupFileGatewayProvider);
    final repository = ref.read(backupRepositoryProvider);
    ref.read(lastRestoreResultProvider.notifier).clear();
    setState(() {
      _busy = true;
      _notice = null;
      _clearPreview();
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
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final preview = await repository.inspectBackup('inspect-$stamp', uri);
      if (mounted) {
        setState(() {
          _preview = preview;
          _previewUri = uri;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _clearPreview();
          _warning = true;
          _notice = backupErrorMessage(l10n, error, fallback: l10n.backupIoError);
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirm() async {
    final preview = _preview;
    if (_busy || preview == null || _previewUri == null || !preview.canReplace) return;
    final l10n = AppLocalizations.of(context)!;
    final container = ProviderScope.containerOf(context, listen: false);

    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: l10n.restoreSummaryTitle,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${l10n.restoreSummaryTime}: ${_dateTime(preview.payload.createdAt)}'),
            const SizedBox(height: 10),
            Text(
              l10n.restoreSummaryCount(
                l10n.minePlaylists,
                preview.currentCounts.playlists,
                preview.backupCounts.playlists,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.restoreSummaryCount(
                l10n.mineFavorites,
                preview.currentCounts.favorites,
                preview.backupCounts.favorites,
              ),
            ),
            const SizedBox(height: 8),
            Text(l10n.restoreSummaryHistorySettings),
            const SizedBox(height: 12),
            Text(l10n.restoreSummarySafetyNote),
          ],
        ),
        actions: [
          AppDialogAction(
            label: l10n.restoreSummaryCancel,
            autofocus: true,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          AppDialogAction(
            label: l10n.restoreSummaryConfirm,
            primary: true,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    container.read(lastRestoreResultProvider.notifier).clear();
    setState(() {
      _busy = true;
      _notice = null;
    });
    RestoreResult? result;
    Object? failure;
    try {
      final stamp = DateTime.now().microsecondsSinceEpoch;
      result = await container
          .read(backupServiceProvider)
          .replaceAll('restore-$stamp', preview.payload);
    } catch (error) {
      // Only pre-commit failures reach here; replaceAll never awaits after commit.
      failure = error;
    } finally {
      if (mounted) setState(() => _busy = false);
    }

    final error = failure;
    if (error != null) {
      if (!mounted) return;
      final dataUntouchedBeforeCommit =
          error is SafetyBackupCancelled ||
          error is SafetyBackupFailed ||
          error is UnresolvedReferences ||
          error is BackupDocumentFailure ||
          error is BackupFormatException;
      if (dataUntouchedBeforeCommit) {
        setState(() {
          _warning = true;
          _notice = backupErrorMessage(l10n, error);
        });
      } else {
        setState(() => _notice = null);
        await showAppDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => _RollbackDialog(preview: preview, error: error),
        );
      }
      return;
    }

    final committed = result!;
    // Committed from here on: always finish via container, never an unmounted ref.
    invalidateUserDataProviders(container);
    container.read(lastRestoreResultProvider.notifier).show(committed);
    if (!mounted) return;
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      final prefix = GoRouterState.of(context).uri.path.startsWith('/mine') ? '/mine' : '/library';
      router.go('$prefix/settings');
    } else {
      setState(() {
        _warning = committed.pendingSourceNames.isNotEmpty;
        _preview = null;
        _notice = [
          l10n.restoreSuccess,
          if (committed.safetyBackupUri != null) l10n.restoreSafetyNote(committed.safetyBackupUri!),
          if (committed.pendingSourceNames.isNotEmpty)
            '${l10n.restorePendingSources}: ${committed.pendingSourceNames.join('、')}',
        ].join('\n');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final preview = _preview;
    return PopScope(
      canPop: !_busy,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(8, 8, 8, 32 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            Row(
              children: [
                BackButton(onPressed: _busy ? null : () => Navigator.maybePop(context)),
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
                style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
                onPressed: _busy ? null : _pick,
                icon: const MinusicIcon(MinusicIcons.folderOpen, size: 20),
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
            if (preview != null)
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
                    LayoutBuilder(
                      builder: (context, box) {
                        final split =
                            box.maxWidth >= 285 && MediaQuery.textScalerOf(context).scale(1) < 1.4;
                        final width = split ? (box.maxWidth - 10) / 2 : box.maxWidth;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              for (final item in [
                                _count(
                                  l10n,
                                  l10n.mineFavorites,
                                  preview.backupCounts.favorites,
                                  preview.currentCounts.favorites,
                                ),
                                _count(
                                  l10n,
                                  l10n.minePlaylists,
                                  preview.backupCounts.playlists,
                                  preview.currentCounts.playlists,
                                ),
                                _count(
                                  l10n,
                                  l10n.playlistItemsLabel,
                                  preview.backupCounts.playlistItems,
                                  preview.currentCounts.playlistItems,
                                ),
                                _count(
                                  l10n,
                                  l10n.mineRecent,
                                  preview.backupCounts.playHistory,
                                  preview.currentCounts.playHistory,
                                ),
                                _count(
                                  l10n,
                                  l10n.settingsTitle,
                                  preview.backupCounts.settings,
                                  preview.currentCounts.settings,
                                ),
                              ])
                                SizedBox(
                                  width: width,
                                  child: AppSurfaceCard(
                                    radius: 18,
                                    padding: const EdgeInsets.all(12),
                                    child: item,
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                    if (preview.earliestPlayedAt != null && preview.latestPlayedAt != null)
                      Text(
                        '${l10n.restoreHistoryRange}: '
                        '${_date(preview.earliestPlayedAt!)} – '
                        '${_date(preview.latestPlayedAt!)}',
                      ),
                    if (preview.pendingSourceNames.isNotEmpty)
                      Text(
                        '${l10n.restorePendingSources}: '
                        '${preview.pendingSourceNames.join('、')}',
                      ),
                    if (preview.unresolvedTrackIds.isNotEmpty)
                      Text(
                        '${l10n.restoreUnresolved}\n${preview.unresolvedTrackIds.join(', ')}',
                        style: TextStyle(color: Theme.of(context).colorScheme.error),
                      ),
                    if (preview.canReplace)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(double.infinity, 48),
                          ),
                          onPressed: _busy ? null : _confirm,
                          child: Text(_busy ? l10n.restoreWorking : l10n.restoreConfirm),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _count(AppLocalizations l10n, String label, int backup, int current) {
    return Text('$label: ${l10n.restoreBackupCount(backup, current)}');
  }

  static String _dateTime(DateTime value) {
    final local = value.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${_date(value)} $hh:$mm';
  }

  static String _date(DateTime value) {
    final y = value.year;
    final m = value.month.toString().padLeft(2, '0');
    final d = value.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

class _RollbackDialog extends StatefulWidget {
  const _RollbackDialog({required this.preview, required this.error});

  final RestorePreview preview;
  final Object error;

  @override
  State<_RollbackDialog> createState() => _RollbackDialogState();
}

class _RollbackDialogState extends State<_RollbackDialog> {
  var _showDetails = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AppDialog(
      title: l10n.restoreRollbackTitle,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.restoreRollbackBody(
              widget.preview.currentCounts.playlists,
              widget.preview.currentCounts.favorites,
            ),
          ),
          const SizedBox(height: 10),
          Text(l10n.restoreRollbackNote),
          if (_showDetails) ...[
            const SizedBox(height: 12),
            SelectableText(
              '${backupErrorMessage(l10n, widget.error)}\n${widget.error}',
              style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 13),
            ),
          ],
        ],
      ),
      actions: [
        if (!_showDetails)
          AppDialogAction(
            label: l10n.viewDetails,
            onPressed: () => setState(() => _showDetails = true),
          ),
        AppDialogAction(
          label: l10n.restoreGotIt,
          primary: true,
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
