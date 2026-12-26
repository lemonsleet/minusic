// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/preset_genres.dart';
import 'package:minusic/features/library/data/classification_service.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/filtered_tracks_page.dart';
import 'package:minusic/l10n/app_localizations.dart';

class GenreDetailPage extends ConsumerWidget {
  const GenreDetailPage({super.key, required this.genreId});
  final String genreId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final genres = ref.watch(browseGenresProvider).value ?? const <GenreSummary>[];
    final genre = genres.where((item) => item.id == genreId).firstOrNull;
    return FilteredTracksPage(
      title: genre?.name ?? l10n.genresTitle,
      description: genreId == unclassifiedGenreId ? l10n.genresUnclassifiedNote : null,
      params: TrackListParams(
        genreIds: genreId == unclassifiedGenreId ? const [] : [genreId],
        unclassifiedOnly: genreId == unclassifiedGenreId,
      ),
      emptyMessage: l10n.noFilterResults,
    );
  }
}
