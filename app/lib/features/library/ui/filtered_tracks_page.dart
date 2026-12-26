// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/shared/widgets/batch_genre_panel.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';
import 'package:minusic/shared/widgets/playlist_picker_panel.dart';
import 'package:minusic/shared/widgets/track_inline_actions.dart';
import 'package:minusic/shared/widgets/track_tile.dart';

/// Shared paged track surface for artist and genre details. Filtering, stable
/// order and playback source all use the same [TrackListParams].
class FilteredTracksPage extends ConsumerStatefulWidget {
  const FilteredTracksPage({
    super.key,
    required this.title,
    required this.params,
    required this.emptyMessage,
    this.description,
  });

  final String title;
  final TrackListParams params;
  final String emptyMessage;
  final String? description;

  @override
  ConsumerState<FilteredTracksPage> createState() => _FilteredTracksPageState();
}

enum _BatchPanel { none, playlist, genres }

class _FilteredTracksPageState extends ConsumerState<FilteredTracksPage> {
  // Fixed default order only; sorting was removed in v1.10.0.
  late final TrackListParams _params = widget.params;
  final Set<String> _selected = <String>{};
  var _batchPanel = _BatchPanel.none;

  bool get _selecting => _selected.isNotEmpty;

  void _exitSelecting() {
    setState(() {
      _selected.clear();
      _batchPanel = _BatchPanel.none;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final asyncTracks = ref.watch(pagedTracksProvider(_params));
    final favoriteIds = ref.watch(favoriteIdsProvider).value ?? const <String>{};
    final snapshot = ref.watch(playbackSnapshotProvider).value;
    final prefix = browseBranchPrefix(context);
    final tracks = asyncTracks.value;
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
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 6, 8, 4),
                child: Row(
                  children: [
                    BrowseIconButton(
                      icon: _selecting ? Icons.close : Icons.chevron_left,
                      tooltip: _selecting
                          ? l10n.exitMultiSelect
                          : MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () {
                        if (_selecting) {
                          _exitSelecting();
                        } else if (context.mounted) {
                          Navigator.of(context).maybePop();
                        }
                      },
                    ),
                    Expanded(
                      child: Text(
                        _selecting ? l10n.multiSelectTitle(_selected.length) : widget.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    if (_selecting)
                      TextButton(
                        onPressed: () => setState(() {
                          _selected.addAll((tracks ?? const <Track>[]).map((track) => track.id));
                        }),
                        child: Text(l10n.selectAll),
                      ),
                  ],
                ),
              ),
              if (widget.description != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                  child: Align(alignment: Alignment.centerLeft, child: Text(widget.description!)),
                ),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: UndoFeedback()),
              Expanded(
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification.metrics.extentAfter < 240 &&
                        ref.read(pagedTracksProvider(_params).notifier).canLoadMore()) {
                      ref.read(pagedTracksProvider(_params).notifier).loadMore();
                    }
                    return false;
                  },
                  child: asyncTracks.when(
                    loading: () => ListView.builder(
                      itemCount: 6,
                      itemBuilder: (context, index) => const BrowseSkeletonTile(),
                    ),
                    error: (error, stackTrace) => ListView(
                      children: [
                        BrowseMessage(
                          icon: Icons.error_outline,
                          message: l10n.libraryReadFailed,
                          actionLabel: l10n.retry,
                          onAction: () => ref.invalidate(pagedTracksProvider(_params)),
                        ),
                      ],
                    ),
                    data: (items) => items.isEmpty
                        ? ListView(
                            children: [
                              BrowseMessage(icon: Icons.music_off, message: widget.emptyMessage),
                            ],
                          )
                        : ListView.builder(
                            itemCount: items.length,
                            itemBuilder: (context, index) {
                              final track = items[index];
                              final data = TrackTileData.fromTrack(track);
                              return TrackTile(
                                data: data,
                                isFavorite: favoriteIds.contains(track.id),
                                isCurrent: snapshot?.currentTrackId == track.id,
                                isPlayingCurrent:
                                    snapshot?.currentTrackId == track.id &&
                                    snapshot?.status == PlaybackStatus.playing,
                                selecting: _selecting,
                                selected: _selected.contains(track.id),
                                onSelect: () => setState(() {
                                  if (!_selected.remove(track.id)) _selected.add(track.id);
                                  if (_selected.isEmpty) _batchPanel = _BatchPanel.none;
                                }),
                                onTap: () => launchPlayback(
                                  context,
                                  trackId: track.id,
                                  params: _params,
                                  tracks: items,
                                  reason: 'filtered-list',
                                ),
                                onToggleFavorite: _selecting
                                    ? null
                                    : () => toggleTrackFavoriteInline(
                                        context,
                                        ref,
                                        trackId: track.id,
                                        title: track.title,
                                        isFavorite: favoriteIds.contains(track.id),
                                      ),
                                onOpenInfo: _selecting
                                    ? null
                                    : () => context.push('$prefix/tracks/${track.id}'),
                              );
                            },
                          ),
                  ),
                ),
              ),
              if (_selecting)
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.55),
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: () => setState(
                                  () => _batchPanel = _batchPanel == _BatchPanel.playlist
                                      ? _BatchPanel.none
                                      : _BatchPanel.playlist,
                                ),
                                icon: const Icon(Icons.playlist_add),
                                label: Text(l10n.batchAddToPlaylist),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => setState(
                                  () => _batchPanel = _batchPanel == _BatchPanel.genres
                                      ? _BatchPanel.none
                                      : _BatchPanel.genres,
                                ),
                                icon: const Icon(Icons.category_outlined),
                                label: Text(l10n.batchApplyGenres),
                              ),
                            ],
                          ),
                          if (_batchPanel == _BatchPanel.playlist)
                            PlaylistPickerPanel(
                              trackIds: _selected.toList(),
                              onDone: _exitSelecting,
                            ),
                          if (_batchPanel == _BatchPanel.genres)
                            BatchGenrePanel(trackIds: _selected.toList(), onDone: _exitSelecting),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
