import 'dart:io';
import 'dart:math' as math;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/cover_palette.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/ui/player_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/overlay/overlay_providers.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/shared/widgets/playlist_picker_sheet.dart';
import 'package:minusic/shared/widgets/track_actions_sheet.dart';
import 'package:minusic/shared/widgets/track_tile.dart';

/// Shared immersive template for artist & album detail (PAGES.md PAGE-ARTIST-DETAIL
/// and PAGE-ALBUM-DETAIL: 44% hero overlapping status bar, palette gradient to
/// screen bottom, sticky back/search circles, play-all in current mode, inline
/// batch panel and in-place detail search with zero content when query is empty).
class ImmersiveTrackDetailView extends ConsumerStatefulWidget {
  const ImmersiveTrackDetailView({
    super.key,
    required this.title,
    required this.params,
    this.artworkPath,
    required this.searchHint,
    required this.heroKey,
    required this.playAllKey,
    required this.batchButtonKey,
    required this.playReason,
  });

  final String title;
  final TrackListParams params;
  final String? artworkPath;
  final String searchHint;
  final Key heroKey;
  final Key playAllKey;
  final Key batchButtonKey;
  final String playReason;

  @override
  ConsumerState<ImmersiveTrackDetailView> createState() => _ImmersiveTrackDetailViewState();
}

