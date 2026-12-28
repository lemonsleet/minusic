// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/library/data/classification_service.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/shared/widgets/search_bar_shell.dart';
import 'package:minusic/shared/widgets/track_actions_sheet.dart';
import 'package:minusic/shared/widgets/track_tile.dart';

enum SearchScope { all, tracks, artists, genres, playlists }

class SearchQueryController extends Notifier<String> {
  @override
  String build() => '';
  void update(String value) => state = value;
}

final searchQueryProvider = NotifierProvider<SearchQueryController, String>(
  SearchQueryController.new,
);

class SearchScopeController extends Notifier<SearchScope> {
  @override
  SearchScope build() => SearchScope.all;
  void update(SearchScope value) => state = value;
}

final searchScopeProvider = NotifierProvider<SearchScopeController, SearchScope>(
  SearchScopeController.new,
);

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key, this.initialScrollOffset = 0});

  final double initialScrollOffset;

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  late final TextEditingController _controller = TextEditingController(
    text: ref.read(searchQueryProvider),
  );
  late final ScrollController _scrollController = ScrollController(
    initialScrollOffset: widget.initialScrollOffset,
  );
  final ScrollController _chipScrollController = ScrollController();
  final Set<String> _selected = <String>{};
  bool _canScrollChipsRight = true;
  bool _selecting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateChipFade());
  }

  void _updateChipFade() {
    if (!mounted || !_chipScrollController.hasClients) return;
    final pos = _chipScrollController.position;
    final next = pos.extentAfter > 4;
    if (next != _canScrollChipsRight) {
      setState(() => _canScrollChipsRight = next);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _chipScrollController.dispose();
    super.dispose();
  }

  void _onScopeChanged(SearchScope scope) {
    ref.read(searchScopeProvider.notifier).update(scope);
    if (_selecting && scope != SearchScope.all && scope != SearchScope.tracks) {
      setState(() {
        _selecting = false;
        _selected.clear();
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateChipFade());
  }

  void _clearSearch() {
    _controller.clear();
    ref.read(searchQueryProvider.notifier).update('');
  }

  void _exitSearch() {
    if (_selecting) {
      setState(() {
        _selecting = false;
        _selected.clear();
      });
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final prefix = browseBranchPrefix(context);
    final queryRaw = ref.watch(searchQueryProvider);
    final query = queryRaw.trim();
    final scope = ref.watch(searchScopeProvider);
    final inset = browseHorizontalInset(context);
    final largeText = MediaQuery.textScalerOf(context).scale(15) >= 26;
    final boxHeight = largeText ? 76.0 : 52.0;
    final chipsExtent = largeText ? 64.0 : 48.0;
    final chipVisualH = largeText ? 56.0 : 40.0;
    final innerH = boxHeight + (largeText ? 4 : 3) + chipsExtent;
    final titleH = libraryTitleBlockHeight(context);

    final trackParams = TrackListParams(search: query, sort: TrackSort.title);
    final tracksAsync = scope == SearchScope.all || scope == SearchScope.tracks
        ? ref.watch(pagedTracksProvider(trackParams))
        : null;
    final artistsAsync = scope == SearchScope.all || scope == SearchScope.artists
        ? ref.watch(artistsProvider(query))
        : null;
    final genres = scope == SearchScope.all || scope == SearchScope.genres
        ? (ref.watch(browseGenresProvider).value ?? const <GenreSummary>[])
              .where((g) => query.isEmpty || g.name.toLowerCase().contains(query.toLowerCase()))
              .toList(growable: false)
        : const <GenreSummary>[];
    final playlists = scope == SearchScope.all || scope == SearchScope.playlists
        ? (ref.watch(playlistsProvider).value ?? const <PlaylistSummary>[])
              .where((p) => query.isEmpty || p.name.toLowerCase().contains(query.toLowerCase()))
              .toList(growable: false)
        : const <PlaylistSummary>[];

    final tracks = tracksAsync?.value ?? const <Track>[];
    final artists = artistsAsync?.value ?? const <ArtistSummary>[];
    final tracksLoading = tracksAsync != null && tracksAsync.isLoading && !tracksAsync.hasValue;
    final tracksError = tracksAsync?.hasError ?? false;
    final canMulti = scope == SearchScope.all || scope == SearchScope.tracks;

    final rows = <Widget Function(BuildContext)>[];
    if (tracksError) {
      rows.add(
        (context) => BrowseMessage(
          icon: Icons.error_outline,
          message: l10n.libraryReadFailed,
          actionLabel: l10n.retry,
          onAction: () => ref.invalidate(pagedTracksProvider(trackParams)),
        ),
      );
    } else {
      if (scope == SearchScope.tracks) {
        if (tracks.isNotEmpty) {
          rows.add(_sectionHeaderBuilder(l10n.searchGroupTracks, colors));
          for (final t in tracks) {
            rows.add(_trackBuilder(t, tracks, trackParams, l10n, prefix));
          }
          _maybeAddLoadMore(rows, tracks, trackParams, l10n);
        }
      } else if (scope == SearchScope.artists) {
        if (artists.isNotEmpty) {
          rows.add(_sectionHeaderBuilder(l10n.searchGroupArtists, colors));
          for (final a in artists) {
            rows.add(_artistRowBuilder(a, l10n, prefix, colors));
          }
        }
      } else if (scope == SearchScope.genres) {
        if (genres.isNotEmpty) {
          rows.add(_sectionHeaderBuilder(l10n.searchGroupGenres, colors));
          for (final g in genres) {
            rows.add(_genreRowBuilder(g, l10n, prefix, colors));
          }
        }
      } else if (scope == SearchScope.playlists) {
        if (playlists.isNotEmpty) {
          rows.add(_sectionHeaderBuilder(l10n.playlistsTitle, colors));
          for (final p in playlists) {
            rows.add(_playlistRowBuilder(p, l10n, prefix, colors));
          }
        }
      } else {
        if (tracks.isNotEmpty) {
          rows.add(_sectionHeaderBuilder(l10n.searchGroupTracks, colors));
          for (final t in tracks) {
            rows.add(_trackBuilder(t, tracks, trackParams, l10n, prefix));
          }
          _maybeAddLoadMore(rows, tracks, trackParams, l10n);
        }
        if (artists.isNotEmpty) {
          rows.add(_sectionHeaderBuilder(l10n.searchGroupArtists, colors));
          for (final a in artists) {
            rows.add(_artistRowBuilder(a, l10n, prefix, colors));
          }
        }
        if (genres.isNotEmpty) {
          rows.add(_sectionHeaderBuilder(l10n.searchGroupGenres, colors));
          for (final g in genres) {
            rows.add(_genreRowBuilder(g, l10n, prefix, colors));
          }
        }
        if (playlists.isNotEmpty) {
          rows.add(_sectionHeaderBuilder(l10n.playlistsTitle, colors));
          for (final p in playlists) {
            rows.add(_playlistRowBuilder(p, l10n, prefix, colors));
          }
        }
      }
    }

    Widget bodySliver;
    if (tracksLoading) {
      bodySliver = SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: inset),
        sliver: SliverList.builder(itemCount: 6, itemBuilder: (_, _) => const BrowseSkeletonTile()),
      );
    } else if (rows.isEmpty) {
      bodySliver = SliverFillRemaining(
        hasScrollBody: false,
        child: query.isNotEmpty
            ? _SearchNoResults(query: queryRaw.trim(), onClear: _clearSearch, l10n: l10n)
            : BrowseMessage(icon: Icons.search, message: l10n.searchInitial),
      );
    } else {
      bodySliver = SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: inset),
        sliver: SliverList.builder(
          itemCount: rows.length,
          itemBuilder: (context, index) => rows[index](context),
        ),
      );
    }

    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _selecting) {
          setState(() {
            _selecting = false;
            _selected.clear();
          });
        }
      },
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final topInset = MediaQuery.viewPaddingOf(context).top;
            final fixedH = MediaQuery.sizeOf(context).height - topInset;
            return OverflowBox(
              minWidth: constraints.maxWidth,
              maxWidth: constraints.maxWidth,
              minHeight: fixedH,
              maxHeight: fixedH,
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: constraints.maxWidth,
                height: fixedH,
                child: CustomScrollView(
                  controller: _scrollController,
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(inset, 12, inset, 10),
                        child: SizedBox(
                          height: titleH - 22,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              l10n.searchTitle,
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
                        extent: 22 + innerH,
                        boxHeight: boxHeight,
                        childBuilder: (context, stuck) => SizedBox(
                          height: innerH,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                height: boxHeight,
                                child: SearchBarShell(
                                  inSearchMode: true,
                                  controller: _controller,
                                  autofocus: true,
                                  onBack: _exitSearch,
                                  onChanged: (value) =>
                                      ref.read(searchQueryProvider.notifier).update(value),
                                ),
                              ),
                              SizedBox(height: largeText ? 4 : 3),
                              SizedBox(
                                height: chipsExtent,
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    final avail = constraints.maxWidth;
                                    final fadeStop = (1.0 - 32.0 / (avail <= 0 ? 1.0 : avail))
                                        .clamp(0.0, 1.0);
                                    final chips = NotificationListener<ScrollNotification>(
                                      onNotification: (_) {
                                        WidgetsBinding.instance.addPostFrameCallback(
                                          (_) => _updateChipFade(),
                                        );
                                        return false;
                                      },
                                      child: SingleChildScrollView(
                                        controller: _chipScrollController,
                                        scrollDirection: Axis.horizontal,
                                        child: Row(
                                          children: [
                                            _scopeChip(
                                              l10n.searchScopeAll,
                                              scope == SearchScope.all,
                                              true,
                                              chipVisualH,
                                              () => _onScopeChanged(SearchScope.all),
                                            ),
                                            _scopeChip(
                                              l10n.searchGroupTracks,
                                              scope == SearchScope.tracks,
                                              true,
                                              chipVisualH,
                                              () => _onScopeChanged(SearchScope.tracks),
                                            ),
                                            _scopeChip(
                                              l10n.searchGroupArtists,
                                              scope == SearchScope.artists,
                                              true,
                                              chipVisualH,
                                              () => _onScopeChanged(SearchScope.artists),
                                            ),
                                            _scopeChip(
                                              l10n.searchGroupGenres,
                                              scope == SearchScope.genres,
                                              true,
                                              chipVisualH,
                                              () => _onScopeChanged(SearchScope.genres),
                                            ),
                                            _scopeChip(
                                              l10n.playlistsTitle,
                                              scope == SearchScope.playlists,
                                              true,
                                              chipVisualH,
                                              () => _onScopeChanged(SearchScope.playlists),
                                            ),
                                            _scopeChip(
                                              l10n.multiSelectChip,
                                              _selecting,
                                              canMulti,
                                              chipVisualH,
                                              () => setState(() {
                                                _selecting = !_selecting;
                                                if (!_selecting) _selected.clear();
                                              }),
                                              showCheck: _selecting,
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                    if (!_canScrollChipsRight) return chips;
                                    return ShaderMask(
                                      blendMode: BlendMode.dstIn,
                                      shaderCallback: (rect) => LinearGradient(
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                        colors: const [
                                          Colors.white,
                                          Colors.white,
                                          Colors.transparent,
                                        ],
                                        stops: [0, fadeStop, 1.0],
                                      ).createShader(rect),
                                      child: chips,
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    bodySliver,
                    SliverToBoxAdapter(
                      child: SizedBox(height: 122 + MediaQuery.viewPaddingOf(context).bottom),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _scopeChip(
    String label,
    bool active,
    bool enabled,
    double visualH,
    VoidCallback onTap, {
    bool showCheck = false,
  }) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final large = MediaQuery.textScalerOf(context).scale(14) >= 22;
    final visual = Container(
      constraints: const BoxConstraints(minWidth: 44, maxHeight: 200),
      height: visualH,
      padding: EdgeInsets.symmetric(horizontal: large ? 20 : 16),
      decoration: BoxDecoration(
        color: active ? colors.accent : colors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: active ? colors.accent : colors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (showCheck) ...[
            Icon(Icons.check, size: 15, color: Colors.white),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontSize: large ? 22 : 14,
              fontWeight: FontWeight.w500,
              color: active ? Colors.white : colors.text,
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Opacity(
        opacity: enabled ? 1 : 0.42,
        child: Semantics(
          button: true,
          selected: active,
          enabled: enabled,
          label: label,
          onTap: enabled ? onTap : null,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: enabled ? onTap : null,
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: 48,
                child: Center(child: ExcludeSemantics(child: visual)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget Function(BuildContext) _sectionHeaderBuilder(String text, AppColors colors) {
    return (context) => Padding(
      padding: const EdgeInsets.fromLTRB(6, 16, 6, 6),
      child: Text(
        text,
        style: TextStyle(color: colors.text, fontSize: 15, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget Function(BuildContext) _trackBuilder(
    Track t,
    List<Track> tracks,
    TrackListParams params,
    AppLocalizations l10n,
    String prefix,
  ) {
    final data = TrackTileData.fromTrack(t);
    return (context) => TrackTile(
      data: data,
      selecting: _selecting,
      selected: _selected.contains(t.id),
      onSelect: () => setState(() {
        if (_selected.contains(t.id)) {
          _selected.remove(t.id);
        } else {
          _selected.add(t.id);
        }
      }),
      onTap: () {
        if (_selecting) {
          setState(() {
            if (!_selected.remove(t.id)) _selected.add(t.id);
          });
          return;
        }
        launchPlaybackFromTracks(context, tracks: tracks, trackId: t.id, reason: 'search');
        context.push('$prefix/player');
      },
      onMenu: _selecting
          ? null
          : () => showTrackActionsSheet(
              context,
              data: data,
              params: params,
              onSelect: () => setState(() {
                _selecting = true;
                _selected.add(t.id);
              }),
            ),
    );
  }

  void _maybeAddLoadMore(
    List<Widget Function(BuildContext)> rows,
    List<Track> tracks,
    TrackListParams params,
    AppLocalizations l10n,
  ) {
    final notifier = ref.read(pagedTracksProvider(params).notifier);
    if (tracks.length >= 60 && notifier.canLoadMore()) {
      rows.add(
        (context) => Center(
          child: TextButton(onPressed: () => notifier.loadMore(), child: Text(l10n.loadMore)),
        ),
      );
    }
  }

  Widget Function(BuildContext) _artistRowBuilder(
    ArtistSummary a,
    AppLocalizations l10n,
    String prefix,
    AppColors colors,
  ) {
    return (context) => _OptionResultRow(
      title: a.name.isEmpty ? l10n.unknownArtist : a.name,
      subtitle: l10n.trackCount(a.trackCount),
      colors: colors,
      onTap: () => context.push('$prefix/artists/${Uri.encodeComponent(a.id)}'),
    );
  }

  Widget Function(BuildContext) _genreRowBuilder(
    GenreSummary g,
    AppLocalizations l10n,
    String prefix,
    AppColors colors,
  ) {
    return (context) => _OptionResultRow(
      title: g.id == 'unclassified' ? l10n.unknownGenre : g.name,
      subtitle: l10n.trackCount(g.trackCount),
      colors: colors,
      onTap: () => context.push('$prefix/genres/${Uri.encodeComponent(g.id)}'),
    );
  }

  Widget Function(BuildContext) _playlistRowBuilder(
    PlaylistSummary p,
    AppLocalizations l10n,
    String prefix,
    AppColors colors,
  ) {
    return (context) => _OptionResultRow(
      title: p.name,
      subtitle: l10n.trackCount(p.itemCount),
      colors: colors,
      onTap: () => context.push('$prefix/playlists/${Uri.encodeComponent(p.id)}'),
    );
  }
}

class _OptionResultRow extends StatelessWidget {
  const _OptionResultRow({
    required this.title,
    required this.subtitle,
    required this.colors,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final AppColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 50),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.line)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle, style: TextStyle(color: colors.muted, fontSize: 12)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 18, color: colors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchNoResults extends StatelessWidget {
  const _SearchNoResults({required this.query, required this.onClear, required this.l10n});

  final String query;
  final VoidCallback onClear;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 48, 18, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: colors.surface, shape: BoxShape.circle),
            child: Icon(Icons.search, color: colors.accent),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.searchNoResultsFor(query),
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.text, fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.searchNoResultsHint,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.muted, fontSize: 12),
          ),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: onClear, child: Text(l10n.clearSearch)),
        ],
      ),
    );
  }
}
