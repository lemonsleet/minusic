import 'dart:io';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/shared/widgets/app_surface_card.dart';

/// Shared 4-cover horizontal card for category/tag-genre browse pages
/// (IMPLEMENTATION-HANDOFF.md:84, DESIGN.md:167): 88dp min height, R16,
/// 60x60 2x2 collage, 12dp inter-card spacing.
class CategoryCoverCard extends StatelessWidget {
  const CategoryCoverCard({
    super.key,
    required this.title,
    required this.countLabel,
    this.detail = '',
    this.artworkRefs = const [],
    required this.onTap,
  });

  final String title;
  final String countLabel;
  final String detail;
  final List<String?> artworkRefs;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
    return Semantics(
      button: true,
      label: '$title，$countLabel${detail.isEmpty ? '' : '，$detail'}',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 88),
        child: AppSurfaceCard(
          onTap: onTap,
          radius: 16,
          allowBlur: false,
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: largeText ? 14 : 12),
          child: Row(
            children: [
              CoverCollage(artworkRefs: artworkRefs),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: largeText ? 2 : 1,
                      overflow: largeText ? TextOverflow.visible : TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 15,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      countLabel,
                      maxLines: largeText ? 2 : 1,
                      overflow: largeText ? TextOverflow.visible : TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.accentFg,
                        fontSize: 12,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (detail.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        detail,
                        maxLines: largeText ? 2 : 1,
                        overflow: largeText ? TextOverflow.visible : TextOverflow.ellipsis,
                        style: TextStyle(color: colors.muted, fontSize: 12, height: 1.35),
                      ),
                    ],
                  ],
                ),
              ),
              ExcludeSemantics(child: Icon(Icons.chevron_right, color: colors.muted, size: 18)),
            ],
          ),
        ),
      ),
    );
  }
}

/// 60x60dp 2x2 collage; each of the 4 slots maps to one track and renders a
/// music-note tile when the slot is null or fails to load.
class CoverCollage extends StatelessWidget {
  const CoverCollage({super.key, required this.artworkRefs, this.size = 60});

  final List<String?> artworkRefs;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    Widget cell(int index) {
      final ref = index < artworkRefs.length ? artworkRefs[index] : null;
      final fallback = ColoredBox(
        color: colors.accentSoft,
        child: Icon(Icons.music_note_outlined, color: colors.accentFg, size: 14),
      );
      if (ref == null || ref.isEmpty) return fallback;
      return Image.file(
        File(ref),
        fit: BoxFit.cover,
        cacheWidth: 90,
        cacheHeight: 90,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ColoredBox(
        color: colors.accentSoft,
        child: SizedBox(
          width: size,
          height: size,
          child: Column(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Expanded(child: cell(0)),
                    const SizedBox(width: 2),
                    Expanded(child: cell(1)),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              Expanded(
                child: Row(
                  children: [
                    Expanded(child: cell(2)),
                    const SizedBox(width: 2),
                    Expanded(child: cell(3)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Transparent circle-artwork browse item shared by artist/album grids
/// (DESIGN.md:168): 120dp circle, centered 14/600 title, no card chrome.
class CircleBrowseItem extends StatelessWidget {
  const CircleBrowseItem({
    super.key,
    required this.title,
    this.artworkRef,
    required this.semanticLabel,
    required this.onTap,
    this.placeholderIcon = Icons.album_outlined,
  });

  final String title;
  final String? artworkRef;
  final String semanticLabel;
  final VoidCallback onTap;
  final IconData placeholderIcon;

  static double itemExtentFor(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    final textLineHeight = textScaler.scale(14) * 1.4;
    return 156 + (textLineHeight > 20 ? textLineHeight - 20 : 0);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final placeholder = Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(color: colors.accentSoft, shape: BoxShape.circle),
      child: Icon(placeholderIcon, color: colors.accentFg, size: 44),
    );
    final ref = artworkRef;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            if (ref == null || ref.isEmpty)
              placeholder
            else
              ClipOval(
                child: Image.file(
                  File(ref),
                  width: 120,
                  height: 120,
                  fit: BoxFit.cover,
                  cacheWidth: 360,
                  cacheHeight: 360,
                  errorBuilder: (_, _, _) => placeholder,
                ),
              ),
            const SizedBox(height: 12),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.text, fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

/// Zero-CLS skeleton matching [CircleBrowseItem] geometry.
class CircleBrowseSkeleton extends StatelessWidget {
  const CircleBrowseSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Column(
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(color: colors.accentSoft, shape: BoxShape.circle),
        ),
        const SizedBox(height: 12),
        Container(
          width: 88,
          height: 14,
          decoration: BoxDecoration(
            color: colors.accentSoft,
            borderRadius: BorderRadius.circular(7),
          ),
        ),
      ],
    );
  }
}