class _ImmersiveTrackDetailViewState extends ConsumerState<ImmersiveTrackDetailView> {
  final Set<String> _selected = <String>{};
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final FocusNode _searchButtonFocus = FocusNode();
  var _searching = false;
  var _query = '';
  var _selecting = false;
  var _busy = false;

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    _searchButtonFocus.dispose();
    super.dispose();
  }

  void _openSearch() {
    setState(() {
      _searching = true;
      _selecting = false;
      _selected.clear();
      _query = '';
      _searchController.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocus.requestFocus();
    });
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
    context.push('${browseBranchPrefix(context)}/player');
  }

  String _modeLabel(AppLocalizations l10n, PlaybackMode mode) => switch (mode) {
    PlaybackMode.sequence => l10n.modeSequence,
    PlaybackMode.shuffle => l10n.modeShuffle,
    PlaybackMode.list => l10n.modeList,
    PlaybackMode.one => l10n.modeOne,
  };

  Future<void> _playAll(List<Track> tracks) async {
    if (tracks.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      final engine = await ref.read(playbackEngineProvider.future);
      final shuffle = engine.snapshot.mode == PlaybackMode.shuffle;
      final startTrackId = shuffle
          ? tracks[math.Random().nextInt(tracks.length)].id
          : tracks.first.id;
      await engine.playTracks(
        '${widget.playReason}-play-${DateTime.now().microsecondsSinceEpoch}',
        tracks,
        startTrackId,
      );
      if (mounted) _openPlayer(context);
    } catch (_) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        ref.read(messageToastProvider.notifier).show(l10n.playbackFailed);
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
    if (done > 0) {
      setState(() {
        _selecting = false;
        _selected.clear();
      });
    }
    if (skipped == 0) {
      ref.read(messageToastProvider.notifier).show(l10n.addedToQueueFeedback(done));
    } else {
      ref
          .read(importantAlertProvider.notifier)
          .show(
            ImportantAlertData(
              dedupKey: 'detail-batch-queue-${widget.playReason}',
              title: l10n.batchPartialFailedTitle,
              message: l10n.batchPartialResult(done, skipped),
            ),
          );
    }
  }

  Future<void> _addToPlaylistBatch() async {
    if (_selected.isEmpty || _busy) return;
    final ids = _selected.toList();
    final committed = await showPlaylistPicker(context, trackIds: ids);
    if (!mounted || committed != true) return;
    setState(() {
      _selecting = false;
      _selected.clear();
    });
    final l10n = AppLocalizations.of(context)!;
    ref.read(messageToastProvider.notifier).show(l10n.batchPartialResult(ids.length, 0));
  }

  List<Track> _searchMatches(List<Track> loaded) {
    final kw = _query.trim().toLowerCase();
    if (kw.isEmpty) return const <Track>[];
    return loaded
        .where(
          (t) => '${t.title} ${t.artistName} ${t.albumName ?? ''} ${t.genres.join(' ')}'
              .toLowerCase()
              .contains(kw),
        )
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final asyncTracks = ref.watch(pagedTracksProvider(widget.params));
    final mode = ref.watch(playerUiControllerProvider.select((s) => s.snapshot.mode));
    final loadedTracks = asyncTracks.value ?? const <Track>[];
    final heroArtwork =
        widget.artworkPath ??
        loadedTracks
            .map((t) => t.artworkRef)
            .whereType<String>()
            .where((p) => p.isNotEmpty)
            .firstOrNull;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final heroHeight = screenHeight * 0.44;
    final topInset = MediaQuery.viewPaddingOf(context).top;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final inset = MediaQuery.sizeOf(context).width < 375 ? 16.0 : 18.0;

    return FutureBuilder<List<Color>>(
      future: coverPaletteFor(heroArtwork),
      initialData: defaultAlbumPalette,
      builder: (context, snapshot) {
        final stops = snapshot.data ?? defaultAlbumPalette;
        final cHero = stops.length >= 2 ? stops[1] : defaultAlbumPalette[1];
        final scrimStops = <double>[0.0, (86 / heroHeight).clamp(0.0, 0.4), 0.40, 0.58, 0.80, 1.0];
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
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light,
            child: Scaffold(
              backgroundColor: stops.last,
              body: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: stops,
                          stops: [0.0, (heroHeight / screenHeight).clamp(0.0, 1.0), 0.64, 1.0],
                        ),
                      ),
                    ),
                  ),
                  if (_searching) ...[
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: _buildSearchBar(l10n, topInset, inset),
                    ),
                    if (_query.trim().isNotEmpty)
                      Positioned(
                        top: topInset + 8 + 48 + 12,
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: _buildSearchResults(
                          loadedTracks,
                          l10n,
                          prefix: browseBranchPrefix(context),
                        ),
                      ),
                  ] else ...[
                    NotificationListener<ScrollNotification>(
                      onNotification: (n) {
                        if (n.metrics.extentAfter < 240 &&
                            ref.read(pagedTracksProvider(widget.params).notifier).canLoadMore()) {
                          ref.read(pagedTracksProvider(widget.params).notifier).loadMore();
                        }
                        return false;
                      },
                      child: CustomScrollView(
                        slivers: [
                          SliverToBoxAdapter(
                            child: SizedBox(
                              key: widget.heroKey,
                              height: heroHeight,
                              width: double.infinity,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (heroArtwork != null)
                                    Image.file(
                                      File(heroArtwork),
                                      fit: BoxFit.cover,
                                      cacheWidth: 800,
                                      errorBuilder: (_, _, _) => ColoredBox(color: cHero),
                                    )
                                  else
                                    ColoredBox(color: cHero),
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          const Color(0x570A0E12),
                                          const Color(0x000A0E12),
                                          const Color(0x000A0E12),
                                          cHero.withValues(alpha: 0.24),
                                          cHero.withValues(alpha: 0.74),
                                          cHero,
                                        ],
                                        stops: scrimStops,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 22,
                                    right: 22,
                                    bottom: 22,
                                    child: Text(
                                      widget.title,
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 26,
                                        height: 1.25,
                                        fontWeight: FontWeight.w800,
                                        shadows: [
                                          Shadow(
                                            color: Color(0x59000000),
                                            blurRadius: 8,
                                            offset: Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(inset, 18, inset, 0),
                            sliver: SliverToBoxAdapter(
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final large = MediaQuery.textScalerOf(context).scale(15) >= 22;
                                  final playBtn = SizedBox(
                                    height: large ? 64 : 52,
                                    child: FilledButton.icon(
                                      key: widget.playAllKey,
                                      style: FilledButton.styleFrom(
                                        backgroundColor: Theme.of(context).colorScheme.primary,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(999),
                                        ),
                                        textStyle: TextStyle(
                                          fontSize: large ? 22 : 15,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      onPressed: loadedTracks.isEmpty || _busy
                                          ? null
                                          : () => _playAll(loadedTracks),
                                      icon: const Icon(Icons.play_arrow, size: 20),
                                      label: Text(l10n.playlistPlayAll),
                                    ),
                                  );
                                  final batchBtn = Material(
                                    color: _selecting
                                        ? Colors.white.withValues(alpha: 0.24)
                                        : Colors.white,
                                    shape: CircleBorder(
                                      side: BorderSide(
                                        color: _selecting
                                            ? Colors.white
                                            : Theme.of(context).extension<AppColors>()!.line,
                                      ),
                                    ),
                                    child: IconButton(
                                      key: widget.batchButtonKey,
                                      constraints: BoxConstraints.tightFor(
                                        width: large ? 64 : 52,
                                        height: large ? 64 : 52,
                                      ),
                                      iconSize: 22,
                                      color: _selecting ? Colors.white : const Color(0xFF172027),
                                      tooltip: _selecting ? l10n.exitMultiSelect : l10n.selectTrack,
                                      onPressed: () => setState(() {
                                        _selecting = !_selecting;
                                        _selected.clear();
                                      }),
                                      icon: Icon(_selecting ? Icons.close : Icons.playlist_add),
                                    ),
                                  );
                                  final bar = large
                                      ? Column(
                                          crossAxisAlignment: CrossAxisAlignment.stretch,
                                          children: [
                                            playBtn,
                                            const SizedBox(height: 10),
                                            Align(
                                              alignment: Alignment.centerRight,
                                              child: batchBtn,
                                            ),
                                          ],
                                        )
                                      : Row(
                                          children: [
                                            Expanded(child: playBtn),
                                            const SizedBox(width: 12),
                                            batchBtn,
                                          ],
                                        );
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      bar,
                                      const SizedBox(height: 8),
                                      Text(
                                        _selecting
                                            ? '${l10n.detailMultiHint} · ${l10n.trackCount(loadedTracks.length)}'
                                            : l10n.playAllModeNote(
                                                _modeLabel(l10n, mode),
                                                loadedTracks.length,
                                              ),
                                        style: TextStyle(
                                          color: Colors.white.withValues(alpha: 0.88),
                                          fontSize: 12,
                                          height: 1.5,
                                        ),
                                      ),
                                      if (_selecting) _buildBatchPanel(l10n, loadedTracks),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                          SliverToBoxAdapter(child: SizedBox(height: 12)),
                          _buildTrackSliver(l10n, asyncTracks, inset, bottomInset),
                        ],
                      ),
                    ),
                    Positioned(
                      top: topInset + 8,
                      left: inset,
                      child: _CircleTopButton(
                        icon: Icons.chevron_left,
                        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ),
                    Positioned(
                      top: topInset + 8,
                      right: inset,
                      child: _CircleTopButton(
                        key: const Key('immersive-search-open'),
                        focusNode: _searchButtonFocus,
                        icon: Icons.search,
                        tooltip: l10n.searchTitle,
                        onPressed: _openSearch,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBatchPanel(AppLocalizations l10n, List<Track> loaded) {
    final total = loaded.length;
    final allSel = total > 0 && _selected.length >= total;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        key: const Key('immersive-batch-panel'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xB30E161C),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 4,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    l10n.multiSelectTitle(_selected.length),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: () => setState(() {
                    if (allSel) {
                      _selected.clear();
                    } else {
                      _selected.addAll(loaded.map((t) => t.id));
                    }
                  }),
                  child: Text(allSel ? l10n.clearSelectionAll : l10n.selectAllPage),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: _exitSelection,
                  child: Text(l10n.exitSelection),
                ),
              ],
            ),
            const SizedBox(height: 4),
            LayoutBuilder(
              builder: (context, c) {
                final pBtn = FilledButton.icon(
                  style: _batchBtnStyle(),
                  onPressed: _selected.isEmpty || _busy ? null : _addToPlaylistBatch,
                  icon: const Icon(Icons.playlist_add, size: 18, color: Colors.white),
                  label: Text(l10n.addToPlaylist),
                );
                final qBtn = FilledButton.icon(
                  style: _batchBtnStyle(),
                  onPressed: _selected.isEmpty || _busy ? null : _addToQueue,
                  icon: const Icon(Icons.playlist_add_check, size: 18, color: Colors.white),
                  label: Text(l10n.batchAddQueue),
                );
                if (c.maxWidth < 240 || MediaQuery.textScalerOf(context).scale(14) > 22) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [pBtn, const SizedBox(height: 8), qBtn],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: pBtn),
                    const SizedBox(width: 10),
                    Expanded(child: qBtn),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  ButtonStyle _batchBtnStyle() {
    return FilledButton.styleFrom(
      backgroundColor: Colors.white.withValues(alpha: 0.13),
      foregroundColor: Colors.white,
      disabledBackgroundColor: Colors.white.withValues(alpha: 0.07),
      disabledForegroundColor: Colors.white.withValues(alpha: 0.42),
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      side: BorderSide(color: Colors.white.withValues(alpha: 0.22)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    );
  }

  Widget _buildSearchBar(AppLocalizations l10n, double topInset, double inset) {
    return Container(
      padding: EdgeInsets.fromLTRB(inset, topInset + 8, inset, 12),
      color: const Color(0xB810181E),
      child: Row(
        children: [
          _CircleTopButton(
            icon: Icons.chevron_left,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: _closeSearch,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xF5FFFFFF),
                borderRadius: BorderRadius.circular(999),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  const Icon(Icons.search, size: 18, color: Color(0xFF42535C)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      focusNode: _searchFocus,
                      onChanged: (value) => setState(() => _query = value),
                      textInputAction: TextInputAction.search,
                      style: const TextStyle(color: Color(0xFF172027), fontSize: 14),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        hintText: widget.searchHint,
                        hintStyle: const TextStyle(color: Color(0xFF5D6B73), fontSize: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              minimumSize: const Size(52, 48),
            ),
            onPressed: _closeSearch,
            child: Text(
              l10n.cancel,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults(List<Track> loaded, AppLocalizations l10n, {required String prefix}) {
    final items = _searchMatches(loaded);
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 32, left: 12, right: 12),
        child: Align(
          alignment: Alignment.topCenter,
          child: Semantics(
            liveRegion: true,
            child: Text(
              l10n.searchNoResultsFor(_query.trim()),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 120),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final t = items[index];
        return _ImmersiveRow(
          track: t,
          selecting: false,
          selected: false,
          onTap: () {
            launchPlaybackFromTracks(
              context,
              tracks: items,
              trackId: t.id,
              reason: widget.playReason,
            );
            _closeSearch();
            context.push('$prefix/player');
          },
          onMenu: () => showTrackActionsSheet(
            context,
            data: TrackTileData.fromTrack(t),
            params: widget.params,
          ),
        );
      },
    );
  }

  Widget _buildTrackSliver(
    AppLocalizations l10n,
    AsyncValue<List<Track>> asyncTracks,
    double inset,
    double bottomInset,
  ) {
    return asyncTracks.when(
      loading: () => SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: inset),
        sliver: SliverList.builder(
          itemCount: 6,
          itemBuilder: (_, _) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              height: 62,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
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
          : SliverPadding(
              padding: EdgeInsets.fromLTRB(inset, 0, inset, bottomInset + 122),
              sliver: SliverList.builder(
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final track = items[index];
                  return _ImmersiveRow(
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
                        reason: widget.playReason,
                      );
                      _openPlayer(context);
                    },
                    onMenu: _selecting
                        ? null
                        : () => showTrackActionsSheet(
                            context,
                            data: TrackTileData.fromTrack(track),
                            params: widget.params,
                          ),
                  );
                },
              ),
            ),
    );
  }
}

class _CircleTopButton extends StatelessWidget {
  const _CircleTopButton({
    super.key,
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
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: const [
          BoxShadow(color: Color(0x380C141A), blurRadius: 10, offset: Offset(0, 2)),
        ],
      ),
      child: Material(
        color: Colors.white.withValues(alpha: 0.94),
        shape: const CircleBorder(),
        child: IconButton(
          focusNode: focusNode,
          tooltip: tooltip,
          iconSize: 22,
          constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          color: const Color(0xFF172027),
          onPressed: onPressed,
          icon: Icon(icon),
        ),
      ),
    );
  }
}

class _ImmersiveRow extends StatelessWidget {
  const _ImmersiveRow({
    required this.track,
    required this.selecting,
    required this.selected,
    required this.onTap,
    this.onMenu,
  });

  final Track track;
  final bool selecting;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context) {
    final dur = track.durationMs == null ? '--:--' : formatTrackDuration(track.durationMs);
    final meta = track.genres.isEmpty
        ? track.artistName
        : '${track.artistName} · ${track.genres.join(' / ')}';

    Widget cover() {
      return ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Container(
          width: 44,
          height: 44,
          color: const Color(0xFF101418),
          child: track.artworkRef == null || track.artworkRef!.isEmpty
              ? const Icon(Icons.music_note_outlined, size: 20, color: Colors.white70)
              : Image.file(
                  File(track.artworkRef!),
                  fit: BoxFit.cover,
                  width: 44,
                  height: 44,
                  cacheWidth: 132,
                  cacheHeight: 132,
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.music_note_outlined, size: 20, color: Colors.white70),
                ),
        ),
      );
    }

    if (selecting) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Semantics(
          button: true,
          checked: selected,
          label: '${track.title}，${track.artistName}，$dur',
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: ExcludeSemantics(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 64),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected ? Colors.white.withValues(alpha: 0.15) : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: selected ? Colors.white : Colors.black.withValues(alpha: 0.22),
                          border: Border.all(
                            color: selected ? Colors.white : Colors.white.withValues(alpha: 0.72),
                            width: 2,
                          ),
                        ),
                        child: selected
                            ? const Icon(Icons.check, size: 15, color: Color(0xFF172027))
                            : null,
                      ),
                      const SizedBox(width: 10),
                      cover(),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${track.artistName} · $dur',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        children: [
          Expanded(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 62),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
                  child: Row(
                    children: [
                      cover(),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                height: 1.45,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              meta,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontSize: 12,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Text(
                          dur,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.82),
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (onMenu != null)
            IconButton(
              onPressed: onMenu,
              icon: const Icon(Icons.more_horiz, size: 20),
              color: Colors.white.withValues(alpha: 0.9),
              tooltip: AppLocalizations.of(context)!.moreTrackActions,
              style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
            ),
        ],
      ),
    );
  }
}
