// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/browse_cards.dart';

double _horizontalInset(BuildContext context) => MediaQuery.sizeOf(context).width < 375 ? 16 : 18;

/// 歌手页（PAGE-ARTISTS）：与专辑页完全相同的去卡片圆图网格模板。
class ArtistsPage extends ConsumerWidget {
  const ArtistsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final artists = ref.watch(artistsProvider(''));
    final prefix = browseBranchPrefix(context);
    final inset = _horizontalInset(context);
    final singleColumn =
        MediaQuery.sizeOf(context).width - inset * 2 < 320 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final columns = singleColumn ? 1 : 2;
    final extent = CircleBrowseItem.itemExtentFor(context);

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
                      l10n.artistsTitle,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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
              padding: EdgeInsets.fromLTRB(inset, 8, inset, 0),
              child: artists.maybeWhen(
                data: (items) => Text(
                  l10n.artistsNote(items.length),
                  style: TextStyle(color: colors.muted, fontSize: 12, height: 1.5),
                ),
                orElse: () => const SizedBox(height: 18),
              ),
            ),
          ),
          artists.when(
            loading: () => SliverPadding(
              padding: EdgeInsets.fromLTRB(
                inset,
                16,
                inset,
                122 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => const CircleBrowseSkeleton(),
                  childCount: 6,
                ),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 20,
                  crossAxisSpacing: 12,
                  mainAxisExtent: extent,
                ),
              ),
            ),
            error: (_, _) => SliverFillRemaining(
              hasScrollBody: false,
              child: BrowseMessage(
                icon: Icons.error_outline,
                message: l10n.libraryReadFailed,
                actionLabel: l10n.retry,
                onAction: () => ref.invalidate(artistsProvider('')),
              ),
            ),
            data: (items) => items.isEmpty
                ? SliverFillRemaining(
                    hasScrollBody: false,
                    child: BrowseMessage(
                      icon: Icons.person_off_outlined,
                      message: l10n.emptyLibrary,
                    ),
                  )
                : SliverPadding(
                    padding: EdgeInsets.fromLTRB(inset, 16, inset, 0),
                    sliver: SliverGrid.builder(
                      itemCount: items.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 20,
                        crossAxisSpacing: 12,
                        mainAxisExtent: extent,
                      ),
                      itemBuilder: (context, index) {
                        final artist = items[index];
                        final title = artist.name.trim().isEmpty ? l10n.unknownArtist : artist.name;
                        return CircleBrowseItem(
                          title: title,
                          artworkRef: artist.artworkRef,
                          placeholderIcon: Icons.person_outline,
                          semanticLabel: '$title，${l10n.trackCount(artist.trackCount)}',
                          onTap: () =>
                              context.push('$prefix/artists/${Uri.encodeComponent(artist.id)}'),
                        );
                      },
                    ),
                  ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(height: 122 + MediaQuery.viewPaddingOf(context).bottom),
          ),
        ],
      ),
    );
  }
}
