// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/shared/widgets/batch_genre_panel.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';
import 'package:minusic/shared/widgets/playlist_picker_panel.dart';
import 'package:minusic/shared/widgets/track_tile.dart';

enum _BatchPanel { none, playlist, genres }

String _branchPrefix(BuildContext context) {
  final path = GoRouterState.of(context).uri.path;
  return path.startsWith('/mine') ? '/mine' : '/library';
}

void _backToParent(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(_branchPrefix(context));
  }
}

String _availabilityText(AppLocalizations l10n, String availability) => switch (availability) {
  'offline' => l10n.availabilityOffline,
  'revoked' => l10n.availabilityRevoked,
  'removed' => l10n.availabilityRemoved,
  'pending' => l10n.availabilityPending,
  _ => l10n.availabilityAvailable,
};

/// Favourited songs, newest favourite first (favoritesProvider orders by
/// favorites.added_at DESC). Un-favouriting offers undo; long press starts a
/// multi-select for 批量加入歌单 / 批量设置分类 (docs/design/PAGES.md 3).
class FavoritesPage extends ConsumerStatefulWidget {
  const FavoritesPage({super.key});

  @override
  ConsumerState<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends ConsumerState<FavoritesPage> {
  final Set<String> _selected = <String>{};
  var _batchPanel = _BatchPanel.none;

  bool get _selecting => _selected.isNotEmpty;

  void _toggleSelection(String trackId) {
    setState(() {
      if (_selected.contains(trackId)) {
        _selected.remove(trackId);
      } else {
        _selected.add(trackId);
      }
      if (_selected.isEmpty) _batchPanel = _BatchPanel.none;
    });
  }

  void _selectAll(List<FavoriteEntry> entries) {
    setState(() {
      for (final entry in entries) {
        _selected.add(entry.trackId);
      }
    });
  }

  List<String> _selectedIds(List<FavoriteEntry> entries) => [
    for (final entry in entries)
      if (_selected.contains(entry.trackId)) entry.trackId,
  ];

  Future<void> _play(FavoriteEntry entry) async {
    final l10n = AppLocalizations.of(context)!;
    if (entry.availability == 'revoked') {
      ref
          .read(undoControllerProvider.notifier)
          .pushMessage(_availabilityText(l10n, entry.availability), tone: UndoTone.warning);
      return;
    }
    final tracks = (ref.read(favoritesProvider).value ?? const <FavoriteEntry>[])
        .map((item) => item.toTrack())
        .toList();
    await launchPlaybackFromTracks(
      context,
      tracks: tracks,
      trackId: entry.trackId,
      reason: 'favorites',
    );
  }

  Future<void> _unfavorite(FavoriteEntry entry) async {
    final l10n = AppLocalizations.of(context)!;
    final repository = ref.read(favoriteRepositoryProvider);
    setState(() => _selected.remove(entry.trackId));
    final addedAt = entry.addedAt;
    await repository.setFavorite(entry.trackId, false);
    if (!mounted) return;
    ref
        .read(undoControllerProvider.notifier)
        .push(
          UndoAction(
            message: l10n.unfavorited(entry.title),
            revert: () => repository.setFavorite(entry.trackId, true, addedAt: addedAt),
          ),
        );
  }

  void _exitSelecting() {
    setState(() {
      _selected.clear();
      _batchPanel = _BatchPanel.none;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final prefix = _branchPrefix(context);
    final favorites = ref.watch(favoritesProvider);
    final entries = favorites.value ?? const <FavoriteEntry>[];
    final unavailable = entries.where((entry) => entry.availability != 'available').length;
    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _selecting) _exitSelecting();
      },
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: 122 + MediaQuery.viewPaddingOf(context).bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(context, l10n, entries),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 18), child: UndoFeedback()),
              Expanded(
                child: favorites.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (error, stackTrace) =>
                      _LoadErrorView(onRetry: () => ref.invalidate(favoritesProvider)),
                  data: (items) => items.isEmpty
                      ? const _FavoritesEmptyView()
                      : _list(context, l10n, items, unavailable, prefix),
                ),
              ),
              if (_selecting && entries.isNotEmpty) _batchBar(context, l10n, entries),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, AppLocalizations l10n, List<FavoriteEntry> entries) {
    final colors = Theme.of(context).extension<AppColors>()!;
    if (_selecting) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
        child: Row(
          children: [
            IconButton(
              onPressed: _exitSelecting,
              icon: const Icon(Icons.close),
              tooltip: l10n.exitMultiSelect,
            ),
            Expanded(
              child: Text(
                l10n.multiSelectTitle(_selected.length),
                maxLines: 2,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700, color: colors.text),
              ),
            ),
            TextButton(onPressed: () => _selectAll(entries), child: Text(l10n.selectAll)),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
      child: Row(
        children: [
          IconButton(
            onPressed: () => _backToParent(context),
            icon: const Icon(Icons.chevron_left),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          ),
          Expanded(
            child: Text(
              l10n.favoritesTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800, color: colors.text),
            ),
          ),
          if (entries.isNotEmpty)
            Text(
              l10n.trackCount(ref.watch(favoriteCountProvider).value ?? entries.length),
              style: TextStyle(color: colors.muted, fontSize: 12),
            ),
        ],
      ),
    );
  }

  Widget _list(
    BuildContext context,
    AppLocalizations l10n,
    List<FavoriteEntry> items,
    int unavailable,
    String prefix,
  ) {
    final limit = ref.watch(favoriteListLimitProvider);
    final snapshot = ref.watch(playbackSnapshotProvider).value;
    return Column(
      children: [
        if (unavailable > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
            child: InlineFeedbackBanner(
              tone: UndoTone.warning,
              text: '${l10n.trackCount(unavailable)} · ${l10n.availabilityOffline}',
              actionLabel: l10n.trackViewSources,
              onAction: () => context.push('$prefix/sources'),
            ),
          ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(0, 0, 0, 16),
            itemCount: items.length + (items.length >= limit ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == items.length) {
                return Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextButton(
                    onPressed: () => ref.read(favoriteListLimitProvider.notifier).loadMore(),
                    child: Text(l10n.loadMore),
                  ),
                );
              }
              final entry = items[index];
              final data = TrackTileData.fromFavorite(entry);
              return TrackTile(
                key: ValueKey('favorite-${entry.trackId}'),
                data: data,
                isFavorite: true,
                isCurrent: snapshot?.currentTrackId == entry.trackId,
                isPlayingCurrent:
                    snapshot?.currentTrackId == entry.trackId &&
                    snapshot?.status == PlaybackStatus.playing,
                selecting: _selecting,
                selected: _selected.contains(entry.trackId),
                onSelect: () => _toggleSelection(entry.trackId),
                onTap: () => _play(entry),
                onToggleFavorite: _selecting ? null : () => _unfavorite(entry),
                onOpenInfo: _selecting
                    ? null
                    : () => context.push('$prefix/tracks/${entry.trackId}'),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _batchBar(BuildContext context, AppLocalizations l10n, List<FavoriteEntry> entries) {
    final ids = _selectedIds(entries);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.55),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  FilledButton.icon(
                    onPressed: ids.isEmpty
                        ? null
                        : () => setState(
                            () => _batchPanel = _batchPanel == _BatchPanel.playlist
                                ? _BatchPanel.none
                                : _BatchPanel.playlist,
                          ),
                    icon: const Icon(Icons.playlist_add),
                    label: Text(l10n.batchAddToPlaylist),
                  ),
                  OutlinedButton.icon(
                    onPressed: ids.isEmpty
                        ? null
                        : () => setState(
                            () => _batchPanel = _batchPanel == _BatchPanel.genres
                                ? _BatchPanel.none
                                : _BatchPanel.genres,
                          ),
                    icon: const Icon(Icons.category_outlined),
                    label: Text(l10n.batchApplyGenres),
                  ),
                ],
              ),
              if (_batchPanel == _BatchPanel.playlist && ids.isNotEmpty)
                PlaylistPickerPanel(trackIds: ids, onDone: _exitSelecting),
              if (_batchPanel == _BatchPanel.genres && ids.isNotEmpty)
                BatchGenrePanel(trackIds: ids, onDone: _exitSelecting),
            ],
          ),
        ),
      ),
    );
  }
}

class _FavoritesEmptyView extends StatelessWidget {
  const _FavoritesEmptyView();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.favorite_border, size: 40, color: colors.muted),
            const SizedBox(height: 12),
            Text(l10n.favoritesEmpty, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _LoadErrorView extends StatelessWidget {
  const _LoadErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.libraryReadFailed),
          const SizedBox(height: 8),
          TextButton(onPressed: onRetry, child: Text(l10n.retry)),
        ],
      ),
    );
  }
}
