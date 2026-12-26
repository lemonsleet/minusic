import 'dart:io';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/collections/data/history_repository.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/library/data/classification_service.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/app_surface_card.dart';

final _playlistCoversProvider = FutureProvider<List<String?>>((ref) async {
  final playlists = ref.watch(playlistsProvider).value ?? const <PlaylistSummary>[];
  if (playlists.isEmpty) return const <String?>[];
  final items = await ref.read(playlistRepositoryProvider).watchItems(playlists.first.id).first;
  return items.take(3).map((item) => item.artworkRef).toList();
});

/// “我的”页（docs/design v1.11.0 PAGE-MINE）：2-2-2-1 卡片布局，
/// 收藏、最近播放 / 分类、流派 / 歌手、专辑 / 通栏歌单，均为真实数据与跳转。
class MinePage extends ConsumerWidget {
  const MinePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final favorites = ref.watch(favoritesProvider);
    final recent = ref.watch(recentProvider);
    final playlists = ref.watch(playlistsProvider);
    final genres = ref.watch(browseGenresProvider);
    final tagGenres = ref.watch(tagGenresProvider);
    final artists = ref.watch(artistsProvider(''));
    final albums = ref.watch(albumsProvider);
    final prefix = GoRouterState.of(context).uri.path.startsWith('/mine') ? '/mine' : '/library';
    final width = MediaQuery.sizeOf(context).width;
    final inset = width < 375 ? 16.0 : 18.0;
    final singleColumn = width - inset * 2 < 320 || MediaQuery.textScalerOf(context).scale(1) > 1.3;

    final loading =
        favorites.isLoading ||
        recent.isLoading ||
        playlists.isLoading ||
        genres.isLoading ||
        tagGenres.isLoading ||
        artists.isLoading ||
        albums.isLoading;

    final now = DateTime.now();
    final todayCount =
        recent.value
            ?.where(
              (entry) =>
                  entry.playedAt.year == now.year &&
                  entry.playedAt.month == now.month &&
                  entry.playedAt.day == now.day,
            )
            .length ??
        0;
    final activeGenres = (genres.value ?? const []).where((g) => g.trackCount > 0).toList();
    final tagGenreItems = tagGenres.value ?? const [];
    // 与流派页可见卡片数保持一致（包含「未标注」虚拟桶，仅在存在未标注曲目时出现）。
    final namedTagGenres = tagGenreItems.where((g) => !g.isUntagged).toList();
    final playlistItems = playlists.value ?? const [];
    final playlistTrackTotal = playlistItems.fold<int>(0, (sum, item) => sum + item.itemCount);
    final playlistCovers = ref.watch(_playlistCoversProvider).value ?? const <String?>[];

    final cards = <Widget>[
      _MineCard(
        icon: Icons.favorite_outline,
        title: l10n.mineFavorites,
        countLabel: l10n.trackCount(favorites.value?.length ?? 0),
        detail: favorites.value?.firstOrNull == null
            ? l10n.favoritesEmpty
            : l10n.mineLatestFavorite(favorites.value!.first.title),
        onTap: () => context.push('$prefix/favorites'),
      ),
      _MineCard(
        icon: Icons.schedule_outlined,
        title: l10n.mineRecent,
        countLabel: l10n.mineRecentToday(todayCount),
        detail: recent.value?.firstOrNull == null
            ? l10n.recentEmpty
            : '${recent.value!.first.title} · ${recent.value!.first.artistName}',
        onTap: () => context.push('$prefix/recent'),
      ),
      _MineCard(
        icon: Icons.folder_outlined,
        title: l10n.genresTitle,
        countLabel: l10n.mineCategoryCount(activeGenres.length),
        detail: activeGenres.isEmpty
            ? l10n.genresUnclassifiedNote
            : activeGenres.take(3).map((genre) => genre.name).join('、'),
        onTap: () => context.push('$prefix/genres'),
      ),
      _MineCard(
        icon: Icons.label_outline,
        title: l10n.tagGenresTitle,
        countLabel: l10n.mineTagGenreCount(tagGenreItems.length),
        detail: namedTagGenres.isEmpty
            ? l10n.untaggedGenreNote
            : namedTagGenres.take(3).map((genre) => genre.name).join('、'),
        onTap: () => context.push('$prefix/tag-genres'),
      ),
      _MineCard(
        icon: Icons.people_outline,
        title: l10n.artistsTitle,
        countLabel: l10n.mineArtistCount(artists.value?.length ?? 0),
        detail: (artists.value ?? const []).isEmpty
            ? l10n.emptyLibrary
            : artists.value!.take(3).map((artist) => artist.name).join('、'),
        onTap: () => context.push('$prefix/artists'),
      ),
      _MineCard(
        icon: Icons.album_outlined,
        title: l10n.albumsTitle,
        countLabel: l10n.mineAlbumCount(albums.value?.length ?? 0),
        detail: (albums.value ?? const []).isEmpty
            ? l10n.emptyLibrary
            : albums.value!.take(2).map((album) => album.name ?? l10n.unknownAlbum).join('、'),
        onTap: () => context.push('$prefix/albums'),
      ),
    ];

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          inset,
          12,
          inset,
          122 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.navMine,
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        height: 32 / 24,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      loading ? l10n.mineLoadingSubtitle : l10n.mineSubtitle,
                      style: TextStyle(color: colors.muted, fontSize: 14),
                    ),
                  ],
                ),
              ),
              Semantics(
                label: l10n.settingsTitle,
                container: true,
                child: Material(
                  color: colors.surface,
                  shape: CircleBorder(side: BorderSide(color: colors.line)),
                  child: IconButton(
                    tooltip: l10n.settingsTitle,
                    icon: Icon(Icons.settings_outlined, color: colors.text),
                    onPressed: () => context.push('$prefix/settings'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (loading)
            _MineSkeleton(singleColumn: singleColumn)
          else ...[
            LayoutBuilder(
              builder: (context, constraints) {
                final single =
                    constraints.maxWidth < 320 || MediaQuery.textScalerOf(context).scale(1) > 1.3;
                if (single) {
                  return Column(
                    children: [
                      for (final card in cards) ...[card, const SizedBox(height: 12)],
                    ],
                  );
                }
                return Column(
                  children: [
                    for (var i = 0; i < cards.length; i += 2) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: cards[i]),
                          const SizedBox(width: 12),
                          Expanded(child: cards[i + 1]),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                );
              },
            ),
            _PlaylistCard(
              title: l10n.minePlaylists,
              countLabel: l10n.minePlaylistSummary(playlistItems.length, playlistTrackTotal),
              detail: playlistItems.isEmpty
                  ? l10n.playlistsEmpty
                  : l10n.mineLatestPlaylist(playlistItems.first.name),
              artworkRefs: playlistCovers,
              onTap: () => context.push('$prefix/playlists'),
            ),
          ],
        ],
      ),
    );
  }
}

