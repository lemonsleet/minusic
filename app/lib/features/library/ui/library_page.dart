import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/sources_repository.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/immersive_detail_scaffold.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/shared/widgets/app_dialog.dart';
import 'package:minusic/shared/widgets/app_list_row.dart';
import 'package:minusic/shared/widgets/bottom_clearance.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';
import 'package:minusic/shared/widgets/playlist_picker_sheet.dart';
import 'package:minusic/shared/widgets/search_bar_shell.dart';
import 'package:minusic/shared/widgets/track_actions_sheet.dart';
import 'package:minusic/shared/widgets/track_tile.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/haptics.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/large_title.dart';

const librarySearchKey = Key('library-search');
const libraryArtistsKey = Key('library-artists');
const librarySortKey = Key('library-sort');
const librarySourcesLinkKey = Key('library-sources-link');
const libraryMultiSelectBarKey = Key('library-multiselect-bar');
const libraryNoticeKey = Key('library-notice');
const libraryLoadingKey = Key('library-loading');
const librarySearchEntryKey = Key('library-search-entry');
const libraryAppNameKey = Key('library-app-name');
const librarySettingsKey = Key('library-settings-entry');

/// Task 5 pages are registered under both /library and /mine. Every in-page
/// jump keeps the branch prefix so the fixed shell stays in place.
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

/// 48dp borderless Lucide icon action with tooltip and TalkBack label.
class BrowseIconButton extends StatelessWidget {
  const BrowseIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final MinusicIconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return UiIconButton(
      onPressed: onPressed,
      icon: icon,
      iconSize: 20,
      plain: true,
      semanticLabel: tooltip,
      tooltip: tooltip,
    );
  }
}

/// Concrete empty / error copy with the next step attached. Never a generic
/// "出错了": every state says what happened and what the user can do.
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

  final MinusicIconData icon;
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
          MinusicIcon(icon, size: 40, color: colors.muted),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.text),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 16),
            UiButton(label: actionLabel!, onPressed: onAction),
          ],
          if (secondaryLabel != null)
            UiButton(label: secondaryLabel!, variant: UiButtonVariant.text, onPressed: onSecondary),
        ],
      ),
    );
  }
}

/// Loading skeleton with the same height and rhythm as [TrackTile].
class BrowseSkeletonTile extends StatelessWidget {
  const BrowseSkeletonTile({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    Widget bar(double width) => Container(
      width: width,
      height: 12,
      decoration: BoxDecoration(color: colors.line, borderRadius: BorderRadius.circular(4)),
    );
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: colors.line, borderRadius: BorderRadius.circular(8)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [bar(140), const SizedBox(height: 10), bar(90)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared SliverPersistentHeader delegate for the pinned search box
/// (DESIGN.md §6: opaque background, 1dp line once stuck, zero height change
/// when stuck so content never jumps by 1px).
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
    final stuck = overlapsContent || shrinkOffset > 0.5;
    final colors = Theme.of(context).extension<AppColors>()!;
    final inset = browseHorizontalInset(context);
    return ColoredBox(
      color: colors.background,
      child: Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.fromLTRB(inset, 10, inset, 12),
              child: SizedBox(height: boxHeight, child: childBuilder(context, stuck)),
            ),
          ),
          if (stuck)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(height: 1, color: colors.line),
            ),
        ],
      ),
    );
  }
}

/// Combined pinned library header: the brand title row cross-fades from the
/// large title into a compact navigation title while scrolling, with the
/// full-width search box pinned directly below it.
class LibraryHeaderDelegate extends SliverPersistentHeaderDelegate {
  LibraryHeaderDelegate({
    required this.titleExtent,
    required this.searchExtent,
    required this.boxHeight,
    required this.titleBuilder,
    required this.navTitleBuilder,
    required this.searchBuilder,
  });

  final double titleExtent;
  final double searchExtent;
  final double boxHeight;
  final WidgetBuilder titleBuilder;
  final WidgetBuilder navTitleBuilder;
  final Widget Function(BuildContext context, bool stuck) searchBuilder;

  @override
  double get minExtent => titleExtent + searchExtent;

