// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/features/library/ui/removal_dialog.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';
import 'package:minusic/shared/widgets/playlist_picker_sheet.dart';
import 'package:minusic/shared/widgets/track_actions_sheet.dart';
import 'package:minusic/shared/widgets/track_tile.dart';
import 'package:minusic/shared/widgets/bottom_clearance.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/tokens.dart';

/// Shared paged track surface for artist details. Filtering, stable
/// order and playback source all use the same [TrackListParams]. Sorting and
/// global undo banners are removed per DESIGN.md:138,162.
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

class _FilteredTracksPageState extends ConsumerState<FilteredTracksPage> {
  late final TrackListParams _params = widget.params;
  final Set<String> _selected = <String>{};
  var _busy = false;
  String? _feedback;

  bool get _selecting => _selected.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final asyncTracks = ref.watch(pagedTracksProvider(_params));
    final favoriteIds = ref.watch(favoriteIdsProvider).value ?? const <String>{};
    final tracks = asyncTracks.value;
    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _selecting) setState(_selected.clear);
      },
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomContentInset(context, discVisible: true)),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 6, 8, 4),
                child: Row(
                  children: [
                    BrowseIconButton(
                      icon: _selecting ? MinusicIcons.close : MinusicIcons.back,
                      tooltip: _selecting
                          ? l10n.exitMultiSelect
                          : MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () {
                        if (_selecting) {
                          setState(_selected.clear);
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
                          _selected.addAll((tracks ?? const <Track>[]).map((t) => t.id));
                        }),
                        child: Text(l10n.selectAll),
                      )
                    else
                      const SizedBox(width: 48),
                  ],
                ),
              ),
              if (widget.description != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                  child: Align(alignment: Alignment.centerLeft, child: Text(widget.description!)),
                ),
              if (_feedback != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: InlineFeedbackBanner(
                    text: _feedback!,
                    onDismiss: () => setState(() => _feedback = null),
                  ),
                ),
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
                          icon: MinusicIcons.circleAlert,
                          message: l10n.libraryReadFailed,
                          actionLabel: l10n.retry,
                          onAction: () => ref.invalidate(pagedTracksProvider(_params)),
                        ),
                      ],
                    ),
                    data: (items) => items.isEmpty
                        ? ListView(
                            children: [
                              BrowseMessage(
                                icon: MinusicIcons.musicOff,
                                message: widget.emptyMessage,
                              ),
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
                                selecting: _selecting,
                                selected: _selected.contains(track.id),
                                onSelect: () => setState(() {
                                  if (!_selected.remove(track.id)) {
                                    _selected.add(track.id);
                                  }
                                }),
                                onTap: () => launchPlayback(
                                  context,
                                  trackId: track.id,
                                  params: _params,
                                  tracks: items,
                                  reason: 'filtered-list',
                                ),
                                onMenu: () => showTrackActionsSheet(
                                  context,
                                  data: data,
                                  params: _params,
                                  onSelect: () => setState(() => _selected.add(track.id)),
                                ),
                              );
                            },
                          ),
                  ),
                ),
              ),
              if (_selecting)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: _busy
                            ? null
                            : () async {
                                setState(() => _busy = true);
                                final committed = await showPlaylistPicker(
                                  context,
                                  trackIds: _selected.toList(),
                                );
                                if (mounted) {
                                  setState(() {
                                    _busy = false;
                                    if (committed == true) _selected.clear();
                                  });
                                }
                              },
                        icon: MinusicIcon(
                          MinusicIcons.listPlus,
                          size: 18,
                          color: UiColors.onAccent(context),
                        ),
                        label: Text(l10n.batchAddToPlaylist),
                      ),
                      OutlinedButton.icon(
                        onPressed: _busy ? null : () => _addToQueue(),
                        icon: MinusicIcon(
                          MinusicIcons.listMusic,
                          size: 18,
                          color: UiColors.of(context).accentFg,
                        ),
                        label: Text(l10n.batchAddQueue),
                      ),
                      UiIconButton(
                        semanticLabel: l10n.batchDelete,
                        icon: MinusicIcons.trash,
                        onPressed: _busy
                            ? null
                            : () async {
                                setState(() => _busy = true);
                                final removed = await confirmRemoval(context, ref, _selected);
                                if (mounted) {
                                  setState(() {
                                    _busy = false;
                                    if (removed) _selected.clear();
                                  });
                                }
                              },
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addToQueue() async {
    final ids = _selected.toList();
    if (ids.isEmpty) return;
    setState(() {
      _busy = true;
      _feedback = null;
    });
    var done = 0;
    var skipped = 0;
    try {
      final engine = await ref.read(playbackEngineProvider.future);
      for (final id in ids) {
        try {
          await engine.appendQueue(id);
          done++;
        } catch (_) {
          skipped++;
        }
      }
    } catch (_) {
      skipped = ids.length - done;
    }
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _busy = false;
      if (done > 0) _selected.clear();
      _feedback = skipped == 0
          ? l10n.addedToQueueFeedback(done)
          : l10n.batchPartialResult(done, skipped);
    });
  }
}
