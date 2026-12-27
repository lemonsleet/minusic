// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/library/data/classification_service.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/preset_genres.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/overlay/overlay_providers.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/shared/widgets/playlist_picker_sheet.dart';
import 'package:minusic/shared/widgets/track_actions_sheet.dart';
import 'package:minusic/shared/widgets/track_tile.dart';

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
  int _lastUnavailableCount = -1;
  static const TrackListParams _params = TrackListParams(
    favoritesOnly: true,
    sort: TrackSort.recentlyAdded,
  );

  final Set<String> _selected = <String>{};
  var _busy = false;

  bool get _selecting => _selected.isNotEmpty;

  void _toggleSelection(String trackId) {
    setState(() {
      if (_selected.contains(trackId)) {
        _selected.remove(trackId);
      } else {
        _selected.add(trackId);
      }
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
          .read(importantAlertProvider.notifier)
          .show(
            ImportantAlertData(
              dedupKey: 'track-unavailable',
              title: _availabilityText(l10n, entry.availability),
            ),
          );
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
    final repository = ref.read(favoriteRepositoryProvider);
    setState(() => _selected.remove(entry.trackId));
    await repository.setFavorite(entry.trackId, false);
  }

  Future<void> _batchPlaylist(List<FavoriteEntry> entries) async {
    final ids = _selectedIds(entries);
    if (ids.isEmpty || _busy) return;
    setState(() => _busy = true);
    await showPlaylistPicker(context, trackIds: ids);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _selected.clear();
    });
  }

  Future<void> _batchGenres(List<FavoriteEntry> entries) async {
    final ids = _selectedIds(entries);
    if (ids.isEmpty || _busy) return;
    setState(() => _busy = true);
    final changed = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => _BatchGenreSheet(trackIds: ids),
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (changed == true) _selected.clear();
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
        if (!didPop && _selecting) setState(_selected.clear);
      },
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: 122 + MediaQuery.viewPaddingOf(context).bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(context, l10n, entries),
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
              onPressed: () => setState(_selected.clear),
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
    final colors = Theme.of(context).extension<AppColors>()!;
    final limit = ref.watch(favoriteListLimitProvider);
    if (unavailable != _lastUnavailableCount) {
      _lastUnavailableCount = unavailable;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final alerts = ref.read(importantAlertProvider.notifier);
        if (unavailable > 0) {
          alerts.show(
            ImportantAlertData(
              dedupKey: 'favorites-unavailable',
              title: l10n.trackCount(unavailable),
              message: l10n.availabilityOffline,
              actionLabel: l10n.trackViewSources,
              onAction: () => context.push('$prefix/sources'),
            ),
          );
        } else {
          alerts.resolve('favorites-unavailable');
        }
      });
    }
    return Column(
      children: [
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
              return Row(
                children: [
                  Expanded(
                    child: TrackTile(
                      key: ValueKey('favorite-${entry.trackId}'),
                      data: data,
                      selecting: _selecting,
                      selected: _selected.contains(entry.trackId),
                      onSelect: () => _toggleSelection(entry.trackId),
                      onTap: () => _play(entry),
                      onMenu: () => showTrackActionsSheet(
                        context,
                        data: data,
                        params: _params,
                        onSelect: () => _toggleSelection(entry.trackId),
                      ),
                    ),
                  ),
                  if (!_selecting)
                    IconButton(
                      onPressed: () => _unfavorite(entry),
                      icon: const Icon(Icons.favorite),
                      color: colors.accent,
                      tooltip: l10n.unfavoriteTrack(entry.title),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _batchBar(BuildContext context, AppLocalizations l10n, List<FavoriteEntry> entries) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          FilledButton.icon(
            onPressed: _busy ? null : () => _batchPlaylist(entries),
            icon: const Icon(Icons.playlist_add),
            label: Text(l10n.batchAddToPlaylist),
          ),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _batchGenres(entries),
            icon: const Icon(Icons.category_outlined),
            label: Text(l10n.batchApplyGenres),
          ),
        ],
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

/// Multi-select genre editor.
///
/// Every preset shows a tri-state (all / some / none of the selected songs),
/// tapping applies the category to all selected songs or clears it from all of
/// them, and only genuinely changed tracks are submitted through
/// ClassificationService, which owns genre_overrides (AGENTS.md 4.3).
class _BatchGenreSheet extends ConsumerStatefulWidget {
  const _BatchGenreSheet({required this.trackIds});

  final List<String> trackIds;

  @override
  ConsumerState<_BatchGenreSheet> createState() => _BatchGenreSheetState();
}

class _BatchGenreSheetState extends ConsumerState<_BatchGenreSheet> {
  Map<String, Set<String>> _original = const <String, Set<String>>{};
  Map<String, Set<String>> _draft = const <String, Set<String>>{};
  var _loading = true;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final service = ref.read(classificationServiceProvider);
    final loaded = <String, Set<String>>{};
    try {
      for (final trackId in widget.trackIds) {
        loaded[trackId] = await service.effectiveGenreIds(trackId);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _original = const <String, Set<String>>{};
        _draft = const <String, Set<String>>{};
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _original = loaded;
      _draft = {for (final entry in loaded.entries) entry.key: Set<String>.of(entry.value)};
    });
  }

  int _matching(String genreId) => _draft.values.where((genres) => genres.contains(genreId)).length;

  bool? _stateFor(String genreId) {
    if (_draft.isEmpty) return false;
    final count = _matching(genreId);
    if (count == 0) return false;
    if (count == _draft.length) return true;
    return null;
  }

  void _toggle(String genreId) {
    final select = _stateFor(genreId) != true;
    setState(() {
      for (final genres in _draft.values) {
        if (genreId == unclassifiedGenreId) {
          genres
            ..clear()
            ..add(unclassifiedGenreId);
          if (!select) genres.remove(unclassifiedGenreId);
        } else {
          genres.remove(unclassifiedGenreId);
          if (select) {
            genres.add(genreId);
          } else {
            genres.remove(genreId);
          }
        }
      }
    });
  }

  Future<void> _save() async {
    if (_saving || _draft.isEmpty) return;
    final l10n = AppLocalizations.of(context)!;
    final service = ref.read(classificationServiceProvider);
    setState(() => _saving = true);
    var done = 0;
    var skipped = 0;
    for (final entry in _draft.entries) {
      final before = _original[entry.key] ?? const <String>{};
      final untouched = before.length == entry.value.length && before.containsAll(entry.value);
      if (untouched) {
        skipped += 1;
        continue;
      }
      try {
        final result = await service.saveGenreOverrides(entry.key, entry.value);
        if (result.changed) {
          done += 1;
        } else {
          skipped += 1;
        }
      } catch (_) {
        skipped += 1;
      }
    }
    if (!mounted) return;
    final msg = l10n.batchPartialResult(done, skipped);
    if (done > 0 && skipped == 0) {
      ref.read(messageToastProvider.notifier).show(msg);
    } else {
      ref
          .read(importantAlertProvider.notifier)
          .show(
            ImportantAlertData(
              dedupKey: 'favorites-batch',
              title: l10n.batchPartialFailedTitle,
              message: msg,
            ),
          );
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final genres = ref.watch(browseGenresProvider);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.batchApplyGenres,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: l10n.close,
                  ),
                ],
              ),
              Text(
                l10n.multiSelectTitle(widget.trackIds.length),
                style: TextStyle(color: colors.muted, fontSize: 12),
              ),
              const SizedBox(height: 8),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: LinearProgressIndicator(),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: genres.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (error, stackTrace) =>
                        Text(l10n.libraryReadFailed, style: TextStyle(color: colors.accent)),
                    data: (items) => ListView.builder(
                      shrinkWrap: true,
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final genre = items[index];
                        return CheckboxListTile(
                          key: ValueKey('batch-genre-${genre.id}'),
                          value: _stateFor(genre.id),
                          tristate: true,
                          controlAffinity: ListTileControlAffinity.leading,
                          onChanged: _draft.isEmpty ? null : (_) => _toggle(genre.id),
                          title: Text(genre.name),
                          subtitle: Text(
                            '${_matching(genre.id)}/${widget.trackIds.length}',
                            style: TextStyle(color: colors.muted, fontSize: 12),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _saving || _draft.isEmpty ? null : _save,
                child: Text(l10n.confirm),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
