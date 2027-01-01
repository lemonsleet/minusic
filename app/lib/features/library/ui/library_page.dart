import 'dart:async';
import 'dart:io';
import 'dart:ui' show ImageFilter;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/sources_repository.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/immersive_detail_scaffold.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/library/ui/removal_dialog.dart';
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
import 'package:minusic/ui/tokens.dart';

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
      oldDelegate.extent != extent ||
      oldDelegate.boxHeight != boxHeight ||
      oldDelegate.childBuilder != childBuilder;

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

/// Library home (V5): translucent top search entry that scrolls with the page
/// then sticks under the status bar, 78dp song rows with current-track
/// equalizer, pinned multi-select header and dark floating action capsule.
class LibraryPage extends ConsumerStatefulWidget {
  const LibraryPage({super.key});

  @override
  ConsumerState<LibraryPage> createState() => _LibraryPageState();
}

mixin TrackSelection<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  final Set<String> _selected = <String>{};
  bool _selecting = false;
  bool _batchBusy = false;
  bool _navHidden = false;
  late final ImmersiveNavVisibility _navVisibility = ref.read(immersiveNavHiddenProvider);
  @override
  void dispose() {
    if (_navHidden) {
      _navHidden = false;
      final visibility = _navVisibility;
      WidgetsBinding.instance.addPostFrameCallback((_) => visibility.release());
    }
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

  void _enterPicking({String? trackId, bool haptic = true}) {
    if (_selecting) return;
    _setNavHidden(true);
    setState(() {
      _selecting = true;
      _selected.clear();
      if (trackId != null) _selected.add(trackId);
    });
    if (haptic) AppHaptics.mediumImpact();
  }

  void _enterFromLongPress(String trackId) {
    if (_selecting) return;
    _enterPicking(trackId: trackId);
  }

  Future<void> _batchAddToPlaylist(List<String> ids) async {
    if (ids.isEmpty || _batchBusy) return;
    final ok = await showPlaylistPicker(context, trackIds: ids);
    if (!mounted || ok != true) return;
    _exitSelecting();
  }

  Future<void> _batchFavorite(List<String> ids) async {
    if (ids.isEmpty || _batchBusy) return;
    setState(() => _batchBusy = true);
    final l10n = AppLocalizations.of(context)!;
    final repository = ref.read(favoriteRepositoryProvider);
    var done = 0;
    var skipped = 0;
    for (final id in ids) {
      try {
        await repository.setFavorite(id, true);
        done++;
      } catch (_) {
        skipped++;
      }
    }
    if (!mounted) return;
    setState(() => _batchBusy = false);
    if (done > 0) {
      AppHaptics.lightImpact();
      _exitSelecting();
    }
    ref
        .read(undoControllerProvider.notifier)
        .pushMessage(
          l10n.batchPartialResult(done, skipped),
          tone: skipped == 0 ? UndoTone.success : UndoTone.warning,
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
    if (!_selecting) {
      _enterPicking(trackId: trackId);
      return;
    }
    setState(() {
      if (!_selected.remove(trackId)) _selected.add(trackId);
    });
  }

  bool get selectingTracks => _selecting;
  List<String> get pickedIds => _selected.toList(growable: false);
  void replacePicked(Iterable<String> ids) => setState(() {
    _selected
      ..clear()
      ..addAll(ids);
  });
  bool picked(String id) => _selected.contains(id);
  void toggleEntry(String id) => _toggleSelect(id);
  void exitPicking() => _exitSelecting();
  void startPicking() => _enterPicking(haptic: false);
  Widget selectionHeader(List<String> ids) {
    final all = ids.isNotEmpty && ids.every(picked);
    return _PickHeader(
      allSelected: all,
      count: ids.where(picked).length,
      onToggleAll: () => setState(() {
        if (all) {
          _selected.clear();
        } else {
          _selected.addAll(ids);
        }
      }),
      onDone: _exitSelecting,
    );
  }

  Future<void> _batchDelete(List<String> ids) async {
    if (ids.isEmpty || _batchBusy) return;
    setState(() => _batchBusy = true);
    final removed = await confirmRemoval(context, ref, ids);
    if (!mounted) return;
    setState(() => _batchBusy = false);
    if (removed) _exitSelecting();
  }

  Widget selectionActions(List<String> ids) => _SelectionFabBar(
    enabled: ids.isNotEmpty && !_batchBusy,
    onAddQueue: () => _batchQueueAction(ids, next: false),
    onAddPlaylist: () => _batchAddToPlaylist(ids),
    onFavorite: () => _batchFavorite(ids),
    onDelete: () => _batchDelete(ids),
  );
  void _togglePickAll(List<Track> items) {
    final ids = items.map((t) => t.id).toList();
    final allSelected = ids.isNotEmpty && ids.every(_selected.contains);
    setState(() {
      if (allSelected) {
        _selected.clear();
      } else {
        _selected.addAll(ids);
      }
    });
  }
}

class _LibraryPageState extends ConsumerState<LibraryPage> with TrackSelection<LibraryPage> {
  final ScrollController _scrollController = ScrollController();
  bool _loadMorePending = false;
  String? _exhaustedFor;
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final prefix = browseBranchPrefix(context);
    final state = ref.watch(libraryControllerProvider);
    // Fixed default order (title): sort feature removed by contract.
    const filter = TrackListParams(sort: TrackSort.title);
    final tracksAsync = ref.watch(pagedTracksProvider(filter));
    final sourceRevoked =
        ref.watch(sourcesProvider).value?.any((source) => source.status == 'revoked') ?? false;
    final playback = ref.watch(playbackEngineProvider).value;
    final currentTrackId = playback?.currentTrack?.id;
    final isPlaying = playback?.snapshot.status == PlaybackStatus.playing;

    final items = tracksAsync.value;
    final loading = items == null && !tracksAsync.hasError;
    final selectedIds = <String>[
      for (final track in items ?? const <Track>[])
        if (_selected.contains(track.id)) track.id,
    ];
    final progress = state.progress;
    final topInset = MediaQuery.viewPaddingOf(context).top;
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final largeText = MediaQuery.textScalerOf(context).scale(15) >= 26;
    final boxHeight = largeText ? 76.0 : 52.0;
    final showMulti = items != null && items.isNotEmpty;
    final background = Color.lerp(
      colors.accent,
      isDark ? const Color(0xFF0F1317) : const Color(0xFFFFFFFF),
      isDark ? 0.83 : 0.945,
    )!;

    final headerExtras = <Widget>[
      if (state.isScanning && progress != null && ref.watch(mediaIndexProvider).value == false)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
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
          padding: const EdgeInsets.fromLTRB(22, 4, 12, 4),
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
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 4),
          child: InlineFeedbackBanner(
            text: l10n.scanFailed,
            actionLabel: l10n.retry,
            onAction: () => ref.read(libraryControllerProvider.notifier).scanAll(),
          ),
        ),
      if (_noticeText != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 4),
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
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 4),
          child: InlineFeedbackBanner(
            key: libraryNoticeKey,
            text: l10n.availabilityRevoked,
            tone: UndoTone.warning,
            actionLabel: l10n.trackViewSources,
            onAction: () => context.go('$prefix/sources'),
          ),
        ),
    ];

    final searchEntry = SearchBarShell(
      key: librarySearchKey,
      inSearchMode: false,
      homeV5: true,
      onTap: () => context.push(
        '$prefix/search',
        extra: _scrollController.hasClients ? _scrollController.offset : 0.0,
      ),
    );

    final titleRow = Container(
      constraints: const BoxConstraints(minHeight: 79),
      padding: EdgeInsets.only(left: 22, right: showMulti ? 12 : 22),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Minusic',
              key: libraryAppNameKey,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.text,
                fontSize: 28,
                height: 40 / 28,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.75,
              ),
            ),
          ),
          if (showMulti)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: UiIconButton(
                icon: MinusicIcons.listCheck,
                iconSize: 24,
                size: 48,
                plain: true,
                semanticLabel: l10n.multiSelectTracks,
                tooltip: l10n.multiSelectTracks,
                onPressed: () => _enterPicking(),
              ),
            ),
        ],
      ),
    );

    final slivers = <Widget>[
      if (_selecting)
        SliverPersistentHeader(
          pinned: true,
          delegate: _PickHeaderDelegate(
            extent: topInset + 68,
            topInset: topInset,
            background: background,
            child: _PickHeader(
              allSelected:
                  items != null && items.isNotEmpty && items.every((t) => _selected.contains(t.id)),
              count: selectedIds.length,
              onToggleAll: items == null ? null : () => _togglePickAll(items),
              onDone: _exitSelecting,
            ),
          ),
        )
      else ...[
        SliverToBoxAdapter(child: SizedBox(height: topInset)),
        SliverToBoxAdapter(child: titleRow),
        SliverToBoxAdapter(child: SizedBox(height: boxHeight + 12)),
        if (headerExtras.isNotEmpty)
          SliverToBoxAdapter(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: headerExtras),
          ),
      ],
      if (items != null)
        if (items.isEmpty && !_selecting)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: _HomeStateView(
                icon: MinusicIcons.music,
                title: l10n.libraryEmptyTitle,
                body: l10n.libraryEmptyBody,
                actionLabel: l10n.libraryScanCta,
                onAction: ref.read(libraryControllerProvider.notifier).scanAll,
                secondaryLabel: l10n.manualPickFiles,
                onSecondary: ref.read(libraryControllerProvider.notifier).importFiles,
              ),
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(_selecting ? 17 : 22, _selecting ? 4 : 0, 11, 0),
            sliver: SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, itemIndex) {
                final track = items[itemIndex];
                return _LibrarySongRow(
                  key: ValueKey('library-track-${track.id}'),
                  track: track,
                  selecting: _selecting,
                  selected: _selected.contains(track.id),
                  isCurrent: track.id == currentTrackId,
                  isPlaying: isPlaying,
                  onTap: () => _handleTrackTap(track, filter, items),
                  onSelect: () => _toggleSelect(track.id),
                  onLongPress: _selecting ? null : () => _enterFromLongPress(track.id),
                  onMenu: _selecting
                      ? null
                      : () => showTrackActionsSheet(
                          context,
                          data: TrackTileData.fromTrack(track),
                          params: filter,
                          onSelect: () => _enterPicking(trackId: track.id, haptic: false),
                        ),
                );
              },
            ),
          )
      else if (tracksAsync.hasError)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: _HomeStateView(
              icon: MinusicIcons.circleAlert,
              title: l10n.libraryErrorTitle,
              body: l10n.libraryErrorBody,
              actionLabel: l10n.libraryRetryCta,
              onAction: () =>
                  ref.invalidate(pagedTracksProvider(const TrackListParams(sort: TrackSort.title))),
            ),
          ),
        )
      else if (loading)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: _HomeLoading(l10n: l10n),
          ),
        ),
      SliverToBoxAdapter(
        child: SizedBox(
          height: _selecting ? 132 + bottomSafe : bottomContentInset(context, discVisible: true),
        ),
      ),
    ];

    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _selecting) _exitSelecting();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: Colors.transparent,
        ),
        child: ColoredBox(
          color: background,
          child: Stack(
            children: [
              NotificationListener<ScrollNotification>(
                onNotification: _onScroll,
                child: CustomScrollView(controller: _scrollController, slivers: slivers),
              ),
              if (topInset > 0)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: topInset + 4,
                  child: IgnorePointer(
                    child: ClipRect(
                      child: ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (rect) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0, 0.55, 1],
                          colors: [Colors.black, Colors.black, Colors.transparent],
                        ).createShader(rect),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 9, sigmaY: 9),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  background.withValues(alpha: 0.76),
                                  background.withValues(alpha: 0.38),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (!_selecting)
                Positioned(
                  left: 22,
                  right: 22,
                  top: 0,
                  child: AnimatedBuilder(
                    animation: _scrollController,
                    child: searchEntry,
                    builder: (context, child) {
                      final offset = _scrollController.hasClients
                          ? _scrollController.offset.clamp(0.0, double.infinity)
                          : 0.0;
                      final naturalTop = topInset + 79.0;
                      final stickyTop = topInset + 10.0;
                      final y = (naturalTop - offset).clamp(stickyTop, naturalTop);
                      return Transform.translate(offset: Offset(0, y), child: child);
                    },
                  ),
                ),
              if (_selecting)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 24 + bottomSafe,
                  child: _SelectionFabBar(
                    key: libraryMultiSelectBarKey,
                    enabled: selectedIds.isNotEmpty && !_batchBusy,
                    onAddQueue: () => _batchQueueAction(selectedIds, next: false),
                    onAddPlaylist: () => _batchAddToPlaylist(selectedIds),
                    onFavorite: () => _batchFavorite(selectedIds),
                    onDelete: () => _batchDelete(selectedIds),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleTrackTap(Track track, TrackListParams params, List<Track> tracks) {
    if (_selecting) {
      _toggleSelect(track.id);
      return;
    }
    _onTrackTap(track, params, tracks);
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

class _PickHeaderDelegate extends SliverPersistentHeaderDelegate {
  _PickHeaderDelegate({
    required this.extent,
    required this.topInset,
    required this.background,
    required this.child,
  });

  final double extent;
  final double topInset;
  final Color background;
  final Widget child;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  bool shouldRebuild(covariant _PickHeaderDelegate oldDelegate) => true;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return ColoredBox(
      color: background,
      child: Column(
        children: [
          SizedBox(height: topInset),
          SizedBox(height: 68, child: child),
        ],
      ),
    );
  }
}

class _PickHeader extends StatelessWidget {
  const _PickHeader({
    required this.allSelected,
    required this.count,
    required this.onToggleAll,
    required this.onDone,
  });

  final bool allSelected;
  final int count;
  final VoidCallback? onToggleAll;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    Widget textButton(String label, VoidCallback? onTap) {
      return UiPressable(
        onTap: onTap,
        semanticLabel: label,
        builder: (context, pressed) => ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  color: colors.accentFg,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            l10n.multiSelectTitle(count),
            style: TextStyle(color: colors.text, fontSize: 17, fontWeight: FontWeight.w600),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              textButton(allSelected ? l10n.selectAllClear : l10n.selectAll, onToggleAll),
              textButton(l10n.doneAction, onDone),
            ],
          ),
        ],
      ),
    );
  }
}

