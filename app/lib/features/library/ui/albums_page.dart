// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/features/library/ui/browse_search.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/browse_cards.dart';
import 'package:minusic/shared/widgets/bottom_clearance.dart';
import 'package:minusic/ui/icons.dart';

export 'album_detail_page.dart'
    show AlbumDetailPage, albumHeroKey, albumPlayAllKey, albumBatchButtonKey;

/// 专辑页（PAGE-ALBUMS，2026-12-29 B 画廊网格定版）：大标题左对齐 +
/// 「共 X 张专辑」副标题 + 右上角搜索；两列方形封面圆角 18dp + 左对齐专辑名
/// +「歌手 · X 首」小字。
class AlbumsPage extends ConsumerStatefulWidget {
  const AlbumsPage({super.key});

  @override
  ConsumerState<AlbumsPage> createState() => _AlbumsState();
}

class _AlbumsState extends ConsumerState<AlbumsPage> with BrowseSearch<AlbumsPage> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final albums = ref
        .watch(albumsProvider)
        .whenData(
          (all) => query.isEmpty
              ? all
              : all
                    .where(
                      (album) => [
                        album.name ?? l10n.unknownAlbum,
                        ...album.artistNames,
                      ].any((text) => text.toLowerCase().contains(query.toLowerCase())),
                    )
                    .toList(),
        );
    final prefix = browseBranchPrefix(context);
    final inset = browseHorizontalInset(context);
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final columns = largeText ? 1 : 2;
    final columnWidth =
        (MediaQuery.sizeOf(context).width - inset * 2 - (columns - 1) * 14) / columns;
    final extent = AlbumBrowseItem.itemExtentFor(context, columnWidth);

    return withSearch(
      context,
      CustomScrollView(
        key: PageStorageKey('${widget.runtimeType}-$searching'),
        slivers: [
          if (!searching)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(inset, 8, inset, 0),
              sliver: SliverToBoxAdapter(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BrowseIconButton(
                      icon: MinusicIcons.back,
                      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            l10n.albumsTitle,
                            style: TextStyle(
                              color: colors.text,
                              fontSize: 28,
                              height: 1.25,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          albums.maybeWhen(
                            data: (items) => Text(
                              l10n.mineAlbumCount(items.length),
                              style: TextStyle(color: colors.muted, fontSize: 13),
                            ),
                            orElse: () => const SizedBox(height: 18),
                          ),
                        ],
                      ),
                    ),
                    BrowseIconButton(
                      icon: MinusicIcons.search,
                      tooltip: l10n.searchTitle,
                      onPressed: openSearch,
                    ),
                  ],
                ),
              ),
            ),
          if (!searching || query.isNotEmpty)
            albums.when(
              loading: () => SliverPadding(
                padding: EdgeInsets.fromLTRB(inset, 18, inset, 0),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => const AlbumBrowseSkeleton(),
                    childCount: 4,
                  ),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: 22,
                    crossAxisSpacing: 14,
                    mainAxisExtent: extent,
                  ),
                ),
              ),
              error: (_, _) => SliverFillRemaining(
                hasScrollBody: false,
                child: BrowseMessage(
                  icon: MinusicIcons.circleAlert,
                  message: l10n.libraryReadFailed,
                  actionLabel: l10n.retry,
                  onAction: () => ref.invalidate(albumsProvider),
                ),
              ),
              data: (items) => items.isEmpty
                  ? SliverFillRemaining(
                      hasScrollBody: false,
                      child: BrowseMessage(icon: MinusicIcons.disc, message: l10n.emptyLibrary),
                    )
                  : SliverPadding(
                      padding: EdgeInsets.fromLTRB(inset, 18, inset, 0),
                      sliver: SliverGrid.builder(
                        itemCount: items.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisSpacing: 22,
                          crossAxisSpacing: 14,
                          mainAxisExtent: extent,
                        ),
                        itemBuilder: (context, index) {
                          final album = items[index];
                          final title = album.name ?? l10n.unknownAlbum;
                          final artists = album.artistNames.join('、');
                          final location = album.name == null
                              ? '$prefix/albums/unknown'
                              : '$prefix/albums/name/${Uri.encodeComponent(album.name!)}';
                          return AlbumBrowseItem(
                            title: title,
                            metaLabel:
                                '${artists.isEmpty ? l10n.unknownArtist : artists} · '
                                '${l10n.trackCount(album.trackCount)}',
                            artworkRef: album.artworkRef,
                            semanticLabel: '$title，${l10n.trackCount(album.trackCount)}',
                            onTap: () => context.push(location),
                          );
                        },
                      ),
                    ),
            ),
          SliverToBoxAdapter(
            child: SizedBox(height: bottomContentInset(context, discVisible: true)),
          ),
        ],
      ),
    );
  }
}
