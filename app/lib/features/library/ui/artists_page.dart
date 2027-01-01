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

/// 歌手页（PAGE-ARTISTS，2026-12-29 B 画廊网格定版）：大标题左对齐 +
/// 「共 X 位歌手」副标题 + 右上角搜索；三列 84dp 圆图 + 居中歌手名 + 歌曲数。
class ArtistsPage extends ConsumerStatefulWidget {
  const ArtistsPage({super.key});

  @override
  ConsumerState<ArtistsPage> createState() => _ArtistsState();
}

class _ArtistsState extends ConsumerState<ArtistsPage> with BrowseSearch<ArtistsPage> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final artists = ref.watch(artistsProvider(query));
    final prefix = browseBranchPrefix(context);
    final inset = browseHorizontalInset(context);
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final columns = largeText ? 2 : 3;
    final extent = ArtistBrowseItem.itemExtentFor(context);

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
                    Padding(
                      padding: const EdgeInsets.only(left: 0),
                      child: BrowseIconButton(
                        icon: MinusicIcons.back,
                        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                        onPressed: () => Navigator.maybePop(context),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            l10n.artistsTitle,
                            style: TextStyle(
                              color: colors.text,
                              fontSize: 28,
                              height: 1.25,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          artists.maybeWhen(
                            data: (items) => Text(
                              l10n.mineArtistCount(items.length),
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
            artists.when(
              loading: () => SliverPadding(
                padding: EdgeInsets.fromLTRB(inset, 18, inset, 0),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => const ArtistBrowseSkeleton(),
                    childCount: 6,
                  ),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: 22,
                    crossAxisSpacing: 12,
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
                  onAction: () => ref.invalidate(artistsProvider(query)),
                ),
              ),
              data: (items) => items.isEmpty
                  ? SliverFillRemaining(
                      hasScrollBody: false,
                      child: BrowseMessage(icon: MinusicIcons.userX, message: l10n.emptyLibrary),
                    )
                  : SliverPadding(
                      padding: EdgeInsets.fromLTRB(inset, 18, inset, 0),
                      sliver: SliverGrid.builder(
                        itemCount: items.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisSpacing: 22,
                          crossAxisSpacing: 12,
                          mainAxisExtent: extent,
                        ),
                        itemBuilder: (context, index) {
                          final artist = items[index];
                          final title = artist.name.trim().isEmpty
                              ? l10n.unknownArtist
                              : artist.name;
                          return ArtistBrowseItem(
                            title: title,
                            trackCountLabel: l10n.trackCount(artist.trackCount),
                            artworkRef: artist.artworkRef,
                            semanticLabel: '$title，${l10n.trackCount(artist.trackCount)}',
                            onTap: () =>
                                context.push('$prefix/artists/${Uri.encodeComponent(artist.id)}'),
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
