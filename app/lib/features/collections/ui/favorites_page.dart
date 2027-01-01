// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/library/ui/immersive_detail_scaffold.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/track_tile.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/haptics.dart';
import 'package:minusic/ui/icons.dart';

/// PAGE-FAVORITES（Spotify 式，2026-12-29 定版）：固定梅子色渐变整屏、
/// 160dp 爱心方砖居中 +「收藏」+「歌单 · X 首」；38dp 播放全部 + 无边框多选；
/// 歌曲行封面缩略图 + 歌名/歌手，不显示时长，固定默认顺序（收藏时间倒序）。
class FavoritesPage extends ConsumerWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final favorites = ref.watch(favoritesProvider);
    final entries = favorites.value ?? const <FavoriteEntry>[];
    final tracks = [
      for (final entry in entries)
        ImmersiveTrackItem(track: entry.toTrack(), tileData: TrackTileData.fromFavorite(entry)),
    ];

    return ImmersiveDetailPage(
      title: l10n.favoritesTitle,
      paletteFuture: Future.value(favoritesPalette),
      tracks: tracks,
      favoritesMode: true,
      keepDefaultOrder: true,
      searchHint: l10n.albumSearchHint,
      emptyMessage: l10n.favoritesEmpty,
      playReason: 'favorites',
      limitNotice: entries.length >= ref.watch(favoriteListLimitProvider)
          ? Padding(
              padding: const EdgeInsets.all(12),
              child: Center(
                child: TextButton(
                  onPressed: () => ref.read(favoriteListLimitProvider.notifier).loadMore(),
                  child: Text(l10n.loadMore),
                ),
              ),
            )
          : null,
      rowTrailing: (item) => Tooltip(
        message: l10n.unfavoriteTrack(item.track.title),
        excludeFromSemantics: true,
        child: UiPressable(
          onTap: () => _unfavorite(ref, item.track.id, item.track.title),
          semanticLabel: l10n.unfavoriteTrack(item.track.title),
          builder: (context, pressed) => SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: MinusicIcon(
                MinusicIcons.heartFilled,
                size: 22,
                color: pressed ? immersiveAccent.withValues(alpha: 0.72) : immersiveAccent,
              ),
            ),
          ),
        ),
      ),
      header: Column(
        children: [
          Container(
            key: const Key('favorites-hero-tile'),
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF9A6484), Color(0xFF5B3A63)],
              ),
              boxShadow: const [
                BoxShadow(color: Color(0x7A000000), blurRadius: 38, offset: Offset(0, 18)),
              ],
            ),
            child: const Center(
              child: MinusicIcon(MinusicIcons.heartFilled, color: Colors.white, size: 64),
            ),
          ),
          ImmersiveHeroTitle(l10n.favoritesTitle),
          ImmersiveHeroMeta('${l10n.minePlaylists} · ${l10n.trackCount(entries.length)}'),
        ],
      ),
    );
  }

  Future<void> _unfavorite(WidgetRef ref, String trackId, String title) async {
    final l10n = AppLocalizations.of(ref.context)!;
    final repository = ref.read(favoriteRepositoryProvider);
    final addedAt = await repository.favoriteAddedAt(trackId);
    await repository.setFavorite(trackId, false);
    AppHaptics.lightImpact();
    ref
        .read(undoControllerProvider.notifier)
        .push(
          UndoAction(
            message: l10n.unfavorited(title),
            revert: () => repository.setFavorite(trackId, true, addedAt: addedAt),
          ),
        );
  }
}
