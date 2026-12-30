import 'dart:io';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/ui/icons.dart';

/// Artist gallery item (DESIGN.md 歌手 / 专辑列表 B 画廊网格, 2026-12-29 定版):
/// transparent background, 84×84dp circular cover, centered 14/600 name and a
/// 12dp muted track count below. No card chrome, no shadow, no route marker.
class ArtistBrowseItem extends StatelessWidget {
  const ArtistBrowseItem({
    super.key,
    required this.title,
    required this.trackCountLabel,
    this.artworkRef,
    required this.semanticLabel,
    required this.onTap,
  });

  final String title;
  final String trackCountLabel;
  final String? artworkRef;
  final String semanticLabel;
  final VoidCallback onTap;

  static double itemExtentFor(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    final nameHeight = textScaler.scale(14) * 1.35;
    final countHeight = textScaler.scale(12) * 1.35;
    // +1 guards sub-pixel text-height rounding at large text scales.
    return 84 + 10 + nameHeight + 2 + countHeight + 1;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final ref = artworkRef;
    final placeholder = Container(
      width: 84,
      height: 84,
      decoration: BoxDecoration(color: colors.vinyl, shape: BoxShape.circle),
      child: MinusicIcon(MinusicIcons.user, color: colors.accentSoft, size: 36),
    );
    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (ref == null || ref.isEmpty)
              placeholder
            else
              ClipOval(
                child: Image.file(
                  File(ref),
                  width: 84,
                  height: 84,
                  fit: BoxFit.cover,
                  cacheWidth: 252,
                  cacheHeight: 252,
                  errorBuilder: (_, _, _) => placeholder,
                ),
              ),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.text,
                fontSize: 14,
                height: 1.35,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              trackCountLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.muted, fontSize: 12, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }
}

/// Album gallery item (DESIGN.md 歌手 / 专辑列表 B 画廊网格): full-column-width
/// square cover with 18dp corner radius, left-aligned 15/600 name and a
/// 12.5dp "artist · N 首" meta line. Cover is never cropped into a circle.
class AlbumBrowseItem extends StatelessWidget {
  const AlbumBrowseItem({
    super.key,
    required this.title,
    required this.metaLabel,
    this.artworkRef,
    required this.semanticLabel,
    required this.onTap,
  });

  final String title;
  final String metaLabel;
  final String? artworkRef;
  final String semanticLabel;
  final VoidCallback onTap;

  static double itemExtentFor(BuildContext context, double columnWidth) {
    final textScaler = MediaQuery.textScalerOf(context);
    final nameHeight = textScaler.scale(15) * 1.35;
    final metaHeight = textScaler.scale(12.5) * 1.35;
    // +1 guards the sub-pixel rounding between the text-scaler estimate and
    // the laid-out paragraph height (observed 0.75px overflow at 2.0x).
    return columnWidth + 10 + nameHeight + 2 + metaHeight + 1;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final ref = artworkRef;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final placeholder = Container(
              width: width,
              height: width,
              decoration: BoxDecoration(
                color: colors.vinyl,
                borderRadius: BorderRadius.circular(18),
              ),
              child: MinusicIcon(MinusicIcons.disc, color: colors.accentSoft, size: 44),
            );
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (ref == null || ref.isEmpty)
                  placeholder
                else
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.file(
                      File(ref),
                      width: width,
                      height: width,
                      fit: BoxFit.cover,
                      cacheWidth: (width * 3).round(),
                      cacheHeight: (width * 3).round(),
                      errorBuilder: (_, _, _) => placeholder,
                    ),
                  ),
                const SizedBox(height: 10),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 15,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  metaLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: colors.muted, fontSize: 12.5, height: 1.35),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Zero-CLS artist skeleton (84dp circle + short text bar).
class ArtistBrowseSkeleton extends StatelessWidget {
  const ArtistBrowseSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(color: colors.accentSoft, shape: BoxShape.circle),
        ),
        const SizedBox(height: 10),
        Container(
          width: 64,
          height: 14,
          decoration: BoxDecoration(
            color: colors.accentSoft,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
      ],
    );
  }
}

/// Zero-CLS album skeleton (18dp square + text bar).
class AlbumBrowseSkeleton extends StatelessWidget {
  const AlbumBrowseSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: width,
              height: width,
              decoration: BoxDecoration(
                color: colors.accentSoft,
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: width * 0.7,
              height: 14,
              decoration: BoxDecoration(
                color: colors.accentSoft,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ],
        );
      },
    );
  }
}
