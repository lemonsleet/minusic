import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/sources_repository.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';
import 'package:minusic/shared/widgets/playlist_picker_sheet.dart';
import 'package:minusic/shared/widgets/sort_sheet.dart';
import 'package:minusic/shared/widgets/track_actions_sheet.dart';
import 'package:minusic/shared/widgets/track_tile.dart';
import 'package:minusic/shared/widgets/app_list_row.dart';
import 'package:minusic/shared/widgets/app_dialog.dart';

const librarySearchKey = Key('library-search');
const libraryArtistsKey = Key('library-artists');
const librarySortKey = Key('library-sort');
const librarySourcesLinkKey = Key('library-sources-link');
const libraryMultiSelectBarKey = Key('library-multiselect-bar');
const libraryNoticeKey = Key('library-notice');
const libraryLoadingKey = Key('library-loading');

/// Task 5 pages are registered under both /library and /mine. Every in-page
/// jump keeps the branch prefix so the fixed three-slot shell stays in place.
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

String browseSortLabel(AppLocalizations l10n, TrackSort sort) => switch (sort) {
  TrackSort.title => l10n.sortByTitle,
  TrackSort.artist => l10n.sortByArtist,
  TrackSort.duration => l10n.sortByDuration,
  TrackSort.recentlyAdded => l10n.sortByRecentlyAdded,
};

String browseAvailabilityLabel(AppLocalizations l10n, String availability) =>
    switch (availability) {
      'offline' => l10n.availabilityOffline,
      'revoked' => l10n.availabilityRevoked,
      'removed' => l10n.availabilityRemoved,
      'pending' => l10n.availabilityPending,
      _ => l10n.availabilityAvailable,
    };

/// 48dp icon action with a tooltip: every header affordance is named for
/// TalkBack and keeps the minimum touch target (AGENTS.md 5).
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
          Icon(icon, size: 40, color: colors.muted),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.text),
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

/// The library filter lives in a provider so leaving the page (player, search,
/// a detail page) and coming back restores the same chips and sort (PAGES.md 1).

/// Shared SliverPersistentHeader delegate for the pinned search box
/// (DESIGN.md §6: opaque background, 1dp line once stuck).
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
    final bottomPad = 12.0 - (stuck ? 1.0 : 0.0);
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

class LibraryFilterController extends Notifier<TrackListParams> {
  @override
  TrackListParams build() => const TrackListParams();

  void setSort(TrackSort sort) {
    state = TrackListParams(sort: sort);
  }
}

final libraryFilterProvider = NotifierProvider<LibraryFilterController, TrackListParams>(
  LibraryFilterController.new,
);

class LibraryPage extends ConsumerStatefulWidget {
  const LibraryPage({super.key});

