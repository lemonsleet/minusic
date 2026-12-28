// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/data/classification_service.dart';
import 'package:minusic/features/library/data/preset_genres.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/browse_cards.dart';

double _horizontalInset(BuildContext context) => MediaQuery.sizeOf(context).width < 375 ? 16 : 18;

/// 分类页（PAGE-GENRES）：与流派页共用四宫格封面横卡 CategoryCoverCard，
/// 预置顺序排列、每类去重计数、代表曲名副行（未分类写保留文件原始空标签）。
class GenresPage extends ConsumerWidget {
  const GenresPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final genres = ref.watch(browseGenresProvider);
    final prefix = browseBranchPrefix(context);
    final inset = _horizontalInset(context);
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(inset, 8, inset, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      BackButton(onPressed: () => Navigator.maybePop(context)),
                      Expanded(
                        child: Text(
                          l10n.genresTitle,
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
                  const SizedBox(height: 8),
                  Text(
                    l10n.genresNote,
                    style: TextStyle(color: colors.muted, fontSize: 12, height: 1.5),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
          genres.when(
            loading: () => SliverPadding(
              padding: EdgeInsets.fromLTRB(
                inset,
                8,
                inset,
                122 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              sliver: SliverList.builder(
                itemCount: 6,
                itemBuilder: (_, _) => const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: _CategoryCardSkeleton(),
                ),
              ),
            ),
            error: (_, _) => SliverFillRemaining(
              hasScrollBody: false,
              child: BrowseMessage(
                icon: Icons.error_outline,
                message: l10n.libraryReadFailed,
                actionLabel: l10n.retry,
                onAction: () => ref.invalidate(browseGenresProvider),
              ),
            ),
            data: (items) => items.isEmpty
                ? SliverFillRemaining(
                    hasScrollBody: false,
                    child: BrowseMessage(
                      icon: Icons.label_off_outlined,
                      message: l10n.emptyLibrary,
                    ),
                  )
                : SliverPadding(
                    padding: EdgeInsets.fromLTRB(inset, 8, inset, 0),
                    sliver: SliverList.builder(
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final genre = items[index];
                        final unclassified = genre.id == unclassifiedGenreId;
                        final detail = unclassified
                            ? l10n.unclassifiedShortNote
                            : genre.representativeTitles.join(' · ');
                        return Padding(
                          padding: EdgeInsets.only(
                            bottom: index == items.length - 1
                                ? 122 + MediaQuery.viewPaddingOf(context).bottom
                                : 12,
                          ),
                          child: CategoryCoverCard(
                            title: unclassified ? l10n.unknownGenre : genre.name,
                            countLabel: l10n.distinctTrackCount(genre.trackCount),
                            detail: detail,
                            artworkRefs: genre.artworkRefs,
                            onTap: () =>
                                context.push('$prefix/genres/${Uri.encodeComponent(genre.id)}'),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _CategoryCardSkeleton extends StatelessWidget {
  const _CategoryCardSkeleton();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(height / 2),
      ),
    );
    return ExcludeSemantics(
      child: Container(
        height: 88,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.line),
        ),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: colors.accentSoft,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  bar(110, 15),
                  const SizedBox(height: 5),
                  bar(72, 12),
                  const SizedBox(height: 4),
                  bar(140, 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