class _LibrarySongRow extends StatefulWidget {
  const _LibrarySongRow({
    super.key,
    required this.track,
    required this.selecting,
    required this.selected,
    required this.isCurrent,
    required this.isPlaying,
    required this.onTap,
    required this.onSelect,
    required this.onLongPress,
    required this.onMenu,
  });

  final Track track;
  final bool selecting;
  final bool selected;
  final bool isCurrent;
  final bool isPlaying;
  final VoidCallback onTap;
  final VoidCallback onSelect;
  final VoidCallback? onLongPress;
  final VoidCallback? onMenu;

  @override
  State<_LibrarySongRow> createState() => _LibrarySongRowState();
}

class _LibrarySongRowState extends State<_LibrarySongRow> {
  Timer? _longPressTimer;
  Timer? _suppressTimer;
  Offset? _downPosition;
  int? _pointer;
  bool _longPressFired = false;
  bool _suppressTap = false;

  @override
  void dispose() {
    _longPressTimer?.cancel();
    _suppressTimer?.cancel();
    super.dispose();
  }

  void _cancelTimer() {
    _longPressTimer?.cancel();
    _longPressTimer = null;
  }

  void _onPointerDown(PointerDownEvent event) {
    if (widget.selecting || widget.onLongPress == null) return;
    _cancelTimer();
    _pointer = event.pointer;
    _downPosition = event.position;
    _longPressFired = false;
    _longPressTimer = Timer(const Duration(milliseconds: 450), () {
      if (!mounted || _longPressFired) return;
      _longPressFired = true;
      _suppressTap = true;
      _suppressTimer?.cancel();
      _suppressTimer = Timer(const Duration(milliseconds: 380), () {
        if (mounted) _suppressTap = false;
      });
      AppHaptics.mediumImpact();
      widget.onLongPress?.call();
    });
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _pointer || _downPosition == null) return;
    if ((event.position - _downPosition!).distance >= 10) {
      _cancelTimer();
    }
  }

  void _onPointerEnd(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _cancelTimer();
    _pointer = null;
    _downPosition = null;
  }

  void _handleTap() {
    if (_suppressTap) {
      _suppressTap = false;
      _suppressTimer?.cancel();
      return;
    }
    if (widget.selecting) {
      widget.onSelect();
    } else {
      widget.onTap();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final track = widget.track;
    final artist = FailedTrackScope.contains(context, track.id)
        ? l10n.trackUnplayable
        : track.artistName.isEmpty
        ? l10n.unknownArtist
        : track.artistName;
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 78),
      child: Row(
        children: [
          if (widget.selecting) ...[
            SizedBox(
              width: 36,
              height: 48,
              child: Center(
                child: UiPressable(
                  onTap: widget.onSelect,
                  selected: widget.selected,
                  semanticLabel: track.title,
                  builder: (context, pressed) => Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: widget.selected ? colors.accent : Colors.transparent,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                        color: widget.selected ? colors.accent : colors.muted,
                        width: 1.5,
                      ),
                    ),
                    child: widget.selected
                        ? const Center(
                            child: MinusicIcon(MinusicIcons.check, size: 13, color: Colors.white),
                          )
                        : null,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 9),
          ],
          _SongArtwork(track: track, isCurrent: widget.isCurrent, isPlaying: widget.isPlaying),
          SizedBox(width: widget.selecting ? 9 : 14),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  track.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: widget.isCurrent ? colors.accentFg : colors.text,
                    fontSize: 17,
                    height: 24 / 17,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: colors.muted, fontSize: 14, height: 1.3),
                ),
                if (track.availability != 'available') ...[
                  const SizedBox(height: 2),
                  Text(
                    browseAvailabilityLabel(l10n, track.availability),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: colors.accent, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          if (!widget.selecting && widget.onMenu != null)
            Tooltip(
              message: l10n.moreTrackActions,
              child: UiPressable(
                onTap: widget.onMenu,
                semanticLabel: l10n.moreTrackActions,
                builder: (context, pressed) => SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: MinusicIcon(MinusicIcons.more, size: 20, color: colors.muted),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerEnd,
      onPointerCancel: _onPointerEnd,
      child: Semantics(
        selected: widget.selecting ? widget.selected : null,
        child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _handleTap, child: content),
      ),
    );
  }
}

class _SongArtwork extends StatelessWidget {
  const _SongArtwork({required this.track, required this.isCurrent, required this.isPlaying});

  final Track track;
  final bool isCurrent;
  final bool isPlaying;

  static Widget _fallback(AppColors colors) => Container(
    width: 54,
    height: 54,
    decoration: BoxDecoration(color: colors.accentSoft, borderRadius: BorderRadius.circular(11)),
    alignment: Alignment.center,
    child: MinusicIcon(MinusicIcons.music, size: 22, color: colors.accentFg),
  );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final ref = track.artworkRef;
    final cover = ref == null
        ? _fallback(colors)
        : ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Image.file(
              File(ref),
              width: 54,
              height: 54,
              cacheWidth: 162,
              cacheHeight: 162,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => _fallback(colors),
            ),
          );
    if (!isCurrent) return cover;
    return SizedBox(
      width: 54,
      height: 54,
      child: Stack(
        fit: StackFit.expand,
        children: [
          cover,
          Positioned.fill(
            child: ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0x80051421),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Center(child: _SongEqualizer(playing: isPlaying)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// V5 current-track equalizer: 4 white bars (3dp wide, 3dp gap) with base
/// heights 12/24/18/10, rounded 6, oscillating scaleY(1 -> .35) in 0.54s
/// alternate (1.08s cycle) with staggered delays; paused / reduced motion
/// collapses to four 4dp bars.
class _SongEqualizer extends StatefulWidget {
  const _SongEqualizer({required this.playing});

  final bool playing;

  @override
  State<_SongEqualizer> createState() => _SongEqualizerState();
}

class _SongEqualizerState extends State<_SongEqualizer> with SingleTickerProviderStateMixin {
  static const _baseHeights = [12.0, 24.0, 18.0, 10.0];
  static const _delaysMs = [0.0, -360.0, -190.0, -480.0];
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1080),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _SongEqualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _sync() {
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (widget.playing && !reduced) {
      if (!_controller.isAnimating) _controller.repeat();
    } else if (_controller.isAnimating) {
      _controller.stop();
    }
  }

  Widget _bar(double height) {
    return Container(
      width: 3,
      height: height,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final animate = widget.playing && !reduced;
    if (!animate) {
      return SizedBox(
        height: 24,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 4; i++) ...[if (i > 0) const SizedBox(width: 3), _bar(4)],
          ],
        ),
      );
    }
    return SizedBox(
      height: 24,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final value = _controller.value;
          return Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < 4; i++) ...[
                if (i > 0) const SizedBox(width: 3),
                Transform.scale(
                  scaleY: _scaleFor(value, i),
                  alignment: Alignment.bottomCenter,
                  child: _bar(_baseHeights[i]),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  double _scaleFor(double value, int index) {
    final phase = (value + _delaysMs[index] / 1080.0) % 1.0;
    final triangle = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
    final eased = Curves.easeInOut.transform(triangle.clamp(0.0, 1.0));
    return 1 - 0.65 * eased;
  }
}

class _HomeStateView extends StatelessWidget {
  const _HomeStateView({
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });

  final MinusicIconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 42, 8, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: colors.surface, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: MinusicIcon(icon, size: 20, color: colors.accent),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.text, fontSize: 20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.muted, fontSize: 15, height: 1.65),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 18),
            UiPressable(
              onTap: onAction,
              semanticLabel: actionLabel,
              builder: (context, pressed) => Container(
                height: 48,
                constraints: const BoxConstraints(minWidth: 48),
                padding: const EdgeInsets.symmetric(horizontal: 24),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: pressed ? UiColors.pressed(context, colors.accent) : colors.accent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  actionLabel!,
                  maxLines: 1,
                  style: TextStyle(
                    color: UiColors.onAccent(context),
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
          if (secondaryLabel != null)
            UiButton(label: secondaryLabel!, variant: UiButtonVariant.text, onPressed: onSecondary),
        ],
      ),
    );
  }
}

class _HomeLoading extends StatelessWidget {
  const _HomeLoading({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Column(
      key: libraryLoadingKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < 3; i++)
          Container(
            height: 62,
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                begin: const Alignment(-1, 0),
                end: const Alignment(1, 0),
                colors: [
                  colors.line.withValues(alpha: 0.85),
                  colors.line.withValues(alpha: 0.32),
                  colors.line.withValues(alpha: 0.85),
                ],
              ),
            ),
          ),
        Semantics(
          liveRegion: true,
          child: Text(l10n.libraryLoadingHint, style: TextStyle(color: colors.muted, fontSize: 12)),
        ),
      ],
    );
  }
}

