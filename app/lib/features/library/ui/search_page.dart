// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/classification_service.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';
import 'package:minusic/shared/widgets/track_actions_sheet.dart';
import 'package:minusic/shared/widgets/track_tile.dart';

class SearchQueryController extends Notifier<String> {
  @override
  String build() => '';
  void update(String value) => state = value;
}

final searchQueryProvider = NotifierProvider<SearchQueryController, String>(
  SearchQueryController.new,
);

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});
  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  late final TextEditingController _controller = TextEditingController(
    text: ref.read(searchQueryProvider),
  );
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final query = ref.watch(searchQueryProvider).trim();
    final params = TrackListParams(search: query);
    final tracks = query.isEmpty ? null : ref.watch(pagedTracksProvider(params));
    final artists = query.isEmpty ? null : ref.watch(artistsProvider(query));
    final genres = ref.watch(browseGenresProvider).value ?? const <GenreSummary>[];
    final matchingGenres = query.isEmpty
        ? const <GenreSummary>[]
        : genres.where((genre) => genre.name.toLowerCase().contains(query.toLowerCase())).toList();
    final prefix = browseBranchPrefix(context);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: 122 + MediaQuery.viewPaddingOf(context).bottom),
        child: Column(
          children: [
            Row(
              children: [
                BackButton(onPressed: () => Navigator.maybePop(context)),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    autofocus: true,
                    onChanged: (value) => ref.read(searchQueryProvider.notifier).update(value),
                    decoration: InputDecoration(
                      hintText: l10n.searchHint,
                      suffixIcon: query.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _controller.clear();
                                ref.read(searchQueryProvider.notifier).update('');
                              },
                              icon: const Icon(Icons.clear),
                              tooltip: l10n.close,
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
            ),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: UndoFeedback()),
            Expanded(
              child: query.isEmpty
                  ? ListView(
                      children: [BrowseMessage(icon: Icons.search, message: l10n.searchInitial)],
                    )
                  : _results(context, l10n, query, params, tracks, artists, matchingGenres, prefix),
            ),
          ],
        ),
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
    if (tracks.isEmpty && artists.isEmpty && genres.isEmpty) {
      return ListView(
        children: [BrowseMessage(icon: Icons.search_off, message: l10n.searchNoResults)],
      );
    }
    return ListView(
      children: [
        if (tracks.isNotEmpty) ...[
          _SectionTitle(l10n.searchGroupTracks),
          for (final track in tracks)
            TrackTile(
              data: TrackTileData.fromTrack(track),
              onTap: () => launchPlayback(
                context,
                trackId: track.id,
                params: params,
                tracks: tracks,
                reason: 'search',
              ),
              onMenu: () => showTrackActionsSheet(
                context,
                data: TrackTileData.fromTrack(track),
                params: params,
              ),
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
        if (artists.isNotEmpty) ...[
          _SectionTitle(l10n.searchGroupArtists),
          for (final artist in artists)
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(artist.name),
              subtitle: Text(l10n.trackCount(artist.trackCount)),
              onTap: () => context.push('$prefix/artists/${Uri.encodeComponent(artist.id)}'),
            ),
        ],
        if (genres.isNotEmpty) ...[
          _SectionTitle(l10n.searchGroupGenres),
          for (final genre in genres)
            ListTile(
              leading: const Icon(Icons.label_outline),
              title: Text(genre.name),
              subtitle: Text(l10n.trackCount(genre.trackCount)),
              onTap: () => context.push('$prefix/genres/${Uri.encodeComponent(genre.id)}'),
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