  @override
  double get maxExtent => titleExtent + searchExtent;

  @override
  bool shouldRebuild(covariant LibraryHeaderDelegate oldDelegate) => true;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final stuck = overlapsContent || shrinkOffset > 0.5;
    final colors = Theme.of(context).extension<AppColors>()!;
    final inset = browseHorizontalInset(context);
    return ColoredBox(
      color: colors.background,
      child: Column(
        children: [
          SizedBox(
            height: titleExtent,
            child: Stack(
              children: [
                Positioned.fill(child: titleBuilder(context)),
                Positioned.fill(child: navTitleBuilder(context)),
              ],
            ),
          ),
          SizedBox(
            height: searchExtent,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(inset, 10, inset, 12),
                    child: SizedBox(height: boxHeight, child: searchBuilder(context, stuck)),
                  ),
                ),
                if (stuck)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(height: 1, color: colors.line),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Library home (DESIGN.md §6 / PAGES PAGE-LIBRARY):
/// - large title「所有音乐」scrolls away (no route tag, no right-side mini icons);
/// - full-width 52dp search box entry pinned below title, 1dp line when stuck;
/// - no sort / filter chips or sort row (default title order only);
/// - transient notices are dismissible/auto-closing and never pile into a
///   permanent header block;
/// - multi-select hides tabbar/mini disc and shows the floating bottom capsule.
class LibraryPage extends ConsumerStatefulWidget {
  const LibraryPage({super.key});

  @override
  ConsumerState<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends ConsumerState<LibraryPage> {
  final Set<String> _selected = <String>{};
  final ScrollController _scrollController = ScrollController();
  bool _selecting = false;
  bool _batchBusy = false;
  bool _navHidden = false;
  bool _loadMorePending = false;
  String? _exhaustedFor;
  String? _noticeText;
  late final ImmersiveNavVisibility _navVisibility = ref.read(immersiveNavHiddenProvider);

  @override
  void dispose() {
    if (_navHidden) {
      _navHidden = false;
      final visibility = _navVisibility;
      WidgetsBinding.instance.addPostFrameCallback((_) => visibility.release());
    }
    _scrollController.dispose();
    super.dispose();
  }

  void _setNavHidden(bool hidden) {
    if (_navHidden == hidden) return;
    _navHidden = hidden;
    if (hidden) {
      _navVisibility.acquire();
    } else {
      _navVisibility.release();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final prefix = browseBranchPrefix(context);
    final state = ref.watch(libraryControllerProvider);
    // Fixed default order (title): sort feature removed by contract.
    const filter = TrackListParams(sort: TrackSort.title);
    final tracksAsync = ref.watch(pagedTracksProvider(filter));
    final sourceRevoked =
        ref.watch(sourcesProvider).value?.any((source) => source.status == 'revoked') ?? false;

    final items = tracksAsync.value;
    final loading = items == null && !tracksAsync.hasError;
    final selectedIds = <String>[
      for (final track in items ?? const <Track>[])
        if (_selected.contains(track.id)) track.id,
    ];
    final progress = state.progress;
    final largeText = MediaQuery.textScalerOf(context).scale(15) >= 26;
    final boxHeight = largeText ? 76.0 : 52.0;
    final bottomInset = _selecting
        ? 196 + MediaQuery.viewPaddingOf(context).bottom
        : bottomContentInset(context, discVisible: true);

    final headerExtras = <Widget>[
      if (state.isScanning && progress != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Semantics(
            liveRegion: true,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    progress.totalCount == null
                        ? l10n.scanProgress(progress.processedCount)
                        : l10n.scanProgressWithTotal(progress.processedCount, progress.totalCount!),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: colors.muted, fontSize: 12),
                  ),
                ),
                UiButton(
                  label: l10n.cancelScan,
                  variant: UiButtonVariant.text,
                  minHeight: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  onPressed: () => ref.read(libraryControllerProvider.notifier).cancel(),
                ),
              ],
            ),
          ),
        ),
      if (progress != null && progress.failures.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
          child: Semantics(
            liveRegion: true,
            child: Row(
              children: [
                MinusicIcon(MinusicIcons.circleAlert, size: 18, color: colors.muted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.partialFailureSummary(progress.failures.length),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: colors.muted, fontSize: 12),
                  ),
                ),
                UiButton(
                  label: l10n.viewDetails,
                  variant: UiButtonVariant.text,
                  minHeight: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  onPressed: () => _showFailures(context, progress.failures, prefix),
                ),
              ],
            ),
          ),
        ),
      if (state.error != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: InlineFeedbackBanner(
            text: l10n.scanFailed,
            actionLabel: l10n.retry,
            onAction: () => ref.read(libraryControllerProvider.notifier).scanAll(),
          ),
        ),
      if (_noticeText != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: InlineFeedbackBanner(
            key: libraryNoticeKey,
            text: _noticeText!,
            tone: UndoTone.warning,
            actionLabel: l10n.trackViewSources,
            onAction: () => context.go('$prefix/sources'),
            onDismiss: () {
              if (mounted) setState(() => _noticeText = null);
            },
          ),
        )
      else if (sourceRevoked)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: InlineFeedbackBanner(
            key: libraryNoticeKey,
            text: l10n.availabilityRevoked,
            tone: UndoTone.warning,
            actionLabel: l10n.trackViewSources,
            onAction: () => context.go('$prefix/sources'),
          ),
        ),
      if (loading)
        Padding(
          key: libraryLoadingKey,
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
          child: Semantics(
            liveRegion: true,
            child: Text(l10n.loadingLibrary, style: TextStyle(color: colors.muted, fontSize: 12)),
          ),
        ),
    ];

    final int contentCount;
    if (items != null) {
      contentCount = items.isEmpty ? 1 : items.length;
    } else {
      contentCount = tracksAsync.hasError ? 1 : 6;
    }

    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _selecting) _exitSelecting();
      },
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: LargeTitleScrollHost(
                child: CustomScrollView(
                  controller: _scrollController,
                  slivers: [
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: LibraryHeaderDelegate(
                        titleExtent: ((MediaQuery.textScalerOf(context).scale(26) * 1.3) + 8)
                            .clamp(56.0, 140.0)
                            .toDouble(),
                        searchExtent: boxHeight + 22,
                        boxHeight: boxHeight,
                        titleBuilder: (context) => Padding(
                          padding: const EdgeInsets.fromLTRB(18, 8, 8, 0),
                          child: Row(
                            children: [
                              Expanded(
                                child: LargeTitleTransform(
                                  child: Text(
                                    'Minusic',
                                    key: libraryAppNameKey,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: colors.text,
                                      fontSize: 26,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.3,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                              ),
                              UiIconButton(
                                key: librarySettingsKey,
                                icon: MinusicIcons.settings,
                                iconSize: 22,
                                plain: true,
                                semanticLabel: l10n.settingsTitle,
                                tooltip: l10n.settingsTitle,
                                onPressed: () => context.push('$prefix/settings'),
                              ),
                            ],
                          ),
                        ),
                        navTitleBuilder: (context) => LargeTitleNavTitle(
                          title: 'Minusic',
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.fromLTRB(18, 0, 56, 0),
                          style: TextStyle(
                            color: colors.text,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        searchBuilder: (context, stuck) => SearchBarShell(
                          key: librarySearchKey,
                          inSearchMode: false,
                          onTap: () => context.push(
                            '$prefix/search',
                            extra: _scrollController.hasClients ? _scrollController.offset : 0.0,
                          ),
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Wrap pinned search target key on an offstage-friendly
                          // transparent proxy is unnecessary: SearchBarShell is
                          // keyed by librarySearchKey below for legacy taps.
                          if (headerExtras.isNotEmpty) ...headerExtras,
                        ],
                      ),
                    ),
                    SliverList.builder(
                      itemCount: contentCount,
                      itemBuilder: (context, itemIndex) {
                        if (items != null) {
                          if (items.isEmpty) return _emptyLibrary(l10n);
                          return _trackTile(items[itemIndex], filter, items);
                        }
                        if (tracksAsync.hasError) return _readError(l10n);
                        return const BrowseSkeletonTile();
                      },
                    ),
                    SliverToBoxAdapter(child: SizedBox(height: bottomInset)),
                  ],
                ),
              ),
            ),
            if (_selecting)
              Positioned(
                left: 16,
                right: 16,
                bottom: 14 + MediaQuery.viewPaddingOf(context).bottom,
                child: _multiSelectFloatingPanel(context, l10n, selectedIds),
              ),
          ],
        ),
      ),
    );
  }

  Widget _multiSelectFloatingPanel(
    BuildContext context,
    AppLocalizations l10n,
    List<String> selectedIds,
  ) {
    final canAct = selectedIds.isNotEmpty && !_batchBusy;
    return Material(
      key: libraryMultiSelectBarKey,
      color: const Color(0xFF1E262C),
      borderRadius: BorderRadius.circular(24),
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.25),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      l10n.multiSelectTitle(selectedIds.length),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                UiIconButton(
                  icon: MinusicIcons.close,
                  plain: true,
                  iconSize: 20,
                  semanticLabel: l10n.exitMultiSelect,
                  onPressed: _exitSelecting,
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: _MultiActionButton(
                    icon: MinusicIcons.queuePlay,
                    label: l10n.playNextTrack,
                    onTap: canAct ? () => _batchQueueAction(selectedIds, next: true) : null,
                  ),
                ),
                Expanded(
                  child: _MultiActionButton(
                    icon: MinusicIcons.listPlus,
                    label: l10n.batchAddQueue,
                    onTap: canAct ? () => _batchQueueAction(selectedIds, next: false) : null,
                  ),
                ),
                Expanded(
                  child: _MultiActionButton(
                    icon: MinusicIcons.listCheck,
                    label: l10n.addToPlaylist,
                    onTap: canAct
                        ? () async {
                            final ok = await showPlaylistPicker(context, trackIds: selectedIds);
                            if (!mounted || ok != true) return;
                            _exitSelecting();
                          }
                        : null,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _batchQueueAction(List<String> ids, {required bool next}) async {
    if (ids.isEmpty || _batchBusy) return;
    setState(() => _batchBusy = true);
    var done = 0;
    var skipped = 0;
    try {
      final engine = await ref.read(playbackEngineProvider.future);
      for (final id in ids) {
        try {
          if (next) {
            await engine.queueNext(id);
          } else {
            await engine.appendQueue(id);
          }
          done++;
        } catch (_) {
          skipped++;
        }
      }
    } catch (_) {
      skipped = ids.length - done;
    }
    if (!mounted) return;
    setState(() => _batchBusy = false);
    if (done > 0) _exitSelecting();
    final l10n = AppLocalizations.of(context)!;
    ref
        .read(undoControllerProvider.notifier)
        .pushMessage(
          skipped == 0
              ? (next ? l10n.queueNextDone : l10n.queueAppendDone)
              : l10n.batchPartialResult(done, skipped),
          tone: skipped == 0 ? UndoTone.success : UndoTone.warning,
        );
  }

  void _exitSelecting() {
    _setNavHidden(false);
    if (mounted) {
      setState(() {
        _selecting = false;
        _selected.clear();
      });
    }
  }

  void _toggleSelect(String trackId) {
    if (!_selecting) AppHaptics.mediumImpact();
    final nextSelecting = !_selecting ? true : _selected.length > 1 || !_selected.contains(trackId);
    _setNavHidden(nextSelecting);
    setState(() {
      if (!_selecting) {
        _selecting = true;
        _selected
          ..clear()
          ..add(trackId);
        return;
      }
      if (!_selected.remove(trackId)) _selected.add(trackId);
      if (_selected.isEmpty) {
        _selecting = false;
        _setNavHidden(false);
      }
    });
  }

  void _onTrackTap(Track track, TrackListParams params, List<Track> tracks) {
    if (track.availability == 'revoked' || track.availability == 'removed') {
      final l10n = AppLocalizations.of(context)!;
      setState(() {
        _noticeText = browseAvailabilityLabel(l10n, track.availability);
      });
      return;
    }
    unawaited(
      launchPlayback(context, trackId: track.id, params: params, tracks: tracks, reason: 'library'),
    );
  }

  Widget _trackTile(Track track, TrackListParams params, List<Track> tracks) {
    final data = TrackTileData.fromTrack(track);
    return TrackTile(
      key: ValueKey('library-track-${track.id}'),
      data: data,
      selecting: _selecting,
      selected: _selected.contains(track.id),
      isCurrent: ref.watch(playbackEngineProvider).value?.currentTrack?.id == track.id,
      isPlaying: ref.watch(playbackEngineProvider).value?.snapshot.status == PlaybackStatus.playing,
      onSelect: () => _toggleSelect(track.id),
      onTap: () => _onTrackTap(track, params, tracks),
      onMenu: _selecting
          ? null
          : () => showTrackActionsSheet(
              context,
              data: data,
              params: params,
              onSelect: () => _toggleSelect(track.id),
            ),
    );
  }

  Widget _emptyLibrary(AppLocalizations l10n) {
    final controller = ref.read(libraryControllerProvider.notifier);
    return BrowseMessage(
      icon: MinusicIcons.music,
      message: l10n.emptyLibrary,
      actionLabel: l10n.rescan,
      onAction: controller.scanAll,
      secondaryLabel: l10n.manualPickFiles,
      onSecondary: controller.importFiles,
    );
  }

  Widget _readError(AppLocalizations l10n) {
    return BrowseMessage(
      icon: MinusicIcons.circleAlert,
      message: l10n.libraryReadFailed,
      actionLabel: l10n.retry,
      onAction: () =>
          ref.invalidate(pagedTracksProvider(const TrackListParams(sort: TrackSort.title))),
    );
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.extentAfter >= 300) return false;
    if (_loadMorePending) return false;
    const params = TrackListParams(sort: TrackSort.title);
    final filterKey = params.toString();
    if (_exhaustedFor == filterKey) return false;
    final items = ref.read(pagedTracksProvider(params)).value;
    if (items == null || items.isEmpty) return false;
    final before = items.length;
    _loadMorePending = true;
    unawaited(
      ref.read(pagedTracksProvider(params).notifier).loadMore().whenComplete(() {
        _loadMorePending = false;
        if (!mounted) return;
        final after = ref.read(pagedTracksProvider(params)).value?.length ?? before;
        if (after <= before) _exhaustedFor = filterKey;
      }),
    );
    return false;
  }

  Future<void> _showFailures(BuildContext context, List<ScanFailure> failures, String prefix) {
    final l10n = AppLocalizations.of(context)!;
    return showAppDialog<void>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: l10n.failureDetailsTitle,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: failures.length,
                itemBuilder: (context, index) => AppListRow(
                  dense: true,
                  title: Text(failures[index].reason),
                  subtitle: Text(failures[index].uri, maxLines: 2, overflow: TextOverflow.ellipsis),
                ),
              ),
            ),
            UiButton(
              label: l10n.trackViewSources,
              variant: UiButtonVariant.text,
              onPressed: () {
                Navigator.of(dialogContext).pop();
                context.go('$prefix/sources');
              },
            ),
          ],
        ),
        actions: [
          AppDialogAction(
            label: l10n.close,
            autofocus: true,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          AppDialogAction(
            label: l10n.retryFailures,
            primary: true,
            onPressed: () {
              Navigator.of(dialogContext).pop();
              ref.read(libraryControllerProvider.notifier).retryFailures();
            },
          ),
        ],
      ),
    );
  }
}

class _MultiActionButton extends StatelessWidget {
  const _MultiActionButton({required this.icon, required this.label, this.onTap});

  final MinusicIconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return UiPressable(
      onTap: onTap,
      semanticLabel: label,
      builder: (context, pressed) => Opacity(
        opacity: onTap == null ? 0.4 : 1,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          decoration: BoxDecoration(
            color: pressed ? Colors.white.withValues(alpha: 0.08) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              MinusicIcon(icon, size: 18, color: Colors.white),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
