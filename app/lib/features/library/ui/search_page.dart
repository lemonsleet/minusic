// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/shared/widgets/search_bar_shell.dart';
import 'package:minusic/shared/widgets/track_actions_sheet.dart';
import 'package:minusic/shared/widgets/track_tile.dart';
import 'package:minusic/shared/widgets/bottom_clearance.dart';
import 'package:minusic/ui/haptics.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/tokens.dart';
import 'package:minusic/shared/widgets/app_list_row.dart';
import 'package:minusic/features/library/ui/library_controller.dart';

enum SearchScope { tracks, artists, playlists, albums }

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
  SearchScope build() => SearchScope.tracks;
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

class _SearchPageState extends ConsumerState<SearchPage> with TrackSelection<SearchPage> {
  late final TextEditingController _controller = TextEditingController(
    text: ref.read(searchQueryProvider),
  );
  late final ScrollController _scrollController = ScrollController(
    initialScrollOffset: widget.initialScrollOffset,
  );
  int _request = 0;

  void _beginSelection([String? id]) {
    FocusScope.of(context).unfocus();
    _request++;
    startPicking();
    if (id != null) toggleEntry(id);
  }

  void _toggleTrack(String id) {
    _request++;
    if (selectingTracks) {
      AppHaptics.selectionClick();
      toggleEntry(id);
    } else {
      _beginSelection(id);
    }
  }

  Future<void> _toggleAll(TrackListParams params, bool checked) async {
    final request = ++_request;
    AppHaptics.selectionClick();
    if (checked) {
      replacePicked(const []);
      return;
    }
    try {
      final matches = await ref
          .read(libraryRepositoryProvider)
          .loadTracks(params.toQuery(limit: -1));
      if (!mounted || request != _request || !selectingTracks) return;
      replacePicked(matches.map((t) => t.id));
    } catch (_) {
      if (mounted && request == _request) {
        ref
            .read(undoControllerProvider.notifier)
            .pushMessage(AppLocalizations.of(context)!.libraryReadFailed);
      }
    }
  }

  void _queryChanged(String value) {
    _request++;
    if (selectingTracks) replacePicked(const []);
    ref.read(searchQueryProvider.notifier).update(value);
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();

    super.dispose();
  }

  void _onScopeChanged(SearchScope scope) {
    ref.read(searchScopeProvider.notifier).update(scope);
    if (selectingTracks && scope != SearchScope.tracks) {
      _request++;
      exitPicking();
    }
  }

  void _clearSearch() {
    _controller.clear();
    _queryChanged('');
  }

