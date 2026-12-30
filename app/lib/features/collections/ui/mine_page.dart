// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
import 'package:minusic/ui/large_title.dart';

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
    final inset = width < 375 ? 16.0 : 18.0;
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
        icon: MinusicIcons.heart,
        title: l10n.mineFavorites,
        countLabel: l10n.trackCount(favorites.value?.length ?? 0),
        detail: favorites.value?.firstOrNull == null
            ? l10n.favoritesEmpty
            : l10n.mineLatestFavorite(favorites.value!.first.title),
        onTap: () => context.push('$prefix/favorites'),
      ),
      _MineCard(
        icon: MinusicIcons.clock,
        title: l10n.mineRecent,
        countLabel: l10n.mineRecentToday(todayCount),
        detail: recent.value?.firstOrNull == null
            ? l10n.recentEmpty
            : '${recent.value!.first.title} · ${recent.value!.first.artistName}',
        onTap: () => context.push('$prefix/recent'),
      ),
      _MineCard(
        icon: MinusicIcons.users,
        title: l10n.artistsTitle,
        countLabel: l10n.mineArtistCount(artists.value?.length ?? 0),
        detail: (artists.value ?? const []).isEmpty
            ? l10n.emptyLibrary
            : artists.value!.take(3).map((artist) => artist.name).join('、'),
        onTap: () => context.push('$prefix/artists'),
      ),
      _MineCard(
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
      child: LargeTitleScrollHost(
        child: Stack(
          children: [
            ListView(
              padding: EdgeInsets.fromLTRB(
                inset,
                12,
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
                          LargeTitleTransform(
                            child: Text(
                              l10n.navMine,
                              style: TextStyle(
                                color: colors.text,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                height: 32 / 24,
                              ),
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
                    Material(
                      color: colors.surface,
                      shape: CircleBorder(side: BorderSide(color: colors.line)),
                      clipBehavior: Clip.antiAlias,
                      child: UiIconButton(
                        plain: true,
                        tooltip: l10n.settingsTitle,
                        semanticLabel: l10n.settingsTitle,
                        icon: MinusicIcons.settings,
                        iconSize: 22,
                        onPressed: () => context.push('$prefix/settings'),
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
                          constraints.maxWidth < 320 ||
                          MediaQuery.textScalerOf(context).scale(1) > 1.3;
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
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LargeTitleNavBar(
                title: l10n.navMine,
                background: colors.background,
                padding: EdgeInsets.symmetric(horizontal: inset),
                style: TextStyle(color: colors.text, fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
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
    required this.onTap,
  });

  final MinusicIconData icon;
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
                  ExcludeSemantics(
                    child: MinusicIcon(MinusicIcons.forward, color: colors.muted, size: 18),
                  ),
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

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon});

  final MinusicIconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: colors.accentSoft, borderRadius: BorderRadius.circular(12)),
      child: MinusicIcon(icon, color: colors.accentFg, size: 22),
    );
  }
}