class _MineSkeleton extends StatelessWidget {
  const _MineSkeleton({required this.singleColumn});

  final bool singleColumn;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    Widget box(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(color: colors.accentSoft, borderRadius: BorderRadius.circular(8)),
    );
    final skeletonCard = AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        height: 112,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [box(40, 40), box(72, 16), box(96, 12)],
        ),
      ),
    );
    final wideSkeleton = AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        height: 72,
        child: Row(
          children: [
            box(40, 40),
            const SizedBox(width: 14),
            Expanded(child: box(double.infinity, 14)),
          ],
        ),
      ),
    );
    if (singleColumn) {
      return Column(
        children: [
          for (var i = 0; i < 6; i++) ...[skeletonCard, const SizedBox(height: 12)],
          wideSkeleton,
        ],
      );
    }
    return Column(
      children: [
        for (var i = 0; i < 3; i++) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: skeletonCard),
              const SizedBox(width: 12),
              Expanded(child: skeletonCard),
            ],
          ),
          const SizedBox(height: 12),
        ],
        wideSkeleton,
      ],
    );
  }
}

class _MineCard extends StatelessWidget {
  const _MineCard({
    required this.icon,
    required this.title,
    required this.countLabel,
    required this.detail,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String countLabel;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
    final titleText = Text(
      title,
      maxLines: largeText ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: colors.text, fontSize: 16, fontWeight: FontWeight.w700),
    );
    final countText = Text(
      countLabel,
      style: TextStyle(color: colors.accentFg, fontSize: 12, fontWeight: FontWeight.w600),
    );
    return Semantics(
      button: true,
      label: '$title，$countLabel，$detail',
      child: AppSurfaceCard(
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 112),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  _IconBadge(icon: icon),
                  const Spacer(),
                  ExcludeSemantics(child: Icon(Icons.chevron_right, color: colors.muted, size: 20)),
                ],
              ),
              const SizedBox(height: 14),
              if (largeText)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [titleText, const SizedBox(height: 4), countText],
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(child: titleText),
                    const SizedBox(width: 8),
                    countText,
                  ],
                ),
              const SizedBox(height: 4),
              Text(
                detail,
                maxLines: largeText ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: colors.muted, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaylistCard extends StatelessWidget {
  const _PlaylistCard({
    required this.title,
    required this.countLabel,
    required this.detail,
    required this.artworkRefs,
    required this.onTap,
  });

  final String title;
  final String countLabel;
  final String detail;
  final List<String?> artworkRefs;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
    return Semantics(
      button: true,
      label: '$title，$countLabel，$detail',
      child: AppSurfaceCard(
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Row(
            children: [
              const _IconBadge(icon: Icons.queue_music_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: largeText ? 2 : 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.text,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          countLabel,
                          style: TextStyle(
                            color: colors.accentFg,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: colors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (!largeText) ...[
                const SizedBox(width: 8),
                _StackedCovers(artworkRefs: artworkRefs),
              ],
              ExcludeSemantics(child: Icon(Icons.chevron_right, color: colors.muted, size: 20)),
            ],
          ),
        ),
      ),
    );
  }
}

class _StackedCovers extends StatelessWidget {
  const _StackedCovers({required this.artworkRefs});

  final List<String?> artworkRefs;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return ExcludeSemantics(
      child: SizedBox(
        width: 62,
        height: 32,
        child: Stack(
          children: [
            for (var i = 0; i < 3; i++)
              Positioned(
                left: i * 15,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colors.surface, width: 1.5),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: i < artworkRefs.length && artworkRefs[i] != null
                      ? Image.file(
                          File(artworkRefs[i]!),
                          fit: BoxFit.cover,
                          cacheWidth: 64,
                          cacheHeight: 64,
                          errorBuilder: (_, _, _) =>
                              Icon(Icons.album_outlined, size: 16, color: colors.accentFg),
                        )
                      : Icon(Icons.album_outlined, size: 16, color: colors.accentFg),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: colors.accentSoft, borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, color: colors.accentFg, size: 22),
    );
  }
}
