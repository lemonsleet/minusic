import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/sources_repository.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/onboarding/ui/permission_controller.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/bottom_clearance.dart';
import 'package:minusic/shared/widgets/confirm_dialog.dart';
import 'package:minusic/ui/ui.dart';

String directoryLabelFromUri(String uri) {
  var decoded = uri;
  try {
    decoded = Uri.decodeFull(uri);
  } catch (_) {}
  if (decoded.contains('/tree/')) decoded = decoded.split('/tree/').last;
  final parts = decoded.split('/').where((part) => part.isNotEmpty).toList();
  final last = parts.isEmpty ? decoded : parts.last;
  final name = last.contains(':') ? last.split(':').last : last;
  return name.trim();
}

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
  int? _previewSeconds;
  String? _lastFolderLabel;
  String? _lastImportSummary;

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
            _requestId = null;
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
    await ref.read(libraryControllerProvider.notifier).cancel();
    if (mounted) {
      setState(() {
        _requestId = null;
        _progress = null;
      });
    }
  }

  String _summaryText(AppLocalizations l10n, ScanProgress result, int limitSeconds) {
    return limitSeconds > 0 && result.unknownDurationCount > 0
        ? l10n.importSummaryUnknown(
            result.insertedCount,
            result.filteredCount,
            result.unknownDurationCount,
          )
        : l10n.importSummary(result.insertedCount, result.filteredCount);
  }

  Future<void> _importDirectory(int limitSeconds) async {
    final l10n = AppLocalizations.of(context)!;
    await ref
        .read(libraryControllerProvider.notifier)
        .importDirectory(
          onComplete: (result, uri) {
            if (!mounted) return;
            ref.invalidate(scanFailuresProvider);
            if (!result.isSuccessful || result.isCancelled) return;
            final parsed = directoryLabelFromUri(uri);
            final label = parsed.isEmpty ? l10n.folderImportedLabel : parsed;
            final summary = _summaryText(l10n, result, limitSeconds);
            setState(() {
              _lastFolderLabel = label;
              _lastImportSummary = summary;
            });
            ref
                .read(undoControllerProvider.notifier)
                .pushMessage('$label · $summary', tone: UndoTone.success);
          },
        );
  }

  Future<void> _importFiles(int limitSeconds) async {
    final l10n = AppLocalizations.of(context)!;
    await ref
        .read(libraryControllerProvider.notifier)
        .importFiles(
          onComplete: (result) {
            if (!mounted) return;
            ref.invalidate(scanFailuresProvider);
            if (!result.isSuccessful || result.isCancelled) return;
            ref
                .read(undoControllerProvider.notifier)
                .pushMessage(_summaryText(l10n, result, limitSeconds), tone: UndoTone.success);
          },
        );
  }

  Future<void> _showFailures() async {
    ref.invalidate(scanFailuresProvider);
    final failures = await ref.read(scanFailuresProvider.future);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    if (failures.isEmpty) {
      ref
          .read(undoControllerProvider.notifier)
          .pushMessage(l10n.noFailures, tone: UndoTone.success);
      return;
    }
    await showUiSheet<void>(
      context: context,
      builder: (context) => UiSheet(
        title: Text(l10n.failureDetails),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
          children: [
            for (final failure in failures)
              UiListRow(
                title: Text(failure.reason),
                subtitle: Text(failure.uri, maxLines: 3, overflow: TextOverflow.ellipsis),
              ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(time.month)}-${two(time.day)} ${two(time.hour)}:${two(time.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = UiColors.of(context);
    final sources = ref.watch(sourcesProvider);
    final failures = ref.watch(scanFailuresProvider).value ?? const <ScanFailure>[];
    final settings = ref.watch(appSettingsProvider).value ?? const AppSettings();
    final limitSeconds = _previewSeconds ?? settings.importMinDurationSeconds;
    final importState = ref.watch(libraryControllerProvider);
    final running = (_progress != null && !_progress!.isComplete) || importState.isScanning;
    final items = sources.value ?? const <SourceSnapshot>[];
    final mediaSource = items
        .where((item) => item.id == DriftSourcesRepository.mediaStoreSourceId)
        .firstOrNull;
    final mediaConnected =
        mediaSource != null && (mediaSource.status == 'online' || mediaSource.status == 'partial');
    final indexedCount = items.fold<int>(0, (sum, item) => sum + item.trackCount);
    final folderSubtitle = _lastFolderLabel == null
        ? l10n.importFolderSubtitle
        : '$_lastFolderLabel · ${_lastImportSummary ?? ''}';

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          28 + bottomContentInset(context, discVisible: false),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                UiIconButton(
                  icon: MinusicIcons.back,
                  plain: true,
                  semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: () => Navigator.maybePop(context),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(l10n.sourcesTitle, style: UiTypography.h1(context))),
              ],
            ),
            const SizedBox(height: 18),
            UiCard(
              radius: 24,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.importManualTitle,
                          style: UiTypography.title(context)
                              .copyWith(fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          folderSubtitle,
                          style: UiTypography.secondary(context).copyWith(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  UiButton(
                    label: l10n.chooseFolder,
                    variant: UiButtonVariant.primary,
                    minHeight: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    onPressed: running
                        ? null
                        : () => _importDirectory(settings.importMinDurationSeconds),
                  ),
                ],
              ),
            ),
            _GroupLabel(text: l10n.importFilterGroup),
            UiCard(
              radius: 22,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.minDurationLabel,
                          style: UiTypography.title(context)
                              .copyWith(fontSize: 17, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        limitSeconds == 0
                            ? l10n.durationNoFilter
                            : l10n.durationSeconds(limitSeconds),
                        style: UiTypography.title(context).copyWith(color: colors.accentFg),
                      ),
                    ],
                  ),
                  UiSlider(
                    value: limitSeconds.toDouble(),
                    min: 0,
                    max: 120,
                    step: 1,
                    semanticLabel: l10n.minDurationLabel,
                    onPreview: (value) => setState(() => _previewSeconds = value.round()),
                    onChanged: (value) async {
                      final next = value.round().clamp(0, 120);
                      setState(() => _previewSeconds = null);
                      await ref
                          .read(appSettingsRepositoryProvider)
                          .saveImportMinDurationSeconds(next);
                    },
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(l10n.durationSeconds(0), style: UiTypography.label(context)),
                      Text(l10n.durationSeconds(120), style: UiTypography.label(context)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.durationFilterNote,
                    style: UiTypography.secondary(context).copyWith(fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  Divider(height: 1, color: colors.line),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.filterUnplayableLabel,
                              style: UiTypography.body(context)
                                  .copyWith(fontSize: 15, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n.filterUnplayableNote,
                              style: UiTypography.secondary(context).copyWith(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      UiSwitch(
                        value: settings.importFilterUnplayable,
                        semanticLabel: l10n.filterUnplayableLabel,
                        onChanged: (value) => ref
                            .read(appSettingsRepositoryProvider)
                            .saveImportFilterUnplayable(value),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            _GroupLabel(text: l10n.sourcesAndScanGroup),
            UiCard(
              radius: 22,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  MinusicIcon(
                    mediaConnected ? MinusicIcons.check : MinusicIcons.smartphone,
                    size: 20,
                    color: mediaConnected ? colors.accentFg : colors.muted,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mediaConnected ? l10n.mediaStoreConnected : l10n.mediaStoreUnavailable,
                          style: UiTypography.title(context).copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          failures.isEmpty
                              ? l10n.indexedSummary(indexedCount)
                              : '${l10n.indexedSummary(indexedCount)} · ${l10n.sourcesFailures(failures.length)}',
                          style: UiTypography.secondary(context),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            UiCard(
              radius: 22,
              child: Column(
                children: [
                  UiListRow(
                    contentPadding: const EdgeInsets.fromLTRB(20, 8, 14, 8),
                    title: Text(l10n.systemMediaLibrary),
                    subtitle: Text(
                      mediaSource?.lastSeenAt == null
                          ? l10n.neverScanned
                          : l10n.recentScanLabel(_formatTime(mediaSource!.lastSeenAt!)),
                    ),
                    trailing: UiButton(
                      label: l10n.sourcesRefresh,
                      variant: UiButtonVariant.text,
                      onPressed: running ? null : () => _reconcile(),
                    ),
                  ),
                  UiListRow(
                    contentPadding: const EdgeInsets.fromLTRB(20, 8, 14, 8),
                    title: Text(l10n.addAudioFilesAlone),
                    subtitle: Text(l10n.pickAudioFilesHint),
                    trailing: UiButton(
                      label: l10n.addAction,
                      variant: UiButtonVariant.text,
                      onPressed: running
                          ? null
                          : () => _importFiles(settings.importMinDurationSeconds),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                UiButton(
                  label: l10n.reconnect,
                  variant: UiButtonVariant.primary,
                  onPressed: running ? null : () => _reconcile(),
                ),
                const SizedBox(width: 12),
                UiButton(
                  label: l10n.failureDetails,
                  variant: UiButtonVariant.secondary,
                  onPressed: _showFailures,
                ),
              ],
            ),
            if (running || _progress != null) ...[
              const SizedBox(height: 12),
              UiCard(
                radius: 18,
                child: UiListRow(
                  leading: running
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const MinusicIcon(MinusicIcons.circleCheck, size: 22),
                  title: Text(
                    _progress == null
                        ? l10n.scanProgress(importState.progress?.processedCount ?? 0)
                        : l10n.scanProgress(_progress!.processedCount),
                  ),
                  trailing: running
                      ? UiButton(
                          label: l10n.cancel,
                          variant: UiButtonVariant.text,
                          onPressed: _cancel,
                        )
                      : null,
                ),
              ),
            ],
            if (_error != null || importState.error != null) ...[
              const SizedBox(height: 12),
              UiInlineFeedback(
                text: '${l10n.scanFailed} ${_error ?? importState.error}',
                tone: UiInlineTone.warning,
              ),
            ],
            const SizedBox(height: 12),
            UiCard(
              radius: 18,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Text(
                l10n.reconnectHint,
                style: UiTypography.secondary(context).copyWith(fontSize: 13, height: 1.5),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                UiButton(
                  label: l10n.sourcesAddFiles,
                  variant: UiButtonVariant.secondary,
                  icon: MinusicIcons.music,
                  onPressed: running ? null : () => _importFiles(settings.importMinDurationSeconds),
                ),
                UiButton(
                  label: l10n.sourcesAddDirectory,
                  variant: UiButtonVariant.secondary,
                  icon: MinusicIcons.folderPlus,
                  onPressed: running
                      ? null
                      : () => _importDirectory(settings.importMinDurationSeconds),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (sources.hasError)
              UiInlineFeedback(
                text: l10n.libraryReadFailed,
                tone: UiInlineTone.warning,
                actionLabel: l10n.retry,
                onAction: () => ref.invalidate(sourcesProvider),
              )
            else if (sources.hasValue && items.isEmpty)
              UiCard(
                radius: 18,
                child: UiListRow(
                  leading: const MinusicIcon(MinusicIcons.folderOpen, size: 22),
                  title: Text(l10n.sourcesEmpty),
                ),
              )
            else
              for (final source in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: UiCard(
                    radius: 20,
                    child: _SourceRow(source: source, onReconcile: _reconcile),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 20, 0, 10),
      child: Text(text, style: UiTypography.label(context).copyWith(letterSpacing: 1.2)),
    );
  }
}

class _SourceRow extends ConsumerWidget {
  const _SourceRow({required this.source, required this.onReconcile});

  final SourceSnapshot source;
  final ValueChanged<String> onReconcile;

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
    return UiListRow(
      leading: MinusicIcon(
        source.type == 'mediaStore' ? MinusicIcons.smartphone : MinusicIcons.folderOpen,
        size: 22,
      ),
      title: Text(source.displayName),
      subtitle: Text('$status · ${l10n.trackCount(source.trackCount)}'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          UiIconButton(
            icon: MinusicIcons.refresh,
            plain: true,
            size: 40,
            iconSize: 18,
            semanticLabel: '${l10n.sourcesRefresh} ${source.displayName}',
            onPressed: () => onReconcile(source.id),
          ),
          if (source.status == 'revoked')
            UiIconButton(
              icon: MinusicIcons.settings,
              plain: true,
              size: 40,
              iconSize: 18,
              semanticLabel: l10n.openSystemSettings,
              onPressed: () => ref.read(permissionControllerProvider.notifier).openSettings(),
            ),
          UiIconButton(
            icon: MinusicIcons.trash,
            plain: true,
            size: 40,
            iconSize: 18,
            danger: true,
            semanticLabel: '${l10n.sourcesRemove} ${source.displayName}',
            onPressed: () async {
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
            },
          ),
        ],
      ),
    );
  }
}