  void _exitSearch() {
    if (selectingTracks) {
      _request++;
      exitPicking();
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
    final tracksAsync = scope == SearchScope.tracks
        ? ref.watch(pagedTracksProvider(trackParams))
        : null;
    final artistsAsync = scope == SearchScope.artists ? ref.watch(artistsProvider(query)) : null;
    final playlists = scope == SearchScope.playlists
        ? (ref.watch(playlistsProvider).value ?? const <PlaylistSummary>[])
              .where((p) => query.isEmpty || p.name.toLowerCase().contains(query.toLowerCase()))
              .toList(growable: false)
        : const <PlaylistSummary>[];

    final tracks = tracksAsync?.value ?? const <Track>[];
    final artists = artistsAsync?.value ?? const <ArtistSummary>[];
    final tracksLoading = tracksAsync != null && tracksAsync.isLoading && !tracksAsync.hasValue;
    final tracksError = tracksAsync?.hasError ?? false;
    final albums = scope == SearchScope.albums ? ref.watch(albumsProvider) : null;
    final labels = [
      l10n.searchGroupTracks,
      l10n.searchGroupArtists,
      l10n.playlistsTitle,
      l10n.albumsTitle,
    ];
    final selected = pickedIds;
    final checked =
        tracks.isNotEmpty &&
        tracks.every((t) => picked(t.id)) &&
        (selected.length > tracks.length ||
            !ref.read(pagedTracksProvider(trackParams).notifier).canLoadMore());
    final rows = <Widget Function(BuildContext)>[];
    if (tracksError) {
      rows.add(
        (context) => BrowseMessage(
          icon: MinusicIcons.circleAlert,
          message: l10n.libraryReadFailed,
          actionLabel: l10n.retry,
          onAction: () => ref.invalidate(pagedTracksProvider(trackParams)),
        ),
      );
    } else {
      if (scope == SearchScope.tracks) {
        if (tracks.isNotEmpty) {
          for (final t in tracks) {
            rows.add(_trackBuilder(t, tracks, trackParams, l10n, prefix));
          }
          _maybeAddLoadMore(rows, tracks, trackParams, l10n);
        }
      } else if (scope == SearchScope.artists) {
        if (artists.isNotEmpty) {
          for (final a in artists) {
            rows.add(_artistRowBuilder(a, l10n, prefix, colors));
          }
        }
      } else if (scope == SearchScope.playlists) {
        if (playlists.isNotEmpty) {
          for (final p in playlists) {
            rows.add(_playlistRowBuilder(p, l10n, prefix, colors));
          }
        }
      } else if (albums?.hasError ?? false) {
        rows.add(
          (context) => BrowseMessage(
            icon: MinusicIcons.circleAlert,
            message: l10n.libraryReadFailed,
            actionLabel: l10n.retry,
            onAction: () => ref.invalidate(albumsProvider),
          ),
        );
      } else {
        for (final album in albums?.value ?? const <AlbumSummary>[]) {
          final title = album.name ?? l10n.unknownAlbum;
          if (!title.toLowerCase().contains(query.toLowerCase())) continue;
          rows.add(
            (context) => _OptionResultRow(
              title: title,
              subtitle: l10n.trackCount(album.trackCount),
              colors: colors,
              onTap: () => context.push(
                album.name == null
                    ? '$prefix/albums/unknown'
                    : '$prefix/albums/name/${Uri.encodeComponent(album.name!)}',
              ),
            ),
          );
        }
      }
    }

    Widget bodySliver;
    if (tracksLoading || (albums?.isLoading ?? false) || (artistsAsync?.isLoading ?? false)) {
      bodySliver = SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: inset),
        sliver: SliverList.builder(itemCount: 6, itemBuilder: (_, _) => const BrowseSkeletonTile()),
      );
    } else if (rows.isEmpty) {
      bodySliver = SliverFillRemaining(
        hasScrollBody: false,
        child: query.isNotEmpty
            ? _SearchNoResults(query: queryRaw.trim(), onClear: _clearSearch, l10n: l10n)
            : BrowseMessage(icon: MinusicIcons.search, message: l10n.searchInitial),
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
      canPop: !selectingTracks,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && selectingTracks) {
          _request++;
          exitPicking();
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
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomScrollView(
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
                                      onChanged: _queryChanged,
                                    ),
                                  ),
                                  SizedBox(height: largeText ? 4 : 3),
                                  SizedBox(
                                    height: chipsExtent,
                                    child: Row(
                                      children: [
                                        if (selectingTracks) ...[
                                          AppCheckbox(
                                            value: checked,
                                            semanticLabel: l10n.selectAll,
                                            onChanged: (_) => _toggleAll(trackParams, checked),
                                          ),
                                          UiButton(
                                            variant: UiButtonVariant.text,
                                            padding: const EdgeInsets.symmetric(horizontal: 6),
                                            label: checked ? l10n.selectAllClear : l10n.selectAll,
                                            onPressed: () => _toggleAll(trackParams, checked),
                                          ),
                                          Expanded(
                                            child: Text(
                                              l10n.multiSelectTitle(selected.length),
                                              textAlign: TextAlign.center,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(color: colors.muted, fontSize: 13),
                                            ),
                                          ),
                                          UiButton(
                                            variant: UiButtonVariant.text,
                                            padding: EdgeInsets.zero,
                                            label: l10n.doneAction,
                                            onPressed: _exitSearch,
                                          ),
                                        ] else ...[
                                          Expanded(
                                            child: SingleChildScrollView(
                                              scrollDirection: Axis.horizontal,
                                              child: Row(
                                                children: [
                                                  for (final option in SearchScope.values)
                                                    _scopeChip(
                                                      labels[option.index],
                                                      scope == option,
                                                      chipVisualH,
                                                      () {
                                                        AppHaptics.selectionClick();
                                                        _onScopeChanged(option);
                                                      },
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          if (scope == SearchScope.tracks)
                                            UiButton(
                                              variant: UiButtonVariant.text,
                                              padding: EdgeInsets.zero,
                                              label: l10n.selectAction,
                                              onPressed: tracks.isEmpty
                                                  ? null
                                                  : () {
                                                      AppHaptics.mediumImpact();
                                                      _beginSelection();
                                                    },
                                            ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        bodySliver,
                        SliverToBoxAdapter(
                          child: SizedBox(
                            height:
                                bottomContentInset(context, discVisible: true) +
                                (selectingTracks
                                    ? MediaQuery.viewInsetsOf(context).bottom + 80
                                    : 0),
                          ),
                        ),
                      ],
                    ),
                    if (selectingTracks)
                      Positioned(
                        left: 18,
                        right: 18,
                        bottom:
                            MediaQuery.of(context).padding.bottom +
                            MediaQuery.viewInsetsOf(context).bottom +
                            20,
                        child: selectionActions(selected),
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

  Widget _scopeChip(String label, bool active, double height, VoidCallback onTap) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: UiPressable(
        selected: active,
        onTap: onTap,
        builder: (context, pressed) => Center(
          child: Container(
            height: height,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: active
                  ? colors.accent
                  : pressed
                  ? colors.accentSoft
                  : colors.surface,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: active ? Colors.white : colors.text,
              ),
            ),
          ),
        ),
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
      selecting: selectingTracks,
      showSelectionCover: true,
      selected: picked(t.id),
      onSelect: () => _toggleTrack(t.id),
      onTap: () {
        if (selectingTracks) {
          _toggleTrack(t.id);
          return;
        }
        launchPlaybackFromTracks(context, tracks: tracks, trackId: t.id, reason: 'search');
        context.push('$prefix/player');
      },
      onMenu: selectingTracks
          ? null
          : () => showTrackActionsSheet(
              context,
              data: data,
              params: params,
              onSelect: () => _beginSelection(t.id),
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
              MinusicIcon(MinusicIcons.forward, size: UiTokens.iconSizeSm, color: colors.muted),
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
            child: MinusicIcon(
              MinusicIcons.search,
              size: UiTokens.iconSizeLg,
              color: colors.accent,
            ),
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
