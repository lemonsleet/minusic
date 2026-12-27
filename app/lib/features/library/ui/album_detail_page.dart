// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/widgets/immersive_track_detail.dart';
import 'package:minusic/l10n/app_localizations.dart';

const albumHeroKey = Key('album-hero');
const albumPlayAllKey = Key('album-play-all');
const albumBatchButtonKey = Key('album-batch-button');

/// REQ-014 专辑沉浸详情（PAGE-ALBUM-DETAIL）：与歌手详情共用同一沉浸模板。
class AlbumDetailPage extends ConsumerWidget {
  const AlbumDetailPage({super.key, required this.albumName});

  /// null 表示未知专辑桶。
  final String? albumName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final albums = ref.watch(albumsProvider).value ?? const <AlbumSummary>[];
    final album = albums.where((item) => item.name == albumName).firstOrNull;
    final title = albumName ?? l10n.unknownAlbum;
    return ImmersiveTrackDetailView(
      title: title,
      params: TrackListParams(albumName: albumName, unknownAlbumOnly: albumName == null),
      artworkPath: album?.artworkRef,
      searchHint: l10n.albumSearchHint,
      heroKey: albumHeroKey,
      playAllKey: albumPlayAllKey,
      batchButtonKey: albumBatchButtonKey,
      playReason: 'album',
    );
  }
}
