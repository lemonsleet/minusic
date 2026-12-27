// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/features/backup/domain/backup_models.dart';
import 'package:minusic/features/backup/ui/backup_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/overlay/overlay_providers.dart';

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
  String? _lastShownNotice;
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
    container.read(lastRestoreResultProvider.notifier).clear();
    setState(() {
      _busy = true;
      _notice = null;
    });
    RestoreResult result;
    try {
      final stamp = DateTime.now().microsecondsSinceEpoch;
      result = await container
          .read(backupServiceProvider)
          .replaceAll('restore-$stamp', preview.payload);
    } catch (error) {
      // Only pre-commit failures reach here; replaceAll never awaits after commit.
      if (mounted) {
        setState(() {
          _warning = true;
          _notice = backupErrorMessage(l10n, error);
        });
      }
      return;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    // Committed from here on: always finish via container, never an unmounted ref.
    invalidateUserDataProviders(container);
    container.read(lastRestoreResultProvider.notifier).show(result);
    if (!mounted) return;
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      final prefix = GoRouterState.of(context).uri.path.startsWith('/mine') ? '/mine' : '/library';
      router.go('$prefix/settings');
    } else {
      setState(() {
        _warning = result.pendingSourceNames.isNotEmpty;
        _preview = null;
        _notice = [
          l10n.restoreSuccess,
          if (result.safetyBackupUri != null) l10n.restoreSafetyNote(result.safetyBackupUri!),
          if (result.pendingSourceNames.isNotEmpty)
            '${l10n.restorePendingSources}: ${result.pendingSourceNames.join('、')}',
        ].join('\n');
      });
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
              .show(ImportantAlertData(dedupKey: 'restore-notice', title: text));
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
    final preview = _preview;
    return PopScope(
      canPop: !_busy,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(8, 8, 8, 122 + MediaQuery.viewPaddingOf(context).bottom),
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
                icon: const Icon(Icons.folder_open_outlined),
                label: Text(l10n.restorePick),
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
                      l10n.manualGenresLabel,
                      preview.backupCounts.genreOverrides,
                      preview.currentCounts.genreOverrides,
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
                          style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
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

  static String _date(DateTime value) {
    final y = value.year;
    final m = value.month.toString().padLeft(2, '0');
    final d = value.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