class _SelectionFabBar extends StatefulWidget {
  const _SelectionFabBar({
    super.key,
    required this.enabled,
    required this.onAddQueue,
    required this.onDelete,
    required this.onAddPlaylist,
    required this.onFavorite,
  });

  final bool enabled;
  final VoidCallback onAddQueue;
  final VoidCallback onDelete;
  final VoidCallback onAddPlaylist;
  final VoidCallback onFavorite;

  @override
  State<_SelectionFabBar> createState() => _SelectionFabBarState();
}

class _SelectionFabBarState extends State<_SelectionFabBar> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: const Cubic(0.2, 0.8, 0.2, 1),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, child) {
        final t = _curve.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, 108 * (1 - t)), child: child),
        );
      },
      child: Container(
        height: 60,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xF9262626),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          boxShadow: const [
            BoxShadow(color: Colors.black54, blurRadius: 34, offset: Offset(0, 14)),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: _MultiActionButton(
                icon: MinusicIcons.queuePlay,
                label: l10n.batchAddQueue,
                enabled: widget.enabled,
                onTap: widget.onAddQueue,
              ),
            ),
            Expanded(
              child: _MultiActionButton(
                icon: MinusicIcons.listPlus,
                label: l10n.addToPlaylist,
                enabled: widget.enabled,
                onTap: widget.onAddPlaylist,
              ),
            ),
            Expanded(
              child: _MultiActionButton(
                icon: MinusicIcons.heart,
                label: l10n.favoriteTrack('').trim(),
                enabled: widget.enabled,
                onTap: widget.onFavorite,
              ),
            ),
            Expanded(
              child: _MultiActionButton(
                icon: MinusicIcons.trash,
                label: l10n.batchDelete,
                enabled: widget.enabled,
                onTap: widget.onDelete,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MultiActionButton extends StatelessWidget {
  const _MultiActionButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final MinusicIconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const foreground = Color(0xFFE8E8E8);
    return UiPressable(
      onTap: enabled ? onTap : null,
      semanticLabel: label,
      builder: (context, pressed) => Opacity(
        opacity: enabled ? 1 : 0.35,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          decoration: BoxDecoration(
            color: pressed ? Colors.white.withValues(alpha: 0.08) : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              MinusicIcon(icon, size: 19, color: foreground),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: foreground,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RecentTracks extends ConsumerStatefulWidget {
  const RecentTracks({super.key, required this.tracks, required this.footer});
  final List<Track> tracks;
  final Widget footer;
  @override
  ConsumerState<RecentTracks> createState() => _RecentTracksState();
}

class _RecentTracksState extends ConsumerState<RecentTracks> with TrackSelection<RecentTracks> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tracks = widget.tracks;
    final ids = tracks.map((e) => e.id).where(_selected.contains).toSet().toList();
    final current = ref.watch(playbackSnapshotProvider).value;
    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selecting) _exitSelecting();
      },
      child: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 11, 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 132,
                      height: 48,
                      child: UiButton(
                        label: l10n.playlistPlayAll,
                        icon: MinusicIcons.play,
                        padding: EdgeInsets.zero,
                        onPressed: tracks.isEmpty
                            ? null
                            : () => launchPlaybackFromTracks(
                                context,
                                tracks: tracks,
                                trackId: tracks.first.id,
                                reason: 'recent',
                                playAll: true,
                              ),
                      ),
                    ),
                    const Spacer(),
                    UiIconButton(
                      key: const Key('recent-select'),
                      icon: MinusicIcons.listCheck,
                      plain: !_selecting,
                      selected: _selecting,
                      semanticLabel: _selecting ? l10n.exitMultiSelect : l10n.selectTrack,
                      onPressed: () => _selecting ? _exitSelecting() : _enterPicking(haptic: false),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                    _selecting ? 17 : 22,
                    0,
                    11,
                    bottomContentInset(context, discVisible: true),
                  ),
                  itemCount: tracks.length + 1,
                  itemBuilder: (context, i) {
                    if (i == tracks.length) return widget.footer;
                    final track = tracks[i];
                    return _LibrarySongRow(
                      key: ValueKey('recent-$i-${track.id}'),
                      track: track,
                      selecting: _selecting,
                      selected: _selected.contains(track.id),
                      isCurrent: current?.currentTrackId == track.id,
                      isPlaying: current?.status == PlaybackStatus.playing,
                      onTap: () => launchPlaybackFromTracks(
                        context,
                        tracks: tracks,
                        trackId: track.id,
                        reason: 'recent',
                      ),
                      onSelect: () => _toggleSelect(track.id),
                      onLongPress: _selecting ? null : () => _enterFromLongPress(track.id),
                      onMenu: _selecting
                          ? null
                          : () => showTrackActionsSheet(
                              context,
                              data: TrackTileData.fromTrack(track),
                              params: const TrackListParams(sort: TrackSort.title),
                              onSelect: () => _enterPicking(trackId: track.id, haptic: false),
                            ),
                    );
                  },
                ),
              ),
            ],
          ),
          if (_selecting)
            Positioned(
              left: 18,
              right: 18,
              bottom: MediaQuery.viewPaddingOf(context).bottom + 20,
              child: _SelectionFabBar(
                enabled: ids.isNotEmpty && !_batchBusy,
                onAddQueue: () => _batchQueueAction(ids, next: false),
                onAddPlaylist: () => _batchAddToPlaylist(ids),
                onFavorite: () => _batchFavorite(ids),
                onDelete: () => _batchDelete(ids),
              ),
            ),
        ],
      ),
    );
  }
}
