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

const albumHeroKey = Key('album-hero');
const albumPlayAllKey = Key('album-play-all');
const albumBatchButtonKey = Key('album-batch-button');

/// PAGE-ALBUM-DETAIL（Spotify 式，2026-12-29 定版）：封面取色渐变融进近黑底、
/// 160dp 方形封面居中 + 专辑名 + 歌手行 +「专辑 · X 首」；38dp 播放全部胶囊 +
/// 右侧无边框多选图标；歌曲行曲序编号 + 歌名/歌手，不显示时长；页内独立搜索。
class AlbumDetailPage extends ConsumerWidget {
  const AlbumDetailPage({super.key, required this.albumName});

  /// null 表示未知专辑桶。
  final String? albumName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final params = TrackListParams(albumName: albumName, unknownAlbumOnly: albumName == null);
    final asyncTracks = ref.watch(pagedTracksProvider(params));
    final albums = ref.watch(albumsProvider).value ?? const <AlbumSummary>[];
    final album = albums.where((item) => item.name == albumName).firstOrNull;
    final title = albumName ?? l10n.unknownAlbum;
    final artists = album?.artistNames.join('、') ?? '';
    final loaded = asyncTracks.value ?? const <Track>[];
    final tracks = [for (final track in loaded) ImmersiveTrackItem(track: track)];

    return ImmersiveDetailPage(
      title: title,
      paletteFuture: coverPaletteFor(album?.artworkRef)
          .then((stops) => [...stops, immersiveBottomBlack]),
      tracks: tracks,
      heroKey: albumHeroKey,
      playAllKey: albumPlayAllKey,
      multiSelectKey: albumBatchButtonKey,
      searchHint: l10n.albumSearchHint,
      emptyMessage: l10n.noFilterResults,
      numberedRows: true,
      playReason: 'album-detail',
      loadMore: () => ref.read(pagedTracksProvider(params).notifier).loadMore(),
      canLoadMore: () => ref.read(pagedTracksProvider(params).notifier).canLoadMore(),
      header: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 160,
              height: 160,
              color: const Color(0xFF101418),
              child: album?.artworkRef == null
                  ? const MinusicIcon(MinusicIcons.disc, color: Colors.white54, size: 56)
                  : Image.file(
                      File(album!.artworkRef!),
                      width: 160,
                      height: 160,
                      fit: BoxFit.cover,
                      cacheWidth: 480,
                      cacheHeight: 480,
                      errorBuilder: (_, _, _) =>
                          const MinusicIcon(MinusicIcons.disc, color: Colors.white54, size: 56),
                    ),
            ),
          ),
          ImmersiveHeroTitle(title),
          if (artists.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipOval(
                    child: Container(
                      width: 24,
                      height: 24,
                      color: const Color(0xFF101418),
                      child: album?.artworkRef == null
                          ? const MinusicIcon(MinusicIcons.user, color: Colors.white54, size: 14)
                          : Image.file(
                              File(album!.artworkRef!),
                              width: 24,
                              height: 24,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const MinusicIcon(
                                MinusicIcons.user,
                                color: Colors.white54,
                                size: 14,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      artists,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ImmersiveHeroMeta(
            '${l10n.album} · ${l10n.trackCount(album?.trackCount ?? loaded.length)}',
          ),
        ],
      ),
    );
  }
}
