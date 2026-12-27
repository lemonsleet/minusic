import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/classification_service.dart';
import 'package:minusic/features/library/data/preset_genres.dart';
import 'package:minusic/features/library/data/sources_repository.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/shared/widgets/search_bar_shell.dart';
import 'package:minusic/shared/widgets/track_actions_sheet.dart';
import 'package:minusic/shared/widgets/track_tile.dart';
import 'package:minusic/shared/overlay/overlay_providers.dart';

const librarySearchKey = Key('library-search');
const libraryArtistsKey = Key('library-artists');
const libraryGenresKey = Key('library-genres');
const librarySortKey = Key('library-sort');
const libraryClearFiltersKey = Key('library-clear-filters');
const librarySourcesLinkKey = Key('library-sources-link');
const libraryMultiSelectBarKey = Key('library-multiselect-bar');
const libraryFeedbackKey = Key('library-feedback');
const libraryNoticeKey = Key('library-notice');
const libraryLoadingKey = Key('library-loading');

/// Height of the scrollable title block above the pinned search box, shared
/// with SearchPage so opening search keeps the search box at the same viewport Y.
double libraryTitleBlockHeight(BuildContext context) {
  final scale = MediaQuery.textScalerOf(context).scale(1);
  return scale > 1.3 ? 84 : 62;
}

double browseHorizontalInset(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 375 ? 16 : 18;

String browseBranchPrefix(BuildContext context) {
  final path = GoRouterState.of(context).uri.path;
  return path.startsWith('/mine') ? '/mine' : '/library';
}

String browseAvailabilityLabel(AppLocalizations l10n, String availability) =>
    switch (availability) {
      'offline' => l10n.availabilityOffline,
      'revoked' => l10n.availabilityRevoked,
      'removed' => l10n.availabilityRemoved,
      'pending' => l10n.availabilityPending,
      _ => l10n.availabilityAvailable,
    };

class BrowseIconButton extends StatelessWidget {
  const BrowseIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon),
      tooltip: tooltip,
      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
    );
  }
}

class BrowseMessage extends StatelessWidget {
  const BrowseMessage({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: colors.surface, shape: BoxShape.circle),
            child: Icon(icon, size: 30, color: colors.accent),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.text, fontSize: 16, fontWeight: FontWeight.w600),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 16),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
          if (secondaryLabel != null)
            TextButton(onPressed: onSecondary, child: Text(secondaryLabel!)),
        ],
      ),
    );
  }
}

/// Loading skeleton matching TrackTile geometry (62dp min height, 44dp cover).
class BrowseSkeletonTile extends StatelessWidget {
  const BrowseSkeletonTile({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    Widget bar(double width) => Container(
      width: width,
      height: 12,
      decoration: BoxDecoration(color: colors.line, borderRadius: BorderRadius.circular(6)),
    );
    return ExcludeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: 62),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: colors.line, borderRadius: BorderRadius.circular(9)),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [bar(140), const SizedBox(height: 8), bar(90)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared SliverPersistentHeader delegate for the pinned search box
/// (DESIGN.md §6 搜索与范围筛选: opaque background, 1dp line once stuck).
class SearchWrapHeaderDelegate extends SliverPersistentHeaderDelegate {
  SearchWrapHeaderDelegate({
    required this.extent,
    required this.boxHeight,
    required this.childBuilder,
  });

  final double extent;
  final double boxHeight;
  final Widget Function(BuildContext context, bool stuck) childBuilder;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  bool shouldRebuild(covariant SearchWrapHeaderDelegate oldDelegate) =>
      oldDelegate.extent != extent || oldDelegate.boxHeight != boxHeight;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final stuck = shrinkOffset > 0.5;
    final colors = Theme.of(context).extension<AppColors>()!;
    final inset = browseHorizontalInset(context);
    final bottomPad = (12.0 - (stuck ? 1.0 : 0.0));
    return ColoredBox(
      color: colors.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 10, inset, bottomPad),
            child: childBuilder(context, stuck),
          ),
          if (stuck) Container(height: 1, color: colors.line),
        ],
      ),
    );
  }
}

class LibraryPage extends ConsumerStatefulWidget {
  const LibraryPage({super.key});

