import 'dart:io';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/cover_palette.dart';
import 'package:minusic/features/library/ui/immersive_detail_scaffold.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/ui/icons.dart';

/// PAGE-ARTIST-DETAIL（Spotify 式，2026-12-29 定版）：封面取色渐变融进近黑底、
/// 124dp 圆形头像居中 + 歌手名 +「X 首 · Y 张专辑」；38dp 播放全部 + 无边框多选；
/// 歌曲行 46dp 封面缩略图 + 歌名/歌手，不显示时长，默认标题顺序。
class ArtistDetailPage extends ConsumerWidget {
  const ArtistDetailPage({super.key, required this.artistId});

  final String artistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final params = TrackListParams(artistId: artistId);
    final asyncTracks = ref.watch(pagedTracksProvider(params));
    final artists = ref.watch(artistsProvider('')).value ?? const <ArtistSummary>[];
    final artist = artists.where((item) => item.id == artistId).firstOrNull;
    final title = artist == null || artist.name.trim().isEmpty ? l10n.unknownArtist : artist.name;
    final loaded = asyncTracks.value ?? const <Track>[];
    final tracks = [for (final track in loaded) ImmersiveTrackItem(track: track)];
    final albumCount = loaded.map((track) => track.albumName ?? '').toSet().length;
    final artworkRef = artist?.artworkRef;

    return ImmersiveDetailPage(
      title: title,
      paletteFuture: coverPaletteFor(artworkRef).then((stops) => [...stops, immersiveBottomBlack]),
      tracks: tracks,
      searchHint: l10n.albumSearchHint,
      emptyMessage: l10n.noFilterResults,
      playReason: 'artist-detail',
      loadMore: () => ref.read(pagedTracksProvider(params).notifier).loadMore(),
      canLoadMore: () => ref.read(pagedTracksProvider(params).notifier).canLoadMore(),
      header: Column(
        children: [
          ClipOval(
            child: Container(
              width: 124,
              height: 124,
              color: const Color(0xFF101418),
              child: artworkRef == null
                  ? const MinusicIcon(MinusicIcons.user, color: Colors.white54, size: 52)
                  : Image.file(
                      File(artworkRef),
                      width: 124,
                      height: 124,
                      fit: BoxFit.cover,
                      cacheWidth: 372,
                      cacheHeight: 372,
                      errorBuilder: (_, _, _) =>
                          const MinusicIcon(MinusicIcons.user, color: Colors.white54, size: 52),
                    ),
            ),
          ),
          ImmersiveHeroTitle(title),
          ImmersiveHeroMeta(
            '${l10n.trackCount(artist?.trackCount ?? loaded.length)} · '
            '${l10n.mineAlbumCount(albumCount)}',
          ),
        ],
      ),
    );
  }
}
