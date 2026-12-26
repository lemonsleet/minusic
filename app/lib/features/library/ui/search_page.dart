// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/library/data/classification_service.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';
import 'package:minusic/shared/widgets/library_search_bar.dart';
import 'package:minusic/shared/widgets/track_inline_actions.dart';
import 'package:minusic/shared/widgets/track_tile.dart';

class SearchQueryController extends Notifier<String> {
  @override
  String build() => '';
  void update(String value) => state = value;
}

final searchQueryProvider = NotifierProvider<SearchQueryController, String>(
  SearchQueryController.new,
);

enum _SearchScope { all, tracks, artists, genres, playlists }

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});
  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  late final TextEditingController _controller = TextEditingController(
    text: ref.read(searchQueryProvider),
  );
  var _scope = _SearchScope.all;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final query = ref.watch(searchQueryProvider).trim();
    final params = TrackListParams(search: query);
    final tracks = query.isEmpty ? null : ref.watch(pagedTracksProvider(params));
    final artists = query.isEmpty ? null : ref.watch(artistsProvider(query));
    final genres = ref.watch(browseGenresProvider).value ?? const <GenreSummary>[];
    final matchingGenres = query.isEmpty
        ? const <GenreSummary>[]
        : genres.where((genre) => genre.name.toLowerCase().contains(query.toLowerCase())).toList();
    final playlists = ref.watch(playlistsProvider).value ?? const <PlaylistSummary>[];
    final matchingPlaylists = query.isEmpty
        ? const <PlaylistSummary>[]
        : playlists
              .where((playlist) => playlist.name.toLowerCase().contains(query.toLowerCase()))
              .toList();
    final prefix = browseBranchPrefix(context);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: 122 + MediaQuery.viewPaddingOf(context).bottom),
        child: Column(
          children: [
            const SizedBox(height: 8),
            // Same shell/geometry as the library entry; only the leading
            // icon swaps to back in its 48dp slot (v1.10.0).
            LibrarySearchBar(
              leadingIcon: Icons.chevron_left,
              leadingTooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onLeadingTap: () => Navigator.maybePop(context),
              child: TextField(
                controller: _controller,
                autofocus: true,
                onChanged: (value) => ref.read(searchQueryProvider.notifier).update(value),
                decoration: InputDecoration(
                  hintText: l10n.searchHint,
                  border: InputBorder.none,
                  isDense: true,
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _controller.clear();
                            ref.read(searchQueryProvider.notifier).update('');
                          },
                          icon: const Icon(Icons.clear),
                          tooltip: l10n.close,
                          style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            _scopeStrip(l10n, colors),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: UndoFeedback()),
            Expanded(
              child: query.isEmpty
                  ? ListView(
                      children: [BrowseMessage(icon: Icons.search, message: l10n.searchInitial)],
                    )
                  : _results(
                      context,
                      l10n,
                      query,
                      params,
                      tracks,
                      artists,
                      matchingGenres,
                      matchingPlaylists,
                      prefix,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scopeStrip(AppLocalizations l10n, AppColors colors) {
    final scopes = <(_SearchScope, String)>[
      (_SearchScope.all, l10n.searchScopeAll),
      (_SearchScope.tracks, l10n.searchGroupTracks),
      (_SearchScope.artists, l10n.searchGroupArtists),
      (_SearchScope.genres, l10n.searchGroupGenres),
      (_SearchScope.playlists, l10n.playlistsTitle),
    ];
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: LibrarySearchBar.pageMargin(context)),
        children: [
          for (final (scope, label) in scopes)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Semantics(
                button: true,
                selected: _scope == scope,
                label: label,
                child: ChoiceChip(
                  label: Text(label),
                  selected: _scope == scope,
                  showCheckmark: false,
                  selectedColor: colors.accent,
                  labelStyle: TextStyle(color: _scope == scope ? colors.surface : colors.text),
                  onSelected: (_) => setState(() => _scope = scope),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _results(
    BuildContext context,
    AppLocalizations l10n,
    String query,
    TrackListParams params,
    AsyncValue<List<Track>>? tracksAsync,
    AsyncValue<List<ArtistSummary>>? artistsAsync,
    List<GenreSummary> genres,
    List<PlaylistSummary> playlists,
    String prefix,
  ) {
    if (tracksAsync == null || artistsAsync == null) return const SizedBox.shrink();
    if ((tracksAsync.isLoading && !tracksAsync.hasValue) ||
        (artistsAsync.isLoading && !artistsAsync.hasValue)) {
      return const Center(child: CircularProgressIndicator());
    }
    if (tracksAsync.hasError || artistsAsync.hasError) {
      return ListView(
        children: [
          BrowseMessage(
            icon: Icons.error_outline,
            message: l10n.libraryReadFailed,
            actionLabel: l10n.retry,
            onAction: () {
              ref.invalidate(pagedTracksProvider(params));
              ref.invalidate(artistsProvider(query));
            },
          ),
        ],
      );
    }
    final tracks = tracksAsync.value ?? const <Track>[];
    final artists = artistsAsync.value ?? const <ArtistSummary>[];
    final showTracks = _scope == _SearchScope.all || _scope == _SearchScope.tracks;
    final showArtists = _scope == _SearchScope.all || _scope == _SearchScope.artists;
    final showGenres = _scope == _SearchScope.all || _scope == _SearchScope.genres;
    final showPlaylists = _scope == _SearchScope.all || _scope == _SearchScope.playlists;
    final empty =
        (!showTracks || tracks.isEmpty) &&
        (!showArtists || artists.isEmpty) &&
        (!showGenres || genres.isEmpty) &&
        (!showPlaylists || playlists.isEmpty);
    if (empty) {
      return ListView(
        children: [BrowseMessage(icon: Icons.search_off, message: l10n.searchNoResults)],
      );
    }
    final favoriteIds = ref.watch(favoriteIdsProvider).value ?? const <String>{};
    final snapshot = ref.watch(playbackSnapshotProvider).value;
    return ListView(
      children: [
        if (showTracks && tracks.isNotEmpty) ...[
          _SectionTitle(l10n.searchGroupTracks),
          for (final track in tracks)
            TrackTile(
              data: TrackTileData.fromTrack(track),
              isFavorite: favoriteIds.contains(track.id),
              isCurrent: snapshot?.currentTrackId == track.id,
              isPlayingCurrent:
                  snapshot?.currentTrackId == track.id &&
                  snapshot?.status == PlaybackStatus.playing,
              onTap: () => launchPlayback(
                context,
                trackId: track.id,
                params: params,
                tracks: tracks,
                reason: 'search',
              ),
              onToggleFavorite: () => toggleTrackFavoriteInline(
                context,
                ref,
                trackId: track.id,
                title: track.title,
                isFavorite: favoriteIds.contains(track.id),
              ),
              onOpenInfo: () => context.push('$prefix/tracks/${track.id}'),
            ),
          if (tracks.length >= 60 && ref.read(pagedTracksProvider(params).notifier).canLoadMore())
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextButton(
                onPressed: () => ref.read(pagedTracksProvider(params).notifier).loadMore(),
                child: Text(l10n.loadMore),
              ),
            ),
        ],
        if (showArtists && artists.isNotEmpty) ...[
          _SectionTitle(l10n.searchGroupArtists),
          for (final artist in artists)
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(artist.name),
              subtitle: Text(l10n.trackCount(artist.trackCount)),
              onTap: () => context.push('$prefix/artists/${Uri.encodeComponent(artist.id)}'),
            ),
        ],
        if (showGenres && genres.isNotEmpty) ...[
          _SectionTitle(l10n.searchGroupGenres),
          for (final genre in genres)
            ListTile(
              leading: const Icon(Icons.label_outline),
              title: Text(genre.name),
              subtitle: Text(l10n.trackCount(genre.trackCount)),
              onTap: () => context.push('$prefix/genres/${Uri.encodeComponent(genre.id)}'),
            ),
        ],
        if (showPlaylists && playlists.isNotEmpty) ...[
          _SectionTitle(l10n.playlistsTitle),
          for (final playlist in playlists)
            ListTile(
              leading: const Icon(Icons.queue_music),
              title: Text(playlist.name),
              subtitle: Text(l10n.trackCount(playlist.itemCount)),
              onTap: () => context.push('$prefix/playlists/${playlist.id}'),
            ),
        ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
    ),
  );
}