  @override
  ConsumerState<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends ConsumerState<LibraryPage> {
  static const TrackListParams _params = TrackListParams(sort: TrackSort.title);

  final Set<String> _selected = <String>{};
  late final ScrollController _scrollController = ScrollController();
  bool _selecting = false;
  bool _loadMorePending = false;
  bool _exhausted = false;
  int _lastAlertFailureCount = -1;

  final List<ProviderSubscription<dynamic>> _subscriptions = [];

  @override
  void initState() {
    super.initState();
    _setupScrollListener();
    _subscriptions.add(
      ref.listenManual<bool>(
        sourcesProvider.select((v) => v.value?.any((s) => s.status == 'revoked') ?? false),
        (prev, revoked) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final alerts = ref.read(importantAlertProvider.notifier);
            if (revoked) {
              alerts.show(
                ImportantAlertData(
                  dedupKey: 'library-source-revoked',
                  title: AppLocalizations.of(context)!.availabilityRevoked,
                  actionLabel: AppLocalizations.of(context)!.trackViewSources,
                  onAction: () {
                    if (mounted) context.go('${browseBranchPrefix(context)}/sources');
                  },
                  keepOpenOnAction: true,
                ),
              );
            } else {
              alerts.resolve('library-source-revoked');
            }
          });
        },
        fireImmediately: true,
      ),
    );
    _subscriptions.add(
      ref.listenManual<bool>(libraryControllerProvider.select((s) => s.error != null), (
        prev,
        hasErr,
      ) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final alerts = ref.read(importantAlertProvider.notifier);
          final l10n = AppLocalizations.of(context)!;
          if (hasErr) {
            alerts.show(
              ImportantAlertData(
                dedupKey: 'library-scan-failed',
                title: l10n.scanFailed,
                actionLabel: l10n.retry,
                onAction: () => ref.read(libraryControllerProvider.notifier).scanAll(),
                keepOpenOnAction: true,
              ),
            );
          } else {
            alerts.resolve('library-scan-failed');
          }
        });
      }, fireImmediately: true),
    );
  }

  @override
  void dispose() {
    for (final s in _subscriptions) {
      s.close();
    }
    _scrollController.dispose();
    super.dispose();
  }

  void _openSearch() {
    final prefix = browseBranchPrefix(context);
    final h = libraryTitleBlockHeight(context);
    final offset = _scrollController.hasClients ? _scrollController.offset.clamp(0.0, h) : 0.0;
    context.push('$prefix/search', extra: offset);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final prefix = browseBranchPrefix(context);
    final state = ref.watch(libraryControllerProvider);
    final tracksAsync = ref.watch(pagedTracksProvider(_params));
    final favoriteIds = ref.watch(favoriteIdsProvider).value ?? const <String>{};

    final failureCount = state.progress?.failures.length ?? 0;
    final sourceRevoked =
        ref.watch(sourcesProvider).value?.any((source) => source.status == 'revoked') ?? false;
    final scanError = state.error != null;
    final alertSig = Object.hash(failureCount, sourceRevoked, scanError);
    if (alertSig != _lastAlertFailureCount) {
      _lastAlertFailureCount = alertSig;
      final alerts = ref.read(importantAlertProvider.notifier);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (failureCount > 0) {
          alerts.show(
            ImportantAlertData(
              dedupKey: 'library-scan-failures',
              title: l10n.partialFailureSummary(failureCount),
              actionLabel: l10n.view,
              onAction: () => _showFailures(failures: state.progress!.failures, prefix: prefix),
              keepOpenOnAction: true,
            ),
          );
        } else {
          alerts.resolve('library-scan-failures');
        }
      });
    }

    // Separate fixed-key post-frame sync for source revocation / scan failure
    // (kept pure so progress ticks never re-show a manually dismissed alert).
    final items = tracksAsync.value;
    final loading = items == null && !tracksAsync.hasError;
    final boxHeight = MediaQuery.textScalerOf(context).scale(15) >= 26 ? 76.0 : 52.0;
    final titleH = libraryTitleBlockHeight(context);
    final inset = browseHorizontalInset(context);

    final selectedIds = <String>[
      for (final track in items ?? const <Track>[])
        if (_selected.contains(track.id)) track.id,
    ];
    final progress = state.progress;

    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _selecting) _exitSelecting();
      },
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          key: const Key('library-custom-scroll'),
          controller: _scrollController,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(inset, 12, inset, 10),
                child: SizedBox(
                  height: titleH - 22,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      l10n.libraryTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: SearchWrapHeaderDelegate(
                extent: 22 + boxHeight,
                boxHeight: boxHeight,
                childBuilder: (context, stuck) => SizedBox(
                  height: boxHeight,
                  child: SearchBarShell(
                    key: librarySearchKey,
                    inSearchMode: false,
                    onTap: _openSearch,
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: inset),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (state.isScanning && progress != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 8),
                        child: Semantics(
                          liveRegion: true,
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  progress.totalCount == null
                                      ? l10n.scanProgress(progress.processedCount)
                                      : l10n.scanProgressWithTotal(
                                          progress.processedCount,
                                          progress.totalCount!,
                                        ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: colors.muted, fontSize: 12),
                                ),
                              ),
                              TextButton(
                                onPressed: () =>
                                    ref.read(libraryControllerProvider.notifier).cancel(),
                                child: Text(l10n.cancelScan),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (_selecting)
                      _multiSelectBar(context, l10n, selectedIds, items ?? const <Track>[]),
                  ],
                ),
              ),
            ),
            if (loading)
              SliverPadding(
                key: libraryLoadingKey,
                padding: EdgeInsets.symmetric(horizontal: inset),
                sliver: SliverList.builder(
                  itemCount: 6,
                  itemBuilder: (_, _) => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: BrowseSkeletonTile(),
                  ),
                ),
              )
            else if (tracksAsync.hasError)
              SliverFillRemaining(
                hasScrollBody: false,
                child: BrowseMessage(
                  icon: Icons.cloud_off_outlined,
                  message: l10n.libraryReadFailed,
                  actionLabel: l10n.retry,
                  onAction: () => ref.invalidate(pagedTracksProvider(_params)),
                ),
              )
            else if (items == null || items.isEmpty)
              SliverFillRemaining(hasScrollBody: false, child: _emptyLibrary(l10n))
            else
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: inset),
                sliver: SliverList.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final track = items[index];
                    final data = TrackTileData.fromTrack(track);
                    return TrackTile(
                      key: ValueKey('library-track-${track.id}'),
                      data: data,
                      isFavorite: favoriteIds.contains(track.id),
                      selecting: _selecting,
                      selected: _selected.contains(track.id),
                      onSelect: () => _toggleSelect(track.id),
                      onTap: () => _onTrackTap(track, items),
                      onMenu: _selecting
                          ? null
                          : () => showTrackActionsSheet(
                              context,
                              data: data,
                              params: _params,
                              onSelect: () => _toggleSelect(track.id),
                            ),
                    );
                  },
                ),
              ),
            SliverToBoxAdapter(
              child: SizedBox(height: 122 + MediaQuery.viewPaddingOf(context).bottom),
            ),
          ],
        ),
      ),
    );
  }

  Widget _multiSelectBar(
    BuildContext context,
    AppLocalizations l10n,
    List<String> selectedIds,
    List<Track> tracks,
  ) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Container(
      key: libraryMultiSelectBarKey,
      margin: const EdgeInsets.only(top: 6, bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.multiSelectTitle(selectedIds.length),
                    style: TextStyle(color: colors.text, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              TextButton(
                onPressed: () => setState(() {
                  _selected.addAll(tracks.map((t) => t.id));
                }),
                child: Text(l10n.selectAll),
              ),
              TextButton(onPressed: _exitSelecting, child: Text(l10n.exitMultiSelect)),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              OutlinedButton(
                onPressed: selectedIds.isEmpty ? null : () => _batchApplyGenres(selectedIds),
                child: Text(l10n.editGenres),
              ),
              OutlinedButton(
                onPressed: selectedIds.isEmpty
                    ? null
                    : () => _batchQueue(selectedIds, playNext: true),
                child: Text(l10n.playNextTrack),
              ),
              OutlinedButton(
                onPressed: selectedIds.isEmpty
                    ? null
                    : () => _batchQueue(selectedIds, playNext: false),
                child: Text(l10n.addToQueue),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _batchQueue(List<String> ids, {required bool playNext}) async {
    var done = 0, failed = 0;
    try {
      final engine = await ref.read(playbackEngineProvider.future);
      for (final id in ids) {
        try {
          if (playNext) {
            await engine.queueNext(id);
          } else {
            await engine.appendQueue(id);
          }
          done++;
        } catch (_) {
          failed++;
        }
      }
    } catch (_) {
      failed = ids.length;
    }
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    final message = failed == 0
        ? (playNext ? l10n.queueNextDone : l10n.addedToQueueFeedback(done))
        : l10n.batchPartialResult(done, failed);
    ref.read(messageToastProvider.notifier).show(message);
    if (failed > 0) {
      ref
          .read(importantAlertProvider.notifier)
          .show(
            ImportantAlertData(
              dedupKey: 'library-batch-queue',
              title: l10n.batchPartialFailedTitle,
              message: message,
            ),
          );
    }
    setState(() {
      _selecting = false;
      _selected.clear();
    });
  }

  Future<void> _batchApplyGenres(List<String> trackIds) async {
    final outcome = await showBatchGenreSheet(context, trackIds: trackIds);
    if (!mounted || outcome == null) return;
    final l10n = AppLocalizations.of(context)!;
    final msg = l10n.batchPartialResult(outcome.done, outcome.skipped);
    if (outcome.skipped == 0) {
      ref.read(messageToastProvider.notifier).show(msg);
    } else {
      ref
          .read(importantAlertProvider.notifier)
          .show(
            ImportantAlertData(
              dedupKey: 'library-batch-genres',
              title: l10n.batchPartialFailedTitle,
              message: msg,
            ),
          );
    }
    _exitSelecting();
  }

  void _exitSelecting() {
    setState(() {
      _selecting = false;
      _selected.clear();
    });
  }

  void _toggleSelect(String trackId) {
    setState(() {
      if (!_selecting) {
        _selecting = true;
        _selected
          ..clear()
          ..add(trackId);
        return;
      }
      if (!_selected.remove(trackId)) _selected.add(trackId);
      if (_selected.isEmpty) _selecting = false;
    });
  }

  void _onTrackTap(Track track, List<Track> tracks) {
    if (track.availability == 'revoked') {
      final l10n = AppLocalizations.of(context)!;
      ref
          .read(importantAlertProvider.notifier)
          .show(
            ImportantAlertData(
              dedupKey: 'track-unavailable',
              title: browseAvailabilityLabel(l10n, track.availability),
            ),
          );
      return;
    }
    launchPlaybackFromTracks(context, tracks: tracks, trackId: track.id, reason: 'library');
    context.push('${browseBranchPrefix(context)}/player');
  }

  Widget _emptyLibrary(AppLocalizations l10n) {
    final controller = ref.read(libraryControllerProvider.notifier);
    return BrowseMessage(
      icon: Icons.library_music_outlined,
      message: l10n.emptyLibrary,
      actionLabel: l10n.rescan,
      onAction: controller.scanAll,
      secondaryLabel: l10n.manualPickFiles,
      onSecondary: controller.importFiles,
    );
  }

  Future<void> _showFailures({required List<ScanFailure> failures, required String prefix}) {
    final l10n = AppLocalizations.of(context)!;
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.65),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 6, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.failureDetailsTitle,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: const Icon(Icons.close),
                      tooltip: l10n.close,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: failures.length,
                  itemBuilder: (context, index) => ListTile(
                    title: Text(failures[index].reason),
                    subtitle: Text(failures[index].uri),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        context.go('$prefix/sources');
                      },
                      child: Text(l10n.trackViewSources),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        ref.read(libraryControllerProvider.notifier).retryFailures();
                      },
                      child: Text(l10n.retryFailures),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  bool _scrollHooked = false;
  void _setupScrollListener() {
    if (_scrollHooked) return;
    _scrollHooked = true;
    _scrollController.addListener(() {
      if (!_scrollController.hasClients || _exhausted || _loadMorePending) return;
      final pos = _scrollController.position;
      if (pos.pixels < pos.maxScrollExtent - 300) return;
      _loadMorePending = true;
      final items = ref.read(pagedTracksProvider(_params)).value;
      if (items == null || items.isEmpty) {
        _loadMorePending = false;
        return;
      }
      final before = items.length;
      ref.read(pagedTracksProvider(_params).notifier).loadMore().whenComplete(() {
        _loadMorePending = false;
        if (!mounted) return;
        final after = ref.read(pagedTracksProvider(_params)).value?.length ?? before;
        if (after <= before) _exhausted = true;
      });
    });
  }
}

/// Result of a batch classification: how many tracks changed and how many were
/// left alone (already matching, or failed to save).
class BatchGenreOutcome {
  const BatchGenreOutcome({required this.done, required this.skipped});

  final int done;
  final int skipped;
}

/// Batch manual classification. Tracks whose effective categories already
/// match the chosen set are skipped without a write (ClassificationService is
/// the single writer).
Future<BatchGenreOutcome?> showBatchGenreSheet(
  BuildContext context, {
  required List<String> trackIds,
}) {
  return showModalBottomSheet<BatchGenreOutcome>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _BatchGenreSheet(trackIds: trackIds),
  );
}

class _BatchGenreSheet extends ConsumerStatefulWidget {
  const _BatchGenreSheet({required this.trackIds});

  final List<String> trackIds;

  @override
  ConsumerState<_BatchGenreSheet> createState() => _BatchGenreSheetState();
}

class _BatchGenreSheetState extends ConsumerState<_BatchGenreSheet> {
  late final Future<List<Set<String>>> _current;
  Map<String, bool?>? _choice;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _current = _load();
  }

  Future<List<Set<String>>> _load() async {
    final service = ref.read(classificationServiceProvider);
    final result = <Set<String>>[];
    for (final trackId in widget.trackIds) {
      result.add(await service.effectiveGenreIds(trackId));
    }
    return result;
  }

  Map<String, bool?> _choices(List<Set<String>> current) {
    final existing = _choice;
    if (existing != null) return existing;
    final map = <String, bool?>{};
    for (final preset in presetGenres) {
      final count = current.where((ids) => ids.contains(preset.id)).length;
      map[preset.id] = count == 0 ? false : (count == current.length ? true : null);
    }
    final unclassified = current.where((ids) => ids.contains(unclassifiedGenreId)).length;
    map[unclassifiedGenreId] = unclassified == 0
        ? false
        : (unclassified == current.length ? true : null);
    _choice = map;
    return map;
  }

  void _toggle(String genreId) {
    setState(() {
      final map = _choice!;
      final next = map[genreId] != true;
      if (genreId == unclassifiedGenreId) {
        map[unclassifiedGenreId] = next;
        if (next) {
          for (final preset in presetGenres) {
            map[preset.id] = false;
          }
        }
        return;
      }
      map[genreId] = next;
      if (next) map[unclassifiedGenreId] = false;
    });
  }

  Future<void> _save(List<Set<String>> current) async {
    if (_saving) return;
    setState(() => _saving = true);
    final service = ref.read(classificationServiceProvider);
    final presetIds = presetGenres.map((preset) => preset.id).toSet();
    final choice = _choice ?? const <String, bool?>{};
    final unclassified = choice[unclassifiedGenreId];
    var done = 0;
    var skipped = 0;
    for (var i = 0; i < widget.trackIds.length; i++) {
      final base = current[i];
      final desired = <String>{};
      if (unclassified == true) {
        desired.add(unclassifiedGenreId);
      } else {
        for (final preset in presetGenres) {
          final value = choice[preset.id];
          if (value == true || (value == null && base.contains(preset.id))) {
            desired.add(preset.id);
          }
        }
        for (final id in base) {
          if (!presetIds.contains(id) && id != unclassifiedGenreId) desired.add(id);
        }
        if (unclassified == null && base.contains(unclassifiedGenreId)) {
          desired.add(unclassifiedGenreId);
        }
      }
      if (desired.length == base.length && desired.containsAll(base)) {
        skipped += 1;
        continue;
      }
      try {
        final result = await service.saveGenreOverrides(widget.trackIds[i], desired);
        if (result.changed) {
          done += 1;
        } else {
          skipped += 1;
        }
      } catch (_) {
        skipped += 1;
      }
    }
    if (!mounted) return;
    Navigator.of(context).pop(BatchGenreOutcome(done: done, skipped: skipped));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: FutureBuilder<List<Set<String>>>(
          future: _current,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.libraryReadFailed, textAlign: TextAlign.center),
              );
            }
            final current = snapshot.data;
            if (current == null) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final choice = _choices(current);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.batchApplyGenres,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                        tooltip: l10n.close,
                        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 4),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      l10n.multiSelectTitle(widget.trackIds.length),
                      style: TextStyle(color: colors.muted, fontSize: 12),
                    ),
                  ),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final preset in presetGenres)
                        CheckboxListTile(
                          key: ValueKey('batch-genre-${preset.id}'),
                          tristate: true,
                          value: choice[preset.id],
                          title: Text(preset.name),
                          onChanged: (_) => _toggle(preset.id),
                        ),
                      CheckboxListTile(
                        key: const ValueKey('batch-genre-unclassified'),
                        tristate: true,
                        value: choice[unclassifiedGenreId],
                        title: Text(l10n.unknownGenre),
                        onChanged: (_) => _toggle(unclassifiedGenreId),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 0),
                  child: Text(
                    l10n.genresUnclassifiedNote,
                    style: TextStyle(color: colors.muted, fontSize: 12),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: _saving ? null : () => Navigator.of(context).pop(),
                        child: Text(l10n.cancel),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: _saving ? null : () => _save(current),
                        child: Text(l10n.confirm),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
