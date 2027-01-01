import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/shared/widgets/confirm_dialog.dart';
import 'package:minusic/shared/widgets/playlist_picker_sheet.dart';
import 'package:minusic/shared/widgets/track_actions_sheet.dart';
import 'package:minusic/shared/widgets/track_tile.dart';
import 'package:minusic/shared/widgets/bottom_clearance.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/haptics.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/scroll_behavior.dart';

/// Selection-visibility channel for the app shell (lead integration): while any
/// immersive detail page is in multi-select mode, or while the track editor is
/// open, the floating tab bar and mini disc must hide (DESIGN.md 多选底部悬浮
/// 胶囊 / 编辑歌曲页). The app shell subscribes with a ValueListenableBuilder.
///
/// A plain ValueNotifier (no Riverpod Ref) so pages can acquire/release during
/// dispose without touching a disposed provider container.
class ImmersiveNavVisibility extends ValueNotifier<int> {
  ImmersiveNavVisibility() : super(0);

  void acquire() => value = value + 1;

  void release() {
    if (value > 0) value = value - 1;
  }
}

final immersiveNavHiddenProvider = Provider<ImmersiveNavVisibility>(
  (ref) => ImmersiveNavVisibility(),
);

/// Accent used by the Spotify-style detail template: play-all capsule, checked
/// selection circles and the current-track title share this bright jade so the
/// near-black gradient keeps white text readable (prototype `#3E9C8F`).
const immersiveAccent = Color(0xFF3E9C8F);
const immersiveAccentInk = Color(0xFF0B1512);
const immersiveCurrentTitle = Color(0xFF5FC9B8);
const immersiveBottomBlack = Color(0xFF121212);

/// Fixed plum gradient for the favorites page (no cover to extract color from).
const favoritesPalette = <Color>[
  Color(0xFF7A4A63),
  Color(0xFF46304A),
  Color(0xFF26222E),
  Color(0xFF121212),
];

/// One track rendered by the immersive detail template. Pages translate their
/// own repository models into this shape so the template stays data-source
/// agnostic (no static demo data).
class ImmersiveTrackItem {
  const ImmersiveTrackItem({required this.track, this.tileData});

  final Track track;

  /// Optional pre-built tile data (favorites keep availability info).
  final TrackTileData? tileData;

  TrackTileData get data => tileData ?? TrackTileData.fromTrack(track);
}

/// Spotify-style detail page shared by artist / album / favorites
/// (DESIGN.md 歌手 / 专辑详情页与收藏页, 2026-12-29 定版).
///
/// Layout contract:
/// - Cover-derived gradient fills the whole screen behind a scrolling layer,
///   bottom stops at near-black #121212.
/// - Top bar: back + search as bare white icons, 48dp targets, no disc behind.
/// - Header block supplied by the page (124dp circle / 160dp cover / heart tile).
/// - Action row: flat 38dp accent「播放全部」capsule fills the remaining width,
///   right borderless multi-select icon.
/// - Track rows never show duration; album rows lead with 1/2/3 numbers,
///   artist/favorite rows lead with a 46dp cover (radius 6).
/// - Multi-select: select-all circle column aligned with row circles, count only
///   when >0, small bare check confirm, circles lead each row, no selected
///   background, bottom floating pill split in four equal buttons, tab bar and
///   mini disc hidden via [immersiveNavHiddenProvider].
/// - In-page search: empty query shows nothing below the search bar; results
///   filter the current page's tracks only, never the global library.
class ImmersiveDetailPage extends ConsumerStatefulWidget {
  const ImmersiveDetailPage({
    super.key,
    required this.paletteFuture,
    required this.tracks,
    required this.header,
    required this.searchHint,
    required this.emptyMessage,
    this.numberedRows = false,
    this.favoritesMode = false,
    this.loadMore,
    this.canLoadMore,
    this.heroKey,
    this.title = "",
    this.playAllKey,
    this.multiSelectKey,
    this.playReason = 'detail',
    this.rowTrailing,
    this.keepDefaultOrder = false,
    this.limitNotice,
  });

