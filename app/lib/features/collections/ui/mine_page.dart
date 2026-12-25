// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/collections/data/history_repository.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/l10n/app_localizations.dart';

class MinePage extends ConsumerWidget {
  const MinePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final favorites = ref.watch(favoritesProvider);
    final recent = ref.watch(recentProvider);
    final playlists = ref.watch(playlistsProvider);
    final prefix = GoRouterState.of(context).uri.path.startsWith('/mine') ? '/mine' : '/library';
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 122 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.navMine,
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              Semantics(
                label: l10n.settingsTitle,
                container: true,
                child: IconButton(
                  tooltip: l10n.settingsTitle,
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: () => context.push('$prefix/settings'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _MineCard(
            icon: Icons.favorite_outline,
            title: l10n.mineFavorites,
            count: favorites.value?.length,
            detail: favorites.value?.firstOrNull?.title,
            loading: favorites.isLoading,
            onTap: () => context.push('$prefix/favorites'),
          ),
          _MineCard(
            icon: Icons.history,
            title: l10n.mineRecent,
            count: recent.value?.length,
            detail: recent.value?.firstOrNull?.title,
            loading: recent.isLoading,
            onTap: () => context.push('$prefix/recent'),
          ),
          _MineCard(
            icon: Icons.queue_music,
            title: l10n.minePlaylists,
            count: playlists.value?.length,
            detail: playlists.value?.firstOrNull?.name,
            isPlaylistCount: true,
            loading: playlists.isLoading,
            onTap: () => context.push('$prefix/playlists'),
          ),
        ],
      ),
    );
  }
}

class _MineCard extends StatelessWidget {
  const _MineCard({
    required this.icon,
    required this.title,
    required this.count,
    required this.loading,
    required this.onTap,
    this.detail,
    this.isPlaylistCount = false,
  });
  final IconData icon;
  final String title;
  final int? count;
  final bool loading;
  final VoidCallback onTap;
  final String? detail;
  final bool isPlaylistCount;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        minVerticalPadding: 20,
        leading: Icon(icon, size: 30),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              loading
                  ? '…'
                  : isPlaylistCount
                  ? l10n.collectionCount(count ?? 0)
                  : l10n.trackCount(count ?? 0),
            ),
            if (detail != null) Text(detail!, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
