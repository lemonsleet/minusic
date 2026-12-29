import 'dart:io';
import 'dart:math' as math;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/cover_palette.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/shared/widgets/playlist_picker_sheet.dart';

const albumHeroKey = Key('album-hero');
const albumPlayAllKey = Key('album-play-all');
const albumBatchButtonKey = Key('album-batch-button');

/// REQ-014 专辑沉浸详情（DESIGN.md:171-178）：44% 头图与状态栏重叠、封面取色
/// 渐变铺满背景、吸顶返回/搜索、按当前模式播放全部、0 选可进批量与队列提交、
/// 页内独立搜索（空词下方零内容）。
class AlbumDetailPage extends ConsumerStatefulWidget {
  const AlbumDetailPage({super.key, required this.albumName});

  /// null 表示未知专辑桶。
  final String? albumName;

  @override
  ConsumerState<AlbumDetailPage> createState() => _AlbumDetailPageState();
}

class _AlbumDetailPageState extends ConsumerState<AlbumDetailPage> {
  late final TrackListParams _params = TrackListParams(
    albumName: widget.albumName,
    unknownAlbumOnly: widget.albumName == null,
  );
  final Set<String> _selected = <String>{};
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final FocusNode _searchButtonFocus = FocusNode();
  var _searching = false;
  var _query = '';
  var _selecting = false;
  var _busy = false;
  String? _feedback;

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    _searchButtonFocus.dispose();
    super.dispose();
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

  void _exitSelection() {
    setState(() {
      _selecting = false;
      _selected.clear();
    });
  }

  void _openPlayer(BuildContext context) {
    final prefix = browseBranchPrefix(context);
    context.push('$prefix/player');
  }

