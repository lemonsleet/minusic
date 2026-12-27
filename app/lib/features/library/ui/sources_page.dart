import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/sources_repository.dart';
import 'package:minusic/features/onboarding/ui/permission_controller.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/overlay/overlay_providers.dart';
import 'package:minusic/shared/widgets/confirm_dialog.dart';

class SourcesPage extends ConsumerStatefulWidget {
  const SourcesPage({super.key});
  @override
  ConsumerState<SourcesPage> createState() => _SourcesPageState();
}

class _SourcesPageState extends ConsumerState<SourcesPage> {
  StreamSubscription<ScanProgress>? _subscription;
  ScanProgress? _progress;
  String? _error;
  String? _requestId;
  String? _lastShownError;
  SourcesRepository? _sourcesRepository;

  @override
  void dispose() {
    final requestId = _requestId;
    final sourcesRepository = _sourcesRepository;
    if (requestId != null && sourcesRepository != null) {
      unawaited(sourcesRepository.cancelReconcile(requestId));
    }
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  Future<void> _reconcile([String sourceId = DriftSourcesRepository.mediaStoreSourceId]) async {
    if (_requestId != null) await _cancel();
    await _subscription?.cancel();
    final id = 'reconcile-${DateTime.now().microsecondsSinceEpoch}';
    setState(() {
      _progress = null;
      _error = null;
    });
    _requestId = id;
    final sourcesRepository = ref.read(sourcesRepositoryProvider);
    _sourcesRepository = sourcesRepository;
    _subscription = sourcesRepository
        .reconcile(id, sourceId)
        .listen(
          (progress) {
            if (mounted) setState(() => _progress = progress);
            if (progress.isComplete) {
              _requestId = null;
              ref.invalidate(sourcesProvider);
              ref.invalidate(scanFailuresProvider);
            }
          },
          onError: (Object error) {
            if (mounted) setState(() => _error = '$error');
          },
        );
  }

  Future<void> _cancel() async {
    final requestId = _requestId;
    if (requestId != null) {
      await ref.read(sourcesRepositoryProvider).cancelReconcile(requestId);
    }
    await _subscription?.cancel();
    if (mounted) {
      setState(() {
        _requestId = null;
        _progress = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (_error != _lastShownError) {
      _lastShownError = _error;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final alerts = ref.read(importantAlertProvider.notifier);
        if (_error != null) {
          alerts.show(
            ImportantAlertData(
              dedupKey: 'sources-scan-error',
              title: l10n.scanFailed,
              message: _error!,
            ),
          );
        } else {
          alerts.resolve('sources-scan-error');
        }
      });
    }
    final sources = ref.watch(sourcesProvider);
    final failures = ref.watch(scanFailuresProvider).value ?? const <ScanFailure>[];
    final running = _progress != null && !_progress!.isComplete;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: 122 + MediaQuery.viewPaddingOf(context).bottom),
        child: Column(
          children: [
            ListTile(
              leading: BackButton(onPressed: () => Navigator.maybePop(context)),
              title: Text(l10n.sourcesTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
              trailing: BrowseIconButton(
                icon: Icons.refresh,
                tooltip: l10n.sourcesRefresh,
                onPressed: running ? null : _reconcile,
              ),
            ),
            if (running || _progress != null)
              ListTile(
                leading: running
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_circle_outline),
                title: Text(_progress == null ? '' : l10n.scanProgress(_progress!.processedCount)),
                trailing: running ? TextButton(onPressed: _cancel, child: Text(l10n.cancel)) : null,
              ),
            Expanded(
              child: sources.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => BrowseMessage(
                  icon: Icons.error_outline,
                  message: l10n.libraryReadFailed,
                  actionLabel: l10n.retry,
                  onAction: () => ref.invalidate(sourcesProvider),
                ),
                data: (items) => ListView(
                  children: [
                    if (items.isEmpty)
                      BrowseMessage(icon: Icons.folder_off_outlined, message: l10n.sourcesEmpty),
                    for (final source in items) _SourceTile(source: source, onChanged: _reconcile),
                    if (failures.isNotEmpty) ...[
                      ListTile(
                        leading: const Icon(Icons.error_outline),
                        title: Text(l10n.sourcesFailures(failures.length)),
                      ),
                      for (final failure in failures)
                        ListTile(
                          dense: true,
                          title: Text(failure.reason),
                          subtitle: Text(failure.uri, maxLines: 2, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Wrap(
                spacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () async {
                      await ref.read(libraryControllerProvider.notifier).importFiles();
                      ref.invalidate(scanFailuresProvider);
                    },
                    icon: const Icon(Icons.audio_file),
                    label: Text(l10n.sourcesAddFiles),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await ref.read(libraryControllerProvider.notifier).importDirectory();
                      ref.invalidate(scanFailuresProvider);
                    },
                    icon: const Icon(Icons.create_new_folder_outlined),
                    label: Text(l10n.sourcesAddDirectory),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceTile extends ConsumerWidget {
  const _SourceTile({required this.source, required this.onChanged});
  final SourceSnapshot source;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final status = switch (source.status) {
      'online' => l10n.sourcesStatusOnline,
      'offline' => l10n.sourcesStatusOffline,
      'revoked' => l10n.sourcesStatusRevoked,
      'removed' => l10n.sourcesStatusRemoved,
      'partial' => l10n.sourcesStatusPartial,
      _ => source.status,
    };
    return ListTile(
      leading: Icon(source.type == 'mediaStore' ? Icons.phone_android : Icons.folder_open),
      title: Text(source.displayName),
      subtitle: Text('$status · ${l10n.trackCount(source.trackCount)}'),
      trailing: PopupMenuButton<String>(
        tooltip: l10n.moreTrackActions,
        onSelected: (value) async {
          if (value == 'refresh') {
            onChanged(source.id);
            return;
          }
          if (value == 'settings') {
            await ref.read(permissionControllerProvider.notifier).openSettings();
            return;
          }
          if (value == 'remove') {
            final confirmed = await showConfirmDialog(
              context,
              title: l10n.sourcesRemove,
              message: l10n.sourcesRemoveConfirm(source.displayName),
              confirmLabel: l10n.sourcesRemove,
              danger: true,
            );
            if (!confirmed) return;
            await ref.read(sourcesRepositoryProvider).removeSource(source.id);
            ref.read(messageToastProvider.notifier).show(l10n.sourcesRemoved);
            ref.invalidate(sourcesProvider);
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(value: 'refresh', child: Text(l10n.sourcesRefresh)),
          if (source.status == 'revoked')
            PopupMenuItem(value: 'settings', child: Text(l10n.openSystemSettings)),
          PopupMenuItem(value: 'remove', child: Text(l10n.sourcesRemove)),
        ],
      ),
    );
  }
}