  /// Optional trailing widget per row (e.g. favorites keeps a filled heart
  /// button beside the overflow menu).
  final Widget Function(ImmersiveTrackItem item)? rowTrailing;

  /// Favorites keep their repository order instead of the title default.
  final bool keepDefaultOrder;

  /// Optional bottom-of-list notice (favorites pagination「加载更多」).
  final Widget? limitNotice;

  /// Cover-derived gradient stops; the last stop should be near-black.
  final Future<List<Color>> paletteFuture;

  /// Tracks already loaded by the page's repository/controller.
  final List<ImmersiveTrackItem> tracks;

  /// Hero block (avatar/cover/title/meta) rendered above the action row.
  final Widget header;

  final String searchHint;
  final String emptyMessage;

  /// Album details lead rows with track numbers instead of covers.
  final bool numberedRows;

  /// Favorites replaces the third batch action with 取消收藏.
  final bool favoritesMode;

  /// Optional keyset paging hooks.
  final VoidCallback? loadMore;
  final bool Function()? canLoadMore;

  final String title;
  final Key? heroKey;
  final Key? playAllKey;
  final Key? multiSelectKey;
  final String playReason;

  @override
  ConsumerState<ImmersiveDetailPage> createState() => ImmersiveDetailPageState();
}

class ImmersiveDetailPageState extends ConsumerState<ImmersiveDetailPage> {
  final _scroll = ScrollController();
  double _heroHeight = 0;
  final Set<String> _selected = <String>{};
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final FocusNode _searchButtonFocus = FocusNode();
  var _searching = false;
  var _query = '';
  var _selecting = false;
  var _busy = false;
  var _navHidden = false;
  late final ImmersiveNavVisibility _navVisibility = ref.read(immersiveNavHiddenProvider);

  bool get selecting => _selecting;
  Set<String> get selectedIds => _selected;