  @override
  ConsumerState<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends ConsumerState<LibraryPage> {
  final Set<String> _selected = <String>{};
  final ScrollController _scrollController = ScrollController();
  bool _selecting = false;
  bool _loadMorePending = false;
  TrackListParams? _exhaustedFor;
  String? _noticeText;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final prefix = browseBranchPrefix(context);
    final state = ref.watch(libraryControllerProvider);
    final filter = ref.watch(libraryFilterProvider);
    final tracksAsync = ref.watch(pagedTracksProvider(filter));
    final favoriteIds = ref.watch(favoriteIdsProvider).value ?? const <String>{};
    final sourceRevoked =
        ref.watch(sourcesProvider).value?.any((source) => source.status == 'revoked') ?? false;

    ref.listen<TrackListParams>(libraryFilterProvider, (previous, next) {
      if (previous == next) return;
      _loadMorePending = false;
      _exhaustedFor = null;
      if (_selecting || _selected.isNotEmpty) {
        setState(() {
          _selecting = false;
          _selected.clear();
        });
      }
      if (_scrollController.hasClients) _scrollController.jumpTo(0);
    });

    final items = tracksAsync.value;
    final loading = items == null && !tracksAsync.hasError;
    final selectedIds = <String>[
      for (final track in items ?? const <Track>[])
        if (_selected.contains(track.id)) track.id,
    ];
    final progress = state.progress;

    final header = <Widget>[
      _titleRow(context, l10n, prefix),
      SizedBox(
        height: 48,
        child: state.isScanning && progress != null
            ? Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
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
                        onPressed: () => ref.read(libraryControllerProvider.notifier).cancel(),
                        child: Text(l10n.cancelScan),
                      ),
                    ],
                  ),
                ),
              )
            : const SizedBox.shrink(),
      ),
      if (progress != null && progress.failures.isNotEmpty) ...[
        Semantics(
          liveRegion: true,
          child: AppListRow(
            leading: const Icon(Icons.error_outline),
            title: Text(l10n.partialFailureSummary(progress.failures.length)),
            trailing: TextButton(
              onPressed: () => _showFailures(context, progress.failures, prefix),
              child: Text(l10n.viewDetails),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: librarySourcesLinkKey,
              onPressed: () => context.go('$prefix/sources'),
              icon: const Icon(Icons.link, size: 18),
              label: Text(l10n.trackViewSources),
            ),
          ),
        ),
      ],
      if (state.error != null)
        AppListRow(
          leading: const Icon(Icons.error_outline),
          title: Text(l10n.scanFailed),
          subtitle: Text(state.error!),
          trailing: TextButton(
            onPressed: () => ref.read(libraryControllerProvider.notifier).scanAll(),
            child: Text(l10n.retry),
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
            onDismiss: () => setState(() => _noticeText = null),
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
      _sortRow(context, l10n, filter),
      if (_selecting) _multiSelectBar(context, l10n, selectedIds),
      if (loading)
        Padding(
          key: libraryLoadingKey,
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
          child: Semantics(
            liveRegion: true,
            child: Text('正在加载曲库…', style: TextStyle(color: colors.muted, fontSize: 12)),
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
        child: Padding(
          padding: EdgeInsets.only(bottom: 122 + MediaQuery.viewPaddingOf(context).bottom),
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: ListView.builder(
              controller: _scrollController,
              padding: EdgeInsets.zero,
              itemCount: header.length + contentCount,
              itemBuilder: (context, index) {
                if (index < header.length) return header[index];
                final itemIndex = index - header.length;
                if (items != null) {
                  if (items.isEmpty) {
                    return _emptyLibrary(l10n);
                  }
                  return _trackTile(items[itemIndex], filter, favoriteIds, items);
                }
                if (tracksAsync.hasError) return _readError(l10n, filter);
                return const BrowseSkeletonTile();
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _titleRow(BuildContext context, AppLocalizations l10n, String prefix) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.allSongs,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          BrowseIconButton(
            key: librarySearchKey,
            icon: Icons.search,
            tooltip: l10n.searchTitle,
            // Pass the current scroll offset so the pinned search box
            // keeps its viewport Y when the search page opens.
            onPressed: () => context.push(
              '$prefix/search',
              extra: _scrollController.hasClients ? _scrollController.offset : 0.0,
            ),
          ),
          BrowseIconButton(
            key: libraryArtistsKey,
            icon: Icons.person_outline,
            tooltip: l10n.artistsTitle,
            onPressed: () => context.go('$prefix/artists'),
          ),
        ],
      ),
    );
  }

  Widget _sortRow(BuildContext context, AppLocalizations l10n, TrackListParams filter) {
    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: TextButton.icon(
          key: librarySortKey,
          onPressed: () => _pickSort(filter),
          icon: const Icon(Icons.sort, size: 18),
          label: Text(browseSortLabel(l10n, filter.sort)),
        ),
      ),
    );
  }

  Future<void> _pickSort(TrackListParams filter) async {
    final selected = await showSortSheet(context, current: filter.sort);
    if (selected == null || !mounted) return;
    ref.read(libraryFilterProvider.notifier).setSort(selected);
  }

  Widget _multiSelectBar(BuildContext context, AppLocalizations l10n, List<String> selectedIds) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Container(
      key: libraryMultiSelectBarKey,
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 8),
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
                  child: Text(l10n.multiSelectTitle(selectedIds.length)),
                ),
              ),
              TextButton(
                onPressed: () => setState(() {
                  final tracks = ref
                      .read(pagedTracksProvider(ref.read(libraryFilterProvider)))
                      .value;
                  if (tracks != null) {
                    _selected.addAll(tracks.map((track) => track.id));
                  }
                }),
                child: Text(l10n.selectAll),
              ),
              IconButton(
                onPressed: _exitSelecting,
                icon: const Icon(Icons.close),
                tooltip: l10n.exitMultiSelect,
                style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              FilledButton.tonal(
                onPressed: selectedIds.isEmpty
                    ? null
                    : () => showPlaylistPicker(context, trackIds: selectedIds),
                child: Text(l10n.batchAddToPlaylist),
              ),
            ],
          ),
        ],
      ),
    );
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

  Widget _trackTile(
    Track track,
    TrackListParams params,
    Set<String> favoriteIds,
    List<Track> tracks,
  ) {
    final data = TrackTileData.fromTrack(track);
    return TrackTile(
      key: ValueKey('library-track-${track.id}'),
      data: data,
      isFavorite: favoriteIds.contains(track.id),
      selecting: _selecting,
      selected: _selected.contains(track.id),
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
      icon: Icons.library_music_outlined,
      message: l10n.emptyLibrary,
      actionLabel: l10n.rescan,
      onAction: controller.scanAll,
      secondaryLabel: l10n.manualPickFiles,
      onSecondary: controller.importFiles,
    );
  }

  Widget _readError(AppLocalizations l10n, TrackListParams filter) {
    return BrowseMessage(
      icon: Icons.cloud_off_outlined,
      message: l10n.libraryReadFailed,
      actionLabel: l10n.retry,
      onAction: () => ref.invalidate(pagedTracksProvider(filter)),
    );
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.extentAfter >= 300) return false;
    if (_loadMorePending) return false;
    final params = ref.read(libraryFilterProvider);
    if (_exhaustedFor == params) return false;
    final items = ref.read(pagedTracksProvider(params)).value;
    if (items == null || items.isEmpty) return false;
    final before = items.length;
    _loadMorePending = true;
    unawaited(
      ref.read(pagedTracksProvider(params).notifier).loadMore().whenComplete(() {
        _loadMorePending = false;
        if (!mounted) return;
        final after = ref.read(pagedTracksProvider(params)).value?.length ?? before;
        if (after <= before) _exhaustedFor = params;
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
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                context.go('$prefix/sources');
              },
              child: Text(l10n.trackViewSources),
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
