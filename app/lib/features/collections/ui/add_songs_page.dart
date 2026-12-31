// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/history_repository.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/bottom_clearance.dart';
import 'package:minusic/shared/widgets/track_tile.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/haptics.dart';
import 'package:minusic/ui/icons.dart';

enum _Source { library, favorites, recent }

// Search the full deduplicated history, including songs beyond the first page.
final _history = StreamProvider.autoDispose(
  (ref) => ref.watch(historyRepositoryProvider).watchRecent(limit: -1),
);

class AddSongsPage extends ConsumerStatefulWidget {
  const AddSongsPage({super.key, required this.playlistId, this.playlistName});
  final String playlistId;
  final String? playlistName;
  @override
  ConsumerState<AddSongsPage> createState() => _AddSongsPageState();
}

class _AddSongsPageState extends ConsumerState<AddSongsPage> {
  final _search = TextEditingController();
  final _selected = <String>{};
  _Source _source = _Source.library;
  bool _saving = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || _selected.isEmpty) return;
    final repo = ref.read(playlistRepositoryProvider);
    final l10n = AppLocalizations.of(context)!;
    setState(() => _saving = true);
    try {
      await repo.addTracks(widget.playlistId, _selected.toList());
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ref.read(undoControllerProvider.notifier).pushMessage(l10n.playlistLoadFailed);
      return;
    }
    if (!mounted) return;
    AppHaptics.lightImpact();
    // A failed count refresh must not invite a second write.
    int? count;
    try {
      count = await repo.watchItemCount(widget.playlistId).first;
    } catch (_) {
      count = null;
    }
    if (!mounted) return;
    final summary = ref
        .read(playlistsProvider)
        .value
        ?.where((p) => p.id == widget.playlistId)
        .firstOrNull;
    final name = widget.playlistName ?? summary?.name ?? l10n.playlistsTitle;
    ref
        .read(undoControllerProvider.notifier)
        .pushMessage(
          count == null ? l10n.addedToPlaylist(name) : l10n.addedToPlaylistCount(count, name),
          tone: UndoTone.success,
        );
    setState(() => _saving = false);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final query = _search.text.trim().toLowerCase();
    final params = TrackListParams(
      search: query,
      sort: TrackSort.title,
      favoritesOnly: _source == _Source.favorites,
    );
    final recent = _source == _Source.recent;
    final result = recent
        ? ref
              .watch(_history)
              .whenData(
                (items) => items
                    .map((e) => e.toTrack())
                    .where(
                      (t) =>
                          t.title.toLowerCase().contains(query) ||
                          t.artistName.toLowerCase().contains(query),
                    )
                    .toList(),
              )
        : ref.watch(pagedTracksProvider(params));
    final labels = [l10n.allMusic, l10n.favoritesTitle, l10n.recentTitle];
    final tracks = result.value ?? const <Track>[];
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: BorderSide.none,
    );
    void loadMore() {
      if (recent) return;
      final pager = ref.read(pagedTracksProvider(params).notifier);
      if (pager.canLoadMore()) pager.loadMore();
    }

    return PopScope(
      canPop: !_saving,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: browseHorizontalInset(context)),
          child: Column(
            children: [
              SizedBox(
                height: 64,
                child: NavigationToolbar(
                  leading: UiIconButton(
                    plain: true,
                    icon: MinusicIcons.back,
                    semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
                    onPressed: () => Navigator.maybePop(context),
                  ),
                  middle: Text(
                    l10n.playlistAddSongs,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: colors.text, fontSize: 24, fontWeight: FontWeight.w600),
                  ),
                  trailing: UiButton(
                    label: _selected.isEmpty
                        ? l10n.addAction
                        : '${l10n.addAction} (${_selected.length})',
                    padding: EdgeInsets.zero,
                    variant: UiButtonVariant.text,
                    onPressed: _selected.isEmpty || _saving ? null : _save,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('playlist-add-songs-search'),
                controller: _search,
                textInputAction: TextInputAction.search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: l10n.searchTracksHint,
                  filled: true,
                  fillColor: colors.surface,
                  prefixIcon: const MinusicIcon(MinusicIcons.search, size: 20),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : UiIconButton(
                          plain: true,
                          icon: MinusicIcons.close,
                          semanticLabel: l10n.clearSearch,
                          tooltip: l10n.clearSearch,
                          onPressed: () => setState(_search.clear),
                        ),
                  border: outline,
                  enabledBorder: outline,
                  focusedBorder: outline,
                ),
              ),
              const SizedBox(height: 10),
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: colors.line)),
                ),
                child: Row(
                  children: [
                    for (final source in _Source.values)
                      Expanded(
                        child: UiPressable(
                          selected: source == _source,
                          onTap: () {
                            if (source == _source) return;
                            AppHaptics.selectionClick();
                            setState(() => _source = source);
                          },
                          builder: (context, pressed) => Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: Text(
                                  labels[source.index],
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: source == _source
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                    color: source == _source || pressed
                                        ? colors.accentFg
                                        : colors.muted,
                                  ),
                                ),
                              ),
                              Container(
                                width: 26,
                                height: 3,
                                decoration: BoxDecoration(
                                  color: source == _source ? colors.accentFg : null,
                                  borderRadius: BorderRadius.circular(1.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: result.hasError
                    ? BrowseMessage(
                        icon: MinusicIcons.circleAlert,
                        message: l10n.libraryReadFailed,
                        actionLabel: l10n.retry,
                        onAction: () {
                          if (recent) {
                            ref.invalidate(_history);
                          } else {
                            ref.invalidate(pagedTracksProvider(params));
                          }
                        },
                      )
                    : result.isLoading && tracks.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : tracks.isEmpty
                    ? BrowseMessage(
                        icon: MinusicIcons.searchX,
                        message: query.isNotEmpty
                            ? l10n.searchNoResults
                            : recent
                            ? l10n.recentEmpty
                            : _source == _Source.favorites
                            ? l10n.favoritesEmpty
                            : l10n.searchNoResults,
                      )
                    : NotificationListener<ScrollNotification>(
                        key: ValueKey((_source, query)),
                        onNotification: (event) {
                          if (event.metrics.extentAfter < 240) loadMore();
                          return false;
                        },
                        child: ListView.builder(
                          key: const Key('playlist-add-songs-list'),
                          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: EdgeInsets.only(
                            top: 6,
                            bottom: bottomContentInset(context, discVisible: true),
                          ),
                          itemCount:
                              tracks.length +
                              (!recent &&
                                      ref.read(pagedTracksProvider(params).notifier).canLoadMore()
                                  ? 1
                                  : 0),
                          itemBuilder: (context, index) {
                            if (index == tracks.length) {
                              return UiButton(
                                key: const Key('playlist-add-songs-load-more'),
                                label: l10n.loadMore,
                                onPressed: loadMore,
                                variant: UiButtonVariant.text,
                              );
                            }
                            final track = tracks[index];
                            return TrackTile(
                              key: ValueKey('playlist-add-${track.id}'),
                              data: TrackTileData.fromTrack(track),
                              selecting: true,
                              showSelectionCover: true,
                              selected: _selected.contains(track.id),
                              onSelect: () {
                                if (_saving) return;
                                AppHaptics.selectionClick();
                                setState(() {
                                  if (!_selected.remove(track.id)) _selected.add(track.id);
                                });
                              },
                            );
                          },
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
