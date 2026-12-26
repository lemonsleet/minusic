import 'dart:io';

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
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(18, 8, 18, 122 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          Row(
            children: [
              BackButton(onPressed: () => Navigator.maybePop(context)),
              Expanded(
                child: Text(
                  l10n.tagGenresTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.text, fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
          const SizedBox(height: 8),
          Text(l10n.tagGenresNote, style: TextStyle(color: colors.muted, fontSize: 14)),
          const SizedBox(height: 16),
          genres.when(
            loading: () => Column(
              children: [for (var i = 0; i < 6; i++) const BrowseSkeletonTile()],
            ),
            error: (_, _) => BrowseMessage(
              icon: Icons.error_outline,
              message: l10n.libraryReadFailed,
              actionLabel: l10n.retry,
              onAction: () => ref.invalidate(tagGenresProvider),
            ),
            data: (items) => items.isEmpty
                ? BrowseMessage(icon: Icons.label_off_outlined, message: l10n.emptyLibrary)
                : Column(
                    children: [
                      for (final genre in items) ...[
                        _TagGenreCard(
                          genre: genre,
                          onTap: () =>
                              context.push('$prefix/tag-genres/${Uri.encodeComponent(genre.id)}'),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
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
    return FilteredTracksPage(
      title: untagged ? l10n.untaggedGenre : (genre?.name ?? l10n.tagGenresTitle),
      description: untagged ? l10n.untaggedGenreNote : l10n.tagGenresNote,
      params: TrackListParams(tagGenreId: untagged ? null : tagId, untaggedOnly: untagged),
      emptyMessage: l10n.noFilterResults,
    );
  }
}

class _TagGenreCard extends StatelessWidget {
  const _TagGenreCard({required this.genre, required this.onTap});

  final TagGenreSummary genre;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final title = genre.isUntagged ? l10n.untaggedGenre : genre.name;
    final detail = genre.isUntagged
        ? l10n.untaggedGenreNote
        : genre.representativeTitles.join(' · ');
    return Semantics(
      button: true,
      label: '$title，${l10n.distinctTrackCount(genre.trackCount)}，$detail',
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 88),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.line),
            ),
            child: Row(
              children: [
                _Collage(artworkRefs: genre.artworkRefs),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.text,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        l10n.distinctTrackCount(genre.trackCount),
                        style: TextStyle(
                          color: colors.accent,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (detail.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: colors.muted, fontSize: 13),
                        ),
                      ],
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

/// 60dp 四宫格封面拼贴：真实封面优先，缺位用音乐图标占位。
class _Collage extends StatelessWidget {
  const _Collage({required this.artworkRefs});

  final List<String> artworkRefs;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    Widget cell(int index) {
      final ref = index < artworkRefs.length ? artworkRefs[index] : null;
      if (ref == null) {
        return Container(
          color: colors.accent.withValues(alpha: 0.08),
          child: Icon(Icons.music_note_outlined, color: colors.accent, size: 16),
        );
      }
      return Image.file(
        File(ref),
        fit: BoxFit.cover,
        cacheWidth: 90,
        cacheHeight: 90,
        errorBuilder: (_, _, _) => Container(
          color: colors.accent.withValues(alpha: 0.08),
          child: Icon(Icons.music_note_outlined, color: colors.accent, size: 16),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 60,
        height: 60,
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(child: cell(0)),
                  Expanded(child: cell(1)),
                ],
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  Expanded(child: cell(2)),
                  Expanded(child: cell(3)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
