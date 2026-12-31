// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/ui/haptics.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/collections/data/history_repository.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/collections/ui/playlist_widgets.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/app_surface_card.dart';
import 'package:minusic/shared/widgets/bottom_clearance.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/icons.dart';

/// “我的”页（v1.13 §2.4 PAGE-MINE）：收藏、最近播放、歌手、专辑 4 张小卡，
/// 其后是内嵌的「歌单」列表区（零歌单空态 + 新建 CTA），均为真实数据与跳转。
class MinePage extends ConsumerWidget {
  const MinePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final favorites = ref.watch(favoritesProvider);
    final recent = ref.watch(recentProvider);
    final playlists = ref.watch(playlistsProvider);
    final artists = ref.watch(artistsProvider(''));
    final albums = ref.watch(albumsProvider);
    final prefix = GoRouterState.of(context).uri.path.startsWith('/mine') ? '/mine' : '/library';
    final width = MediaQuery.sizeOf(context).width;
    final inset = width < 375 ? 16.0 : 22.0;
    final singleColumn = width - inset * 2 < 320 || MediaQuery.textScalerOf(context).scale(1) > 1.3;

    final loading =
        favorites.isLoading ||
        recent.isLoading ||
        playlists.isLoading ||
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

    final cards = <Widget>[
      _MineCard(
        tone: const Color(0xffab7278),
        onPlay: favorites.value?.isNotEmpty != true
            ? null
            : () async {
                AppHaptics.mediumImpact();
                final entries = await ref
                    .read(favoriteRepositoryProvider)
                    .watchFavoriteTracks(limit: 2147483647)
                    .first;
                if (!context.mounted || entries.isEmpty) return;
                await launchPlaybackFromTracks(
                  context,
                  tracks: entries.map((e) => e.toTrack()).toList(),
                  trackId: entries.first.trackId,
                  reason: 'favorites',
                  playAll: true,
                );
              },
        icon: MinusicIcons.heart,
        title: l10n.mineFavorites,
        countLabel: l10n.trackCount(favorites.value?.length ?? 0),
        detail: favorites.value?.firstOrNull == null
            ? l10n.favoritesEmpty
            : l10n.mineLatestFavorite(favorites.value!.first.title),
        onTap: () => context.push('$prefix/favorites'),
      ),
      _MineCard(
        tone: const Color(0xffad8b5f),
        icon: MinusicIcons.clock,
        title: l10n.mineRecent,
        countLabel: l10n.mineRecentToday(todayCount),
        detail: recent.value?.firstOrNull == null
            ? l10n.recentEmpty
            : '${recent.value!.first.title} · ${recent.value!.first.artistName}',
        onTap: () => context.push('$prefix/recent'),
      ),
      _MineCard(
        tone: const Color(0xff619695),
        icon: MinusicIcons.users,
        title: l10n.artistsTitle,
        countLabel: l10n.mineArtistCount(artists.value?.length ?? 0),
        detail: (artists.value ?? const []).isEmpty
            ? l10n.emptyLibrary
            : artists.value!.take(3).map((artist) => artist.name).join('、'),
        onTap: () => context.push('$prefix/artists'),
      ),
      _MineCard(
        tone: const Color(0xff8785aa),
        icon: MinusicIcons.disc,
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
          21,
          inset,
          bottomContentInset(context, discVisible: true),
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
                        fontSize: 28,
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
              UiIconButton(
                plain: true,
                tooltip: l10n.settingsTitle,
                semanticLabel: l10n.settingsTitle,
                icon: MinusicIcons.settings,
                iconSize: 22,
                onPressed: () => context.push('$prefix/settings'),
              ),
            ],
          ),
          const SizedBox(height: 28),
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
            const MinePlaylistSection(),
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
          for (var i = 0; i < 4; i++) ...[skeletonCard, const SizedBox(height: 12)],
          wideSkeleton,
        ],
      );
    }
    return Column(
      children: [
        for (var i = 0; i < 2; i++) ...[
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
    required this.tone,
    this.onPlay,
    required this.onTap,
  });

  final MinusicIconData icon;
  final String title;
  final String countLabel;
  final String detail;
  final Color tone;
  final VoidCallback? onPlay;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return AppSurfaceCard(
      radius: 18,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          UiPressable(
            onTap: onTap,
            semanticLabel: '$title，$countLabel，$detail',
            builder: (context, pressed) => Container(
              constraints: const BoxConstraints(minHeight: 94),
              padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
              child: Row(
                children: [
                  Flexible(
                    flex: 10,
                    child: FittedBox(
                      child: SizedBox(
                        width: 75,
                        height: 58,
                        child: Stack(
                          alignment: Alignment.centerLeft,
                          children: [
                            for (final (offset, size, angle, strength) in [
                              (26.0, 46.0, .14, .30),
                              (14.0, 50.0, .07, .14),
                              (0.0, 56.0, 0.0, 0.0),
                            ])
                              Positioned(
                                left: offset,
                                child: Transform.rotate(
                                  angle: angle,
                                  child: Container(
                                    width: size,
                                    height: size,
                                    decoration: BoxDecoration(
                                      color: Color.lerp(tone, const Color(0xff172a30), strength),
                                      borderRadius: BorderRadius.circular(offset == 0 ? 14 : 11),
                                      boxShadow: offset == 0
                                          ? const [
                                              BoxShadow(
                                                color: Color(0x20091d26),
                                                blurRadius: 12,
                                                offset: Offset(2, 5),
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: offset == 0
                                        ? MinusicIcon(icon, size: 24, color: Colors.white)
                                        : null,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 9,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 17,
                            height: 1.3,
                            fontWeight: FontWeight.w700,
                            color: colors.text,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Padding(
                          padding: EdgeInsets.only(right: onPlay == null ? 0 : 25),
                          child: Text(
                            countLabel,
                            style: TextStyle(fontSize: 14, color: colors.muted),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (onPlay != null)
            Positioned(
              right: 0,
              bottom: 6,
              child: UiIconButton(
                key: const Key('favorites-play-now'),
                plain: true,
                icon: MinusicIcons.playFilled,
                iconSize: 19,
                semanticLabel: AppLocalizations.of(context)!.playlistPlayAll,
                onPressed: onPlay,
              ),
            ),
        ],
      ),
    );
  }
}
