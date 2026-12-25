// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/filtered_tracks_page.dart';
import 'package:minusic/l10n/app_localizations.dart';

class ArtistDetailPage extends ConsumerWidget {
  const ArtistDetailPage({super.key, required this.artistId});
  final String artistId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final artists = ref.watch(artistsProvider('')).value ?? const <ArtistSummary>[];
    final artist = artists.where((item) => item.id == artistId).firstOrNull;
    return FilteredTracksPage(
      title: artist?.name ?? l10n.artistsTitle,
      description: artist == null ? null : l10n.trackCount(artist.trackCount),
      params: TrackListParams(artistId: artistId),
      emptyMessage: l10n.noFilterResults,
    );
  }
}
