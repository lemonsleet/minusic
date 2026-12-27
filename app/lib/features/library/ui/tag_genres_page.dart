// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/filtered_tracks_page.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/browse_cards.dart';

double _horizontalInset(BuildContext context) => MediaQuery.sizeOf(context).width < 375 ? 16 : 18;

/// 流派页（docs/design v1.11.0 PAGE-TAG-GENRES）：与分类页同款四宫格横卡，
/// 数据来自原始流派标签，只读、多值分别计数，未标注置后。
class TagGenresPage extends ConsumerWidget {
  const TagGenresPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final genres = ref.watch(tagGenresProvider);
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
                          l10n.tagGenresTitle,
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
                  const SizedBox(height: 8),
                  Text(
                    l10n.tagGenresNote,
                    style: TextStyle(color: colors.muted, fontSize: 12, height: 1.5),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          genres.when(
            loading: () => SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: inset),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: _TagGenreSkeleton(),
                  ),
                  childCount: 6,
                ),
              ),
            ),
            error: (_, _) => SliverFillRemaining(
              hasScrollBody: false,
              child: BrowseMessage(
                icon: Icons.error_outline,
                message: l10n.libraryReadFailed,
                actionLabel: l10n.retry,
                onAction: () => ref.invalidate(tagGenresProvider),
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
                    padding: EdgeInsets.fromLTRB(inset, 0, inset, 122),
                    sliver: SliverList.builder(
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final genre = items[index];
                        final title = genre.isUntagged ? l10n.untaggedGenre : genre.name;
                        final detail = genre.isUntagged
                            ? l10n.untaggedGenreNote
                            : genre.representativeTitles.join(' · ');
                        return Padding(
                          padding: EdgeInsets.only(
                            bottom: index == items.length - 1
                                ? MediaQuery.viewPaddingOf(context).bottom
                                : 12,
                          ),
                          child: CategoryCoverCard(
                            title: title,
                            countLabel: l10n.distinctTrackCount(genre.trackCount),
                            detail: detail,
                            artworkRefs: genre.artworkRefs,
                            onTap: () =>
                                context.push('$prefix/tag-genres/${Uri.encodeComponent(genre.id)}'),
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

class TagGenreDetailPage extends ConsumerWidget {
  const TagGenreDetailPage({super.key, required this.tagId});

  final String tagId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final genres = ref.watch(tagGenresProvider).value ?? const <TagGenreSummary>[];
    final genre = genres.where((item) => item.id == tagId).firstOrNull;
    final untagged = tagId == untaggedGenreId;
    final rawTag = untagged
        ? null
        : (genre?.rawTag ?? (tagId.startsWith('raw:') ? tagId.substring(4) : tagId));
    return FilteredTracksPage(
      title: untagged ? l10n.untaggedGenre : (genre?.name ?? rawTag ?? l10n.tagGenresTitle),
      description: [if (untagged) l10n.untaggedGenreNote, l10n.tagGenreDetailGuide].join('\n'),
      params: TrackListParams(tagGenreRawTag: rawTag, untaggedOnly: untagged),
      emptyMessage: l10n.noFilterResults,
    );
  }
}

class _TagGenreSkeleton extends StatelessWidget {
  const _TagGenreSkeleton();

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
    return Container(
      constraints: const BoxConstraints(minHeight: 88),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
              children: [
                bar(110, 16),
                const SizedBox(height: 8),
                bar(72, 12),
                const SizedBox(height: 6),
                bar(150, 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
