// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/browse_cards.dart';

export 'album_detail_page.dart'
    show AlbumDetailPage, albumHeroKey, albumPlayAllKey, albumBatchButtonKey;

double _horizontalInset(BuildContext context) => MediaQuery.sizeOf(context).width < 375 ? 16 : 18;

/// 专辑页（docs/design v1.11.0 PAGE-ALBUMS）：去卡片圆图网格，
/// 120dp 圆形封面 + 正下方居中专辑名（14/600），未知专辑置后。
class AlbumsPage extends ConsumerWidget {
  const AlbumsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final albums = ref.watch(albumsProvider);
    final prefix = browseBranchPrefix(context);
    final inset = _horizontalInset(context);
    final singleColumn =
        MediaQuery.sizeOf(context).width - inset * 2 < 320 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final columns = singleColumn ? 1 : 2;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(inset, 8, inset, 0),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  BackButton(onPressed: () => Navigator.maybePop(context)),
                  Expanded(
                    child: Text(
                      l10n.albumsTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: albums.maybeWhen(
                data: (items) => Padding(
                  padding: EdgeInsets.symmetric(horizontal: inset),
                  child: Text(
                    l10n.albumsNote(items.length),
                    style: TextStyle(color: colors.muted, fontSize: 12, height: 1.5),
                  ),
                ),
                orElse: () => const SizedBox(height: 20),
              ),
            ),
          ),
          albums.when(
            loading: () => SliverPadding(
              padding: EdgeInsets.fromLTRB(inset, 12, inset, 122),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => const CircleBrowseSkeleton(),
                  childCount: 6,
                ),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 20,
                  crossAxisSpacing: 12,
                  mainAxisExtent: CircleBrowseItem.itemExtentFor(context),
                ),
              ),
            ),
            error: (_, _) => SliverFillRemaining(
              hasScrollBody: false,
              child: BrowseMessage(
                icon: Icons.error_outline,
                message: l10n.libraryReadFailed,
                actionLabel: l10n.retry,
                onAction: () => ref.invalidate(albumsProvider),
              ),
            ),
            data: (items) => items.isEmpty
                ? SliverFillRemaining(
                    hasScrollBody: false,
                    child: BrowseMessage(icon: Icons.album_outlined, message: l10n.emptyLibrary),
                  )
                : SliverPadding(
                    padding: EdgeInsets.fromLTRB(inset, 20, inset, 122),
                    sliver: SliverGrid.builder(
                      itemCount: items.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 20,
                        crossAxisSpacing: 12,
                        mainAxisExtent: CircleBrowseItem.itemExtentFor(context),
                      ),
                      itemBuilder: (context, index) {
                        final album = items[index];
                        final title = album.name ?? l10n.unknownAlbum;
                        final location = album.name == null
                            ? '$prefix/albums/unknown'
                            : '$prefix/albums/name/${Uri.encodeComponent(album.name!)}';
                        return CircleBrowseItem(
                          title: title,
                          artworkRef: album.artworkRef,
                          semanticLabel: '$title，${l10n.trackCount(album.trackCount)}',
                          onTap: () => context.push(location),
                        );
                      },
                    ),
                  ),
          ),
          SliverToBoxAdapter(child: SizedBox(height: MediaQuery.viewPaddingOf(context).bottom)),
        ],
      ),
    );
  }
}
