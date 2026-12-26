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

/// 路由中代表未知专辑的哨兵值（专辑名不可能包含 NUL 字符）。
const String unknownAlbumRouteValue = '\u0000unknown';

/// 专辑页（docs/design v1.11.0 PAGE-ALBUMS）：去卡片圆图网格，
/// 120dp 圆形封面 + 正下方居中专辑名，未知专辑置后。
class AlbumsPage extends ConsumerWidget {
  const AlbumsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final albums = ref.watch(albumsProvider);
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
                  l10n.albumsTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.text, fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
          const SizedBox(height: 8),
          albums.when(
            loading: () => Column(
              children: [for (var i = 0; i < 6; i++) const BrowseSkeletonTile()],
            ),
            error: (_, _) => BrowseMessage(
              icon: Icons.error_outline,
              message: l10n.libraryReadFailed,
              actionLabel: l10n.retry,
              onAction: () => ref.invalidate(albumsProvider),
            ),
            data: (items) => items.isEmpty
                ? BrowseMessage(icon: Icons.album_outlined, message: l10n.emptyLibrary)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.albumsNote(items.length),
                        style: TextStyle(color: colors.muted, fontSize: 14),
                      ),
                      const SizedBox(height: 20),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final singleColumn =
                              constraints.maxWidth < 320 ||
                              MediaQuery.textScalerOf(context).scale(1) > 1.3;
                          final columns = singleColumn ? 1 : 2;
                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: columns,
                              mainAxisSpacing: 24,
                              crossAxisSpacing: 12,
                              mainAxisExtent: 156,
                            ),
                            itemCount: items.length,
                            itemBuilder: (context, index) {
                              final album = items[index];
                              return _AlbumCell(
                                album: album,
                                onTap: () => context.push(
                                  '$prefix/albums/${Uri.encodeComponent(album.name ?? unknownAlbumRouteValue)}',
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class AlbumDetailPage extends ConsumerWidget {
  const AlbumDetailPage({super.key, required this.albumKey});

  /// 专辑名，或 [unknownAlbumRouteValue]。
  final String albumKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final unknown = albumKey == unknownAlbumRouteValue;
    final albums = ref.watch(albumsProvider).value ?? const <AlbumSummary>[];
    final album = albums
        .where((item) => unknown ? item.name == null : item.name == albumKey)
        .firstOrNull;
    final artists = album?.artistNames.join('、') ?? '';
    return FilteredTracksPage(
      title: unknown ? l10n.unknownAlbum : albumKey,
      description: [
        if (artists.isNotEmpty) artists,
        if (album != null) l10n.trackCount(album.trackCount),
      ].join(' · '),
      params: TrackListParams(albumName: unknown ? null : albumKey, unknownAlbumOnly: unknown),
      emptyMessage: l10n.noFilterResults,
    );
  }
}

class _AlbumCell extends StatelessWidget {
  const _AlbumCell({required this.album, required this.onTap});

  final AlbumSummary album;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final title = album.name ?? l10n.unknownAlbum;
    return Semantics(
      button: true,
      label: '$title，${l10n.trackCount(album.trackCount)}',
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Column(
          children: [
            _CircleArtwork(artworkRef: album.artworkRef),
            const SizedBox(height: 12),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.text, fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleArtwork extends StatelessWidget {
  const _CircleArtwork({required this.artworkRef});

  final String? artworkRef;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final placeholder = Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        color: colors.accent.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.album_outlined, color: colors.accent, size: 44),
    );
    final ref = artworkRef;
    if (ref == null) return placeholder;
    return ClipOval(
      child: Image.file(
        File(ref),
        width: 120,
        height: 120,
        fit: BoxFit.cover,
        cacheWidth: 360,
        cacheHeight: 360,
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }
}
