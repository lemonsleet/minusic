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
    final activeGenres = (genres.value ?? const []).where((genre) => genre.trackCount > 0).toList();
    final activeTagGenres = (tagGenres.value ?? const [])
        .where((genre) => !genre.isUntagged)
        .toList();
    final playlistItems = playlists.value ?? const [];
    final playlistTrackTotal = playlistItems.fold<int>(0, (sum, item) => sum + item.itemCount);

    final cards = <Widget>[
      _MineCard(
        icon: Icons.favorite_outline,
        title: l10n.mineFavorites,
        countLabel: favorites.isLoading ? '…' : l10n.trackCount(favorites.value?.length ?? 0),
        detail: favorites.value?.firstOrNull == null
            ? l10n.favoritesEmpty
            : l10n.mineLatestFavorite(favorites.value!.first.title),
        onTap: () => context.push('$prefix/favorites'),
      ),
      _MineCard(
        icon: Icons.schedule_outlined,
        title: l10n.mineRecent,
        countLabel: recent.isLoading ? '…' : l10n.mineRecentToday(todayCount),
        detail: recent.value?.firstOrNull == null
            ? l10n.recentEmpty
            : '${recent.value!.first.title} · ${recent.value!.first.artistName}',
        onTap: () => context.push('$prefix/recent'),
      ),
      _MineCard(
        icon: Icons.folder_outlined,
        title: l10n.genresTitle,
        countLabel: genres.isLoading ? '…' : l10n.mineCategoryCount(activeGenres.length),
        detail: activeGenres.isEmpty
            ? l10n.genresUnclassifiedNote
            : activeGenres.take(3).map((genre) => genre.name).join('、'),
        onTap: () => context.push('$prefix/genres'),
      ),
      _MineCard(
        icon: Icons.label_outline,
        title: l10n.tagGenresTitle,
        countLabel: tagGenres.isLoading ? '…' : l10n.mineTagGenreCount(activeTagGenres.length),
        detail: activeTagGenres.isEmpty
            ? l10n.untaggedGenreNote
            : activeTagGenres.take(3).map((genre) => genre.name).join('、'),
        onTap: () => context.push('$prefix/tag-genres'),
      ),
      _MineCard(
        icon: Icons.people_outline,
        title: l10n.artistsTitle,
        countLabel: artists.isLoading ? '…' : l10n.mineArtistCount(artists.value?.length ?? 0),
        detail: (artists.value ?? const []).isEmpty
            ? l10n.emptyLibrary
            : artists.value!.take(3).map((artist) => artist.name).join('、'),
        onTap: () => context.push('$prefix/artists'),
      ),
      _MineCard(
        icon: Icons.album_outlined,
        title: l10n.albumsTitle,
        countLabel: albums.isLoading ? '…' : l10n.mineAlbumCount(albums.value?.length ?? 0),
        detail: (albums.value ?? const []).isEmpty
            ? l10n.emptyLibrary
            : albums.value!
                  .take(2)
                  .map((album) => album.name ?? l10n.unknownAlbum)
                  .join('、'),
        onTap: () => context.push('$prefix/albums'),
      ),
    ];

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 122 + MediaQuery.viewPaddingOf(context).bottom),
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
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(l10n.mineSubtitle, style: TextStyle(color: colors.muted, fontSize: 14)),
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
          LayoutBuilder(
            builder: (context, constraints) {
              final singleColumn =
                  constraints.maxWidth < 320 || MediaQuery.textScalerOf(context).scale(1) > 1.3;
              if (singleColumn) {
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
            countLabel: playlists.isLoading
                ? '…'
                : l10n.minePlaylistSummary(playlistItems.length, playlistTrackTotal),
            detail: playlistItems.isEmpty
                ? l10n.playlistsEmpty
                : l10n.mineLatestPlaylist(playlistItems.first.name),
            onTap: () => context.push('$prefix/playlists'),
          ),
        ],
      ),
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
    return Semantics(
      button: true,
      label: '$title，$countLabel，$detail',
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 144),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _IconTile(icon: icon),
                    const Spacer(),
                    Icon(Icons.chevron_right, color: colors.muted, size: 20),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.text,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      countLabel,
                      style: TextStyle(
                        color: colors.accent,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: colors.muted, fontSize: 13),
                ),
              ],
            ),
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
    required this.onTap,
  });

  final String title;
  final String countLabel;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Semantics(
      button: true,
      label: '$title，$countLabel，$detail',
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 104),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.line),
            ),
            child: Row(
              children: [
                const _IconTile(icon: Icons.queue_music_outlined),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: colors.text,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            countLabel,
                            style: TextStyle(
                              color: colors.accent,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: colors.muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: colors.muted, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: colors.accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: colors.accent, size: 24),
    );
  }
}