  @override
  void dispose() {
    // Defer the ValueNotifier write past the locked build phase; no Riverpod
    // ref is touched, so this cannot hit UnmountedRefException.
    if (_navHidden) {
      _navHidden = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _navVisibility.release());
    }
    _scroll.dispose();
    _searchController.dispose();
    _searchFocus.dispose();
    _searchButtonFocus.dispose();
    super.dispose();
  }

  void _setNavHidden(bool hidden) {
    if (_navHidden == hidden) return;
    _navHidden = hidden;
    final notifier = _navVisibility;
    if (hidden) {
      notifier.acquire();
    } else {
      notifier.release();
    }
  }

  void _closeSearch() {
    setState(() {
      _searching = false;
      _query = '';
      _searchController.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchButtonFocus.requestFocus();
    });
  }

  void _toggleSelecting() {
    if (!_selecting) AppHaptics.mediumImpact();
    setState(() {
      _selecting = !_selecting;
      _selected.clear();
    });
    _setNavHidden(_selecting);
  }

  void _exitSelection() {
    setState(() {
      _selecting = false;
      _selected.clear();
    });
    _setNavHidden(false);
  }

  void _openPlayer() {
    final prefix = browseBranchPrefix(context);
    context.push('$prefix/player');
  }

  Future<void> _playAll() async {
    final tracks = widget.tracks;
    if (tracks.isEmpty || _busy) return;
    setState(() => _busy = true);
    final l10n = AppLocalizations.of(context)!;
    try {
      final engine = await ref.read(playbackEngineProvider.future);
      final shuffle = engine.snapshot.mode == PlaybackMode.shuffle;
      final list = tracks.map((item) => item.track).toList();
      final playable = list
          .where((track) => !ref.read(failedTracksProvider).value.contains(track.id))
          .toList();
      if (playable.isEmpty) throw StateError('unplayable');
      final startTrackId = shuffle
          ? playable[math.Random().nextInt(playable.length)].id
          : playable.first.id;
      final snapshot = await engine.playTracks(
        'detail-play-${DateTime.now().microsecondsSinceEpoch}',
        list,
        startTrackId,
      );
      if (!mounted) return;
      if (snapshot.error != null) {
        ref
            .read(undoControllerProvider.notifier)
            .pushMessage(playbackErrorMessage(l10n, snapshot.error), tone: UndoTone.warning);
        return;
      }
      _openPlayer();
    } catch (_) {
      if (mounted) {
        ref.read(undoControllerProvider.notifier).pushMessage(l10n.playbackFailed);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addToQueue() async {
    if (_selected.isEmpty || _busy) return;
    final ids = _selected.toList();
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    var done = 0;
    var skipped = 0;
    try {
      final engine = await ref.read(playbackEngineProvider.future);
      for (final id in ids) {
        try {
          await engine.appendQueue(id);
          done++;
        } catch (_) {
          skipped++;
        }
      }
    } catch (_) {
      skipped = ids.length - done;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (done > 0) _exitSelection();
    ref
        .read(undoControllerProvider.notifier)
        .pushMessage(
          skipped == 0 ? l10n.addedToQueueFeedback(done) : l10n.batchPartialResult(done, skipped),
          tone: skipped == 0 ? UndoTone.success : UndoTone.warning,
        );
  }

  Future<void> _addToPlaylistBatch() async {
    if (_selected.isEmpty || _busy) return;
    final ids = _selected.toList();
    final committed = await showPlaylistPicker(context, trackIds: ids);
    if (!mounted) return;
    if (committed == true) _exitSelection();
  }

  Future<void> _favoriteBatch() async {
    if (_selected.isEmpty || _busy) return;
    final ids = _selected.toList();
    final l10n = AppLocalizations.of(context)!;
    final repository = ref.read(favoriteRepositoryProvider);
    setState(() => _busy = true);
    var done = 0;
    var skipped = 0;
    for (final id in ids) {
      try {
        await repository.setFavorite(id, !widget.favoritesMode);
        done++;
      } catch (_) {
        skipped++;
      }
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (done > 0) {
      AppHaptics.lightImpact();
      _exitSelection();
    }
    ref
        .read(undoControllerProvider.notifier)
        .pushMessage(
          l10n.batchPartialResult(done, skipped),
          tone: skipped == 0 ? UndoTone.success : UndoTone.warning,
        );
  }

  Future<void> _deleteBatch() async {
    if (_selected.isEmpty || _busy) return;
    final l10n = AppLocalizations.of(context)!;
    final count = _selected.length;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.playlistDelete,
      message: l10n.multiSelectTitle(count),
      confirmLabel: l10n.confirm,
      danger: true,
    );
    if (!mounted || !confirmed) return;
    final ids = _selected.toList();
    final repository = ref.read(favoriteRepositoryProvider);
    setState(() => _busy = true);
    var done = 0;
    var skipped = 0;
    // Removal from the library means detaching the user references this page
    // owns; the original audio file is never deleted (PAGES.md 删除确认).
    for (final id in ids) {
      try {
        await repository.setFavorite(id, false);
        done++;
      } catch (_) {
        skipped++;
      }
    }
    if (!mounted) return;
    setState(() => _busy = false);
    _exitSelection();
    ref
        .read(undoControllerProvider.notifier)
        .pushMessage(
          l10n.batchPartialResult(done, skipped),
          tone: skipped == 0 ? UndoTone.success : UndoTone.warning,
        );
  }

  List<ImmersiveTrackItem> _visibleTracks() {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return widget.tracks;
    return widget.tracks
        .where(
          (item) =>
              item.track.title.toLowerCase().contains(query) ||
              item.track.artistName.toLowerCase().contains(query) ||
              (item.track.albumName?.toLowerCase().contains(query) ?? false),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final topInset = MediaQuery.viewPaddingOf(context).top;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return FutureBuilder<List<Color>>(
      future: widget.paletteFuture,
      initialData: const [Color(0xFF2B4E5B), Color(0xFF1F3B47), immersiveBottomBlack],
      builder: (context, snapshot) {
        final stops = snapshot.data ?? const [immersiveBottomBlack, immersiveBottomBlack];
        return PopScope(
          canPop: !_searching && !_selecting,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            if (_searching) {
              _closeSearch();
            } else if (_selecting) {
              _exitSelection();
            }
          },
          child: Material(
            color: stops.last,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: stops,
                      ),
                    ),
                  ),
                ),
                if (_searching) ...[
                  Positioned(top: topInset + 8, left: 16, right: 16, child: _buildSearchBar(l10n)),
                  // Empty query: zero content below the search bar.
                  if (_query.trim().isNotEmpty)
                    Positioned(
                      top: topInset + 80,
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: _buildSearchResults(l10n),
                    ),
                ] else ...[
                  Positioned.fill(top: topInset + 60, child: _buildDetailScroll(l10n)),
                  Positioned(
                    top: topInset + 8,
                    left: 68,
                    right: 68,
                    height: 48,
                    child: Center(
                      child: AnimatedBuilder(
                        animation: _scroll,
                        builder: (context, _) {
                          final fraction =
                              ((_scroll.hasClients ? _scroll.offset : 0) - _heroHeight + 48) / 48;
                          if (_heroHeight == 0 || fraction <= 0) return const SizedBox.shrink();
                          return Opacity(
                            opacity: fraction.clamp(0, 1),
                            child: Text(
                              widget.title,
                              key: const Key('detail-pinned-title'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    top: topInset + 8,
                    left: 16,
                    child: _BareIconButton(
                      icon: MinusicIcons.back,
                      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                  Positioned(
                    top: topInset + 8,
                    right: 16,
                    child: _BareIconButton(
                      focusNode: _searchButtonFocus,
                      icon: MinusicIcons.search,
                      tooltip: l10n.searchTitle,
                      onPressed: () {
                        if (_selecting) _exitSelection();
                        setState(() => _searching = true);
                      },
                    ),
                  ),
                ],
                if (_selecting)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: bottomInset + 24,
                    child: TweenAnimationBuilder<double>(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      tween: Tween(begin: 0, end: 1),
                      builder: (context, value, child) =>
                          Transform.translate(offset: Offset(0, 108 * (1 - value)), child: child),
                      child: _buildFloatBar(l10n),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSearchBar(AppLocalizations l10n) {
    return Row(
      children: [
        _BareIconButton(
          icon: MinusicIcons.back,
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: _closeSearch,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(999),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                const MinusicIcon(MinusicIcons.search, size: 18, color: Color(0xFF42535C)),
                const SizedBox(width: 6),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    focusNode: _searchFocus,
                    autofocus: true,
                    onChanged: (value) => setState(() => _query = value),
                    style: const TextStyle(color: Color(0xFF172027), fontSize: 14),
                    decoration: InputDecoration(
                      hintText: widget.searchHint,
                      hintStyle: const TextStyle(color: Color(0xFF5D6B73), fontSize: 14),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        _BareIconButton(
          icon: MinusicIcons.close,
          tooltip: l10n.cancel,
          onPressed: () {
            if (_query.isEmpty) {
              _closeSearch();
            } else {
              setState(() {
                _searchController.clear();
                _query = '';
              });
              _searchFocus.requestFocus();
            }
          },
        ),
      ],
    );
  }

  Widget _buildSearchResults(AppLocalizations l10n) {
    final items = _visibleTracks();
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: items.isEmpty
          ? Padding(
              padding: const EdgeInsets.only(top: 32),
              child: Text(
                l10n.searchNoResults,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            )
          : ListView.builder(
              padding: EdgeInsets.fromLTRB(
                18,
                4,
                18,
                bottomContentInset(context, discVisible: true),
              ),
              itemCount: items.length,
              itemBuilder: (context, index) => _TrackRow(
                item: items[index],
                numbered: widget.numberedRows,
                number: index + 1,
                selecting: false,
                selected: false,
                current: false,
                onTap: () => _playFrom(items, items[index]),
                onMenu: () => _openMenu(items[index]),
              ),
            ),
    );
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.extentAfter < 240 &&
        widget.loadMore != null &&
        (widget.canLoadMore?.call() ?? false)) {
      widget.loadMore!();
    }
    return false;
  }

  void _playFrom(List<ImmersiveTrackItem> items, ImmersiveTrackItem item) {
    launchPlaybackFromTracks(
      context,
      tracks: items.map((entry) => entry.track).toList(),
      trackId: item.track.id,
      reason: widget.playReason,
    );
    _openPlayer();
  }

  void _openMenu(ImmersiveTrackItem item) {
    showTrackActionsSheet(
      context,
      data: item.data,
      params: const TrackListParams(),
      onSelect: () {
        if (!_selecting) _toggleSelecting();
        setState(() => _selected.add(item.track.id));
      },
    );
  }

  Widget _buildDetailScroll(AppLocalizations l10n) {
    final tracks = widget.tracks;
    final allSelected = tracks.isNotEmpty && _selected.length == tracks.length;
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: ScrollConfiguration(
        behavior: const AppClampingScrollBehavior(),
        child: CustomScrollView(
          key: PageStorageKey('tracks-${widget.playReason}'),
          controller: _scroll,
          physics: const ClampingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
                child: KeyedSubtree(key: widget.heroKey, child: widget.header),
              ),
            ),
            SliverLayoutBuilder(
              builder: (context, layout) {
                _heroHeight = layout.precedingScrollExtent;
                return PinnedHeaderSliver(
                  child: ColoredBox(
                    color: layout.scrollOffset > 0 ? immersiveBottomBlack : Colors.transparent,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 18, 4),
                      child: _selecting
                          ? Row(
                              children: [
                                _SelectCircle(
                                  key: const Key('detail-select-all-circle'),
                                  selected: allSelected,
                                  onTap: () => setState(() {
                                    if (allSelected) {
                                      _selected.clear();
                                    } else {
                                      _selected.addAll(tracks.map((item) => item.track.id));
                                    }
                                  }),
                                  semanticLabel: allSelected ? l10n.clearSelection : l10n.selectAll,
                                ),
                                const SizedBox(width: 12),
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => setState(() {
                                    if (allSelected) {
                                      _selected.clear();
                                    } else {
                                      _selected.addAll(tracks.map((item) => item.track.id));
                                    }
                                  }),
                                  child: Text(
                                    allSelected ? l10n.clearSelection : l10n.selectAll,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (_selected.isNotEmpty) ...[
                                  const SizedBox(width: 10),
                                  Text(
                                    l10n.multiSelectTitle(_selected.length),
                                    key: const Key('detail-selected-count'),
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.62),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                                const Spacer(),
                                _BareIconButton(
                                  key: const Key('detail-confirm-selection'),
                                  icon: MinusicIcons.check,
                                  color: immersiveCurrentTitle,
                                  tooltip: l10n.exitMultiSelect,
                                  onPressed: _exitSelection,
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                SizedBox(
                                  width: 132,
                                  height: 48,
                                  child: GestureDetector(
                                    key: const Key('detail-play-target'),
                                    behavior: HitTestBehavior.opaque,
                                    excludeFromSemantics: true,
                                    onTap: tracks.isEmpty || _busy ? null : _playAll,
                                    child: Center(
                                      child: SizedBox(
                                        width: 132,
                                        height: 40,
                                        child: FilledButton.icon(
                                          key: widget.playAllKey,
                                          onPressed: tracks.isEmpty || _busy ? null : _playAll,
                                          style: FilledButton.styleFrom(
                                            backgroundColor: immersiveAccent,
                                            foregroundColor: immersiveAccentInk,
                                            disabledBackgroundColor: immersiveAccent.withValues(
                                              alpha: 0.45,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(999),
                                            ),
                                            elevation: 0,
                                            padding: EdgeInsets.zero,
                                            minimumSize: Size.zero,
                                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                            textStyle: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          icon: const MinusicIcon(
                                            MinusicIcons.play,
                                            size: 18,
                                            color: immersiveAccentInk,
                                          ),
                                          label: Text(l10n.playlistPlayAll),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                _BareIconButton(
                                  key: widget.multiSelectKey,
                                  icon: MinusicIcons.listCheck,
                                  tooltip: l10n.selectTrack,
                                  onPressed: _toggleSelecting,
                                ),
                              ],
                            ),
                    ),
                  ),
                );
              },
            ),
            if (tracks.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    widget.emptyMessage,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 14),
                  ),
                ),
              )
            else
              SliverList.builder(
                itemCount: tracks.length,
                itemBuilder: (context, index) {
                  final item = tracks[index];
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 0),
                    child: _TrackRow(
                      item: item,
                      numbered: widget.numberedRows,
                      number: index + 1,
                      selecting: _selecting,
                      selected: _selected.contains(item.track.id),
                      current:
                          ref.watch(playbackSnapshotProvider).value?.currentTrackId ==
                          item.track.id,
                      onTap: () {
                        if (_selecting) {
                          setState(() {
                            if (!_selected.remove(item.track.id)) {
                              _selected.add(item.track.id);
                            }
                          });
                          return;
                        }
                        _playFrom(tracks, item);
                      },
                      onMenu: _selecting ? null : () => _openMenu(item),
                      onHold: _selecting
                          ? null
                          : () {
                              _toggleSelecting();
                              _selected.add(item.track.id);
                            },
                      trailing: widget.rowTrailing?.call(item),
                    ),
                  );
                },
              ),
            if (widget.limitNotice != null) SliverToBoxAdapter(child: widget.limitNotice),
            SliverLayoutBuilder(
              builder: (context, layout) => SliverToBoxAdapter(
                child: SizedBox(
                  height: math.max(
                    bottomContentInset(context, discVisible: true),
                    layout.viewportMainAxisExtent + _heroHeight - layout.precedingScrollExtent,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatBar(AppLocalizations l10n) {
    final enabled = _selected.isNotEmpty && !_busy;
    return Container(
      key: const Key('detail-float-bar'),
      height: 60,
      decoration: BoxDecoration(
        color: const Color(0xF9262626),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 34, offset: Offset(0, 14))],
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          _FloatBarButton(
            icon: MinusicIcons.listMusic,
            label: l10n.batchAddQueue,
            enabled: enabled,
            onTap: _addToQueue,
          ),
          _FloatBarButton(
            icon: MinusicIcons.listPlus,
            label: l10n.addToPlaylist,
            enabled: enabled,
            onTap: _addToPlaylistBatch,
          ),
          _FloatBarButton(
            icon: MinusicIcons.heart,
            label: widget.favoritesMode ? l10n.unfavoriteTrack('') : l10n.favoriteTrack(''),
            enabled: enabled,
            onTap: _favoriteBatch,
          ),
          _FloatBarButton(
            icon: MinusicIcons.trash,
            label: l10n.playlistDelete.substring(0, 2),
            enabled: enabled,
            danger: true,
            onTap: _deleteBatch,
          ),
        ],
      ),
    );
  }
}

class _BareIconButton extends StatelessWidget {
  const _BareIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.focusNode,
    this.color = Colors.white,
  });

  final MinusicIconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final FocusNode? focusNode;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Focus(
        focusNode: focusNode,
        child: UiPressable(
          onTap: onPressed,
          semanticLabel: tooltip,
          builder: (context, pressed) => SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: MinusicIcon(
                icon,
                size: 22,
                color: pressed ? color.withValues(alpha: 0.72) : color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectCircle extends StatelessWidget {
  const _SelectCircle({super.key, required this.selected, required this.onTap, this.semanticLabel});

  final bool selected;
  final VoidCallback onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 28,
          height: 48,
          child: Center(
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 120),
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: selected ? immersiveAccent : Colors.transparent,
                border: Border.all(
                  color: selected ? immersiveAccent : Colors.white.withValues(alpha: 0.65),
                  width: 1.8,
                ),
              ),
              child: selected
                  ? const MinusicIcon(MinusicIcons.check, size: 14, color: Colors.white)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _TrackRow extends StatelessWidget {
  const _TrackRow({
    required this.item,
    required this.numbered,
    required this.number,
    required this.selecting,
    required this.selected,
    required this.current,
    required this.onTap,
    this.onMenu,
    this.trailing,
    this.onHold,
  });

  final ImmersiveTrackItem item;
  final bool numbered;
  final int number;
  final bool selecting;
  final bool selected;
  final bool current;
  final VoidCallback onTap;
  final VoidCallback? onMenu;
  final VoidCallback? onHold;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final track = item.track;
    return Semantics(
      button: true,
      selected: selecting ? selected : null,
      label: '${track.title}，${track.artistName}',
      child: RawGestureDetector(
        gestures: {
          if (onHold != null)
            _SelectionHold: GestureRecognizerFactoryWithHandlers<_SelectionHold>(
              _SelectionHold.new,
              (recognizer) => recognizer.onLongPress = onHold,
            ),
        },
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            constraints: const BoxConstraints(minHeight: 62),
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
            // Selected rows deliberately keep a transparent background
            // (DESIGN.md 多选态: 选中行不加背景色).
            color: Colors.transparent,
            child: Row(
              children: [
                if (selecting)
                  _SelectCircle(selected: selected, onTap: onTap, semanticLabel: track.title),
                if (selecting) const SizedBox(width: 12),
                if (numbered)
                  SizedBox(
                    width: 46,
                    child: Text(
                      '$number',
                      key: Key('detail-track-number-$number'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        color: current
                            ? immersiveCurrentTitle
                            : Colors.white.withValues(alpha: 0.66),
                        fontWeight: current ? FontWeight.w700 : FontWeight.w400,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  )
                else
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      width: 46,
                      height: 46,
                      color: const Color(0xFF101418),
                      child: track.artworkRef == null
                          ? const MinusicIcon(MinusicIcons.music, color: Colors.white54, size: 22)
                          : Image.file(
                              File(track.artworkRef!),
                              fit: BoxFit.cover,
                              cacheWidth: 92,
                              cacheHeight: 92,
                              errorBuilder: (_, _, _) => const MinusicIcon(
                                MinusicIcons.music,
                                color: Colors.white54,
                                size: 22,
                              ),
                            ),
                    ),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: current ? immersiveCurrentTitle : Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        FailedTrackScope.contains(context, track.id)
                            ? AppLocalizations.of(context)!.trackUnplayable
                            : track.artistName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.66), fontSize: 13),
                      ),
                    ],
                  ),
                ),
                if (!selecting && trailing != null) trailing!,
                if (!selecting && onMenu != null)
                  _BareIconButton(
                    onPressed: onMenu!,
                    tooltip: AppLocalizations.of(context)!.moreTrackActions,
                    icon: MinusicIcons.more,
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectionHold extends LongPressGestureRecognizer {
  _SelectionHold() : super(duration: const Duration(milliseconds: 450));

  @override
  void handlePrimaryPointer(PointerEvent event) {
    if (event is PointerMoveEvent && (event.position - initialPosition!.global).distance >= 10) {
      resolve(GestureDisposition.rejected);
      return;
    }
    super.handlePrimaryPointer(event);
  }
}

class _FloatBarButton extends StatelessWidget {
  const _FloatBarButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
    this.danger = false,
  });

  final MinusicIconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? const Color(0xFFE8837A) : const Color(0xFFE8E8E8);
    return Expanded(
      child: Opacity(
        opacity: enabled ? 1 : 0.35,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(999),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              MinusicIcon(icon, size: 18, color: color),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Centered hero title (28/800, max 2 lines) shared by detail headers.
class ImmersiveHeroTitle extends StatelessWidget {
  const ImmersiveHeroTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 28,
          height: 1.25,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Centered muted hero meta line (12.5dp, white 72%).
class ImmersiveHeroMeta extends StatelessWidget {
  const ImmersiveHeroMeta(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 12.5),
      ),
    );
  }
}