  Future<void> _playAll(List<Track> tracks) async {
    if (tracks.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      final engine = await ref.read(playbackEngineProvider.future);
      final shuffle = engine.snapshot.mode == PlaybackMode.shuffle;
      final startTrackId = shuffle
          ? tracks[math.Random().nextInt(tracks.length)].id
          : tracks.first.id;
      final snapshot = await engine.playTracks(
        'album-play-${DateTime.now().microsecondsSinceEpoch}',
        tracks,
        startTrackId,
      );
      if (!mounted) return;
      if (snapshot.error != null) {
        setState(
          () => _feedback = playbackErrorMessage(AppLocalizations.of(context)!, snapshot.error),
        );
        return;
      }
      _openPlayer(context);
    } catch (_) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        setState(() => _feedback = l10n.playbackFailed);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addToQueue() async {
    if (_selected.isEmpty || _busy) return;
    final ids = _selected.toList();
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _feedback = null;
    });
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
    setState(() {
      _busy = false;
      if (done > 0) {
        _selecting = false;
        _selected.clear();
      }
      _feedback = skipped == 0
          ? l10n.addedToQueueFeedback(done)
          : l10n.batchPartialResult(done, skipped);
    });
  }

  Future<void> _addToPlaylistBatch() async {
    if (_selected.isEmpty || _busy) return;
    final ids = _selected.toList();
    final l10n = AppLocalizations.of(context)!;
    final committed = await showPlaylistPicker(context, trackIds: ids);
    if (!mounted) return;
    if (committed == true) {
      setState(() {
        _selecting = false;
        _selected.clear();
        _feedback = l10n.batchPartialResult(ids.length, 0);
      });
    }
  }

  List<Track> _visibleTracks(List<Track> loaded) {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return loaded;
    return loaded
        .where(
          (track) =>
              track.title.toLowerCase().contains(query) ||
              track.artistName.toLowerCase().contains(query),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final asyncTracks = ref.watch(pagedTracksProvider(_params));
    final albums = ref.watch(albumsProvider).value ?? const <AlbumSummary>[];
    final album = albums.where((item) => item.name == widget.albumName).firstOrNull;
    final title = widget.albumName ?? l10n.unknownAlbum;
    final artists = album?.artistNames.join('、') ?? '';
    final topInset = MediaQuery.viewPaddingOf(context).top;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final heroHeight = MediaQuery.sizeOf(context).height * 0.44;
    final loadedTracks = asyncTracks.value ?? const <Track>[];

    return FutureBuilder<List<Color>>(
      future: coverPaletteFor(album?.artworkRef),
      initialData: defaultAlbumPalette,
      builder: (context, snapshot) {
        final stops = snapshot.data ?? defaultAlbumPalette;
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
          child: ColoredBox(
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
                  // Empty query: no widget below search bar (result area height 0).
                  if (_query.trim().isNotEmpty)
                    Positioned(
                      top: topInset + 80,
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: _buildSearchResults(loadedTracks, l10n),
                    ),
                ] else ...[
                  _buildDetailScroll(
                    context,
                    l10n,
                    asyncTracks,
                    loadedTracks,
                    album,
                    title,
                    artists,
                    stops.first,
                    heroHeight,
                    bottomInset,
                  ),
                  Positioned(
                    top: topInset + 8,
                    left: 16,
                    child: _CircleIconButton(
                      icon: Icons.chevron_left,
                      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                  Positioned(
                    top: topInset + 8,
                    right: 16,
                    child: _CircleIconButton(
                      focusNode: _searchButtonFocus,
                      icon: Icons.search,
                      tooltip: l10n.searchTitle,
                      onPressed: () => setState(() => _searching = true),
                    ),
                  ),
                ],
                if (_selecting)
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: bottomInset + 76,
                    child: _buildBatchPanel(l10n, loadedTracks),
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
        _CircleIconButton(
          icon: Icons.chevron_left,
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: _closeSearch,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: _searchController,
            focusNode: _searchFocus,
            autofocus: true,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: l10n.albumSearchHint,
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: Colors.white,
            minimumSize: const Size(56, 48),
          ),
          onPressed: _closeSearch,
          child: Text(l10n.cancel),
        ),
      ],
    );
  }

  Widget _buildSearchResults(List<Track> loaded, AppLocalizations l10n) {
    final items = _visibleTracks(loaded);
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 240 &&
            ref.read(pagedTracksProvider(_params).notifier).canLoadMore()) {
          ref.read(pagedTracksProvider(_params).notifier).loadMore();
        }
        return false;
      },
      child: items.isEmpty
          ? Padding(
              padding: const EdgeInsets.only(top: 32),
              child: Text(
                l10n.searchNoResults,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 15),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 110),
              itemCount: items.length,
              itemBuilder: (context, index) => _ImmersiveTrackRow(
                track: items[index],
                selecting: false,
                selected: false,
                onTap: () {
                  final prefix = browseBranchPrefix(context);
                  launchPlaybackFromTracks(
                    context,
                    tracks: items,
                    trackId: items[index].id,
                    reason: 'album-search',
                  );
                  context.push('$prefix/player');
                },
              ),
            ),
    );
  }

  Widget _buildDetailScroll(
    BuildContext context,
    AppLocalizations l10n,
    AsyncValue<List<Track>> asyncTracks,
    List<Track> loadedTracks,
    AlbumSummary? album,
    String title,
    String artists,
    Color heroColor,
    double heroHeight,
    double bottomInset,
  ) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 240 &&
            ref.read(pagedTracksProvider(_params).notifier).canLoadMore()) {
          ref.read(pagedTracksProvider(_params).notifier).loadMore();
        }
        return false;
      },
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(
              key: albumHeroKey,
              height: heroHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (album?.artworkRef != null)
                    Image.file(
                      File(album!.artworkRef!),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => ColoredBox(color: heroColor),
                    ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [heroColor.withValues(alpha: 0.15), heroColor],
                        stops: const [0.4, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 22,
                    child: Column(
                      children: [
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          [
                            if (artists.isNotEmpty) artists,
                            if (album != null) l10n.trackCount(album.trackCount),
                          ].join(' · '),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Color(0xFFE4F0F5), fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: FilledButton.icon(
                        key: albumPlayAllKey,
                        onPressed: loadedTracks.isEmpty || _busy
                            ? null
                            : () => _playAll(loadedTracks),
                        icon: const Icon(Icons.play_arrow),
                        label: Text(l10n.playlistPlayAll),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Tooltip(
                    message: _selecting ? l10n.exitMultiSelect : l10n.selectTrack,
                    child: Material(
                      color: Colors.white,
                      shape: const CircleBorder(),
                      child: IconButton(
                        key: albumBatchButtonKey,
                        onPressed: _toggleSelecting,
                        icon: Icon(_selecting ? Icons.close : Icons.library_add_check_outlined),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_feedback != null)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              sliver: SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _feedback!,
                          style: const TextStyle(color: Color(0xFF172027), fontSize: 13),
                        ),
                      ),
                      IconButton(
                        onPressed: () => setState(() => _feedback = null),
                        icon: const Icon(Icons.close, size: 18),
                        tooltip: l10n.close,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          _buildTrackSliver(l10n, asyncTracks),
          SliverToBoxAdapter(child: SizedBox(height: (_selecting ? 210 : 110) + bottomInset)),
        ],
      ),
    );
  }

  void _toggleSelecting() {
    setState(() {
      _selecting = !_selecting;
      _selected.clear();
      _feedback = null;
    });
  }

  Widget _buildTrackSliver(AppLocalizations l10n, AsyncValue<List<Track>> asyncTracks) {
    return asyncTracks.when(
      loading: () => SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        sliver: SliverList.builder(
          itemCount: 6,
          itemBuilder: (_, _) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              height: 64,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ),
      error: (_, _) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            l10n.libraryReadFailed,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ),
      ),
      data: (items) => items.isEmpty
          ? SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.noFilterResults,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            )
          : SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final track = items[index];
                return Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                  child: _ImmersiveTrackRow(
                    track: track,
                    selecting: _selecting,
                    selected: _selected.contains(track.id),
                    onTap: () {
                      if (_selecting) {
                        setState(() {
                          if (!_selected.remove(track.id)) _selected.add(track.id);
                        });
                        return;
                      }
                      launchPlaybackFromTracks(
                        context,
                        tracks: items,
                        trackId: track.id,
                        reason: 'album-detail',
                      );
                      _openPlayer(context);
                    },
                  ),
                );
              },
            ),
    );
  }

  Widget _buildBatchPanel(AppLocalizations l10n, List<Track> loadedTracks) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 16)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.multiSelectTitle(_selected.length),
                style: const TextStyle(color: Color(0xFF172027), fontWeight: FontWeight.w700),
              ),
              TextButton(
                onPressed: () => setState(() {
                  _selected.addAll(loadedTracks.map((track) => track.id));
                }),
                child: Text(l10n.selectAll),
              ),
              TextButton(
                onPressed: () => setState(_selected.clear),
                child: Text(l10n.clearSelection),
              ),
              TextButton(onPressed: _exitSelection, child: Text(l10n.exitSelection)),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _selected.isEmpty || _busy ? null : _addToPlaylistBatch,
                icon: const Icon(Icons.playlist_add, size: 18),
                label: Text(l10n.addToPlaylist),
              ),
              FilledButton.tonalIcon(
                onPressed: _selected.isEmpty || _busy ? null : _addToQueue,
                icon: const Icon(Icons.queue, size: 18),
                label: Text(l10n.batchAddQueue),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.focusNode,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      child: IconButton(
        focusNode: focusNode,
        tooltip: tooltip,
        iconSize: 24,
        constraints: const BoxConstraints.tightFor(width: 48, height: 48),
        color: const Color(0xFF172027),
        onPressed: onPressed,
        icon: Icon(icon),
      ),
    );
  }
}

class _ImmersiveTrackRow extends StatelessWidget {
  const _ImmersiveTrackRow({
    required this.track,
    required this.selecting,
    required this.selected,
    required this.onTap,
  });

  final Track track;
  final bool selecting;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selecting ? selected : null,
      label: '${track.title}，${track.artistName}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.24),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? Colors.white : Colors.transparent,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(8),
                ),
                clipBehavior: Clip.antiAlias,
                child: track.artworkRef == null
                    ? const Icon(Icons.music_note, color: Colors.white)
                    : Image.file(
                        File(track.artworkRef!),
                        fit: BoxFit.cover,
                        cacheWidth: 88,
                        cacheHeight: 88,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.music_note, color: Colors.white),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      track.artistName,
                      style: const TextStyle(color: Color(0xFFDCEBF2), fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (selecting)
                Icon(
                  selected ? Icons.check_circle : Icons.circle_outlined,
                  color: Colors.white,
                  size: 22,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
