// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/widgets/immersive_track_detail.dart';
import 'package:minusic/l10n/app_localizations.dart';

const artistHeroKey = Key('artist-hero');
const artistPlayAllKey = Key('artist-play-all');
const artistBatchButtonKey = Key('artist-batch-button');

/// PAGE-ARTIST-DETAIL: uses the exact same immersive template as album detail.
class ArtistDetailPage extends ConsumerWidget {
  const ArtistDetailPage({super.key, required this.artistId});

  final String artistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final artists = ref.watch(artistsProvider('')).value ?? const <ArtistSummary>[];
    final artist = artists.where((item) => item.id == artistId).firstOrNull;
    return ImmersiveTrackDetailView(
      title: artist?.name ?? l10n.artistsTitle,
      params: TrackListParams(artistId: artistId),
      artworkPath: artist?.artworkRef,
      searchHint: l10n.artistSearchHint,
      heroKey: artistHeroKey,
      playAllKey: artistPlayAllKey,
      batchButtonKey: artistBatchButtonKey,
      playReason: 'artist-detail',
    );
  }
}
