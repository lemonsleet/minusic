import 'package:minusic/shared/widgets/app_surface_card.dart';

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
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/confirm_dialog.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';
import 'package:minusic/shared/widgets/app_list_row.dart';
import 'package:minusic/shared/widgets/bottom_clearance.dart';
import 'package:minusic/ui/icons.dart';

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
    final sources = ref.watch(sourcesProvider);
    final failures = ref.watch(scanFailuresProvider).value ?? const <ScanFailure>[];
    final running = _progress != null && !_progress!.isComplete;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomContentInset(context, discVisible: false)),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 18),
              child: Row(
                children: [
                  BrowseIconButton(
                    icon: MinusicIcons.back,
                    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                    onPressed: () => Navigator.maybePop(context),
                  ),
                  Expanded(
                    child: Text(
                      l10n.sourcesTitle,
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                    ),
                  ),
                  BrowseIconButton(
                    icon: MinusicIcons.refresh,
                    tooltip: l10n.sourcesRefresh,
                    onPressed: running ? null : _reconcile,
                  ),
                ],
              ),
            ),
            if (running || _progress != null)
              AppListRow(
                leading: running
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const MinusicIcon(MinusicIcons.circleCheck, size: 24),
                title: Text(_progress == null ? '' : l10n.scanProgress(_progress!.processedCount)),
                trailing: running ? TextButton(onPressed: _cancel, child: Text(l10n.cancel)) : null,
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: InlineFeedbackBanner(
                  text: '${l10n.scanFailed} $_error',
                  tone: UndoTone.warning,
                ),
              ),
            Expanded(
              child: sources.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => BrowseMessage(
                  icon: MinusicIcons.circleAlert,
                  message: l10n.libraryReadFailed,
                  actionLabel: l10n.retry,
                  onAction: () => ref.invalidate(sourcesProvider),
                ),
                data: (items) => ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    if (items.isEmpty)
                      BrowseMessage(icon: MinusicIcons.folder, message: l10n.sourcesEmpty),
                    for (final source in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AppSurfaceCard(
                          radius: 18,
                          child: _SourceTile(source: source, onChanged: _reconcile),
                        ),
                      ),
                    if (failures.isNotEmpty) ...[
                      AppListRow(
                        leading: const MinusicIcon(MinusicIcons.circleAlert, size: 24),
                        title: Text(l10n.sourcesFailures(failures.length)),
                      ),
                      for (final failure in failures)
                        AppListRow(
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
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () async {
                      await ref.read(libraryControllerProvider.notifier).importFiles();
                      ref.invalidate(scanFailuresProvider);
                    },
                    icon: MinusicIcon(
                      MinusicIcons.music,
                      size: 18,
                      color: Theme.of(context).colorScheme.onPrimary,
                    ),
                    label: Text(l10n.sourcesAddFiles),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await ref.read(libraryControllerProvider.notifier).importDirectory();
                      ref.invalidate(scanFailuresProvider);
                    },
                    icon: MinusicIcon(
                      MinusicIcons.folderPlus,
                      size: 18,
                      color: Theme.of(context).colorScheme.primary,
                    ),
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
    return AppListRow(
      leading: MinusicIcon(
        source.type == 'mediaStore' ? MinusicIcons.smartphone : MinusicIcons.folderOpen,
        size: 24,
      ),
      title: Text(source.displayName),
      subtitle: Text('$status · ${l10n.trackCount(source.trackCount)}'),
      trailing: PopupMenuButton<String>(
        tooltip: l10n.moreTrackActions,
        icon: const MinusicIcon(MinusicIcons.more, size: 20),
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
            ref.read(undoControllerProvider.notifier).pushMessage(l10n.sourcesRemoved);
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
