import 'dart:io';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';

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
    final textLineHeight = textScaler.scale(14) * 1.5 + 4;
    return 120 + 12 + (textLineHeight > 20 ? textLineHeight : 20);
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
