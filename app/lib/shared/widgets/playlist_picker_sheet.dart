// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/collections_failure.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/app_bottom_sheet.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';

/// Adds one or more tracks to a playlist (docs/design/PAGES.md 3).
///
/// The sheet filters playlists by name, shows each playlist with its track
/// count, and creates a new playlist inline. Duplicate additions are never
/// silently deduplicated: when the playlist already contains one of the
/// tracks the panel says so, and the same row still adds another item.
/// Completes with true only when tracks were committed to a playlist; dismissing
/// the sheet returns false so callers can preserve the current selection.
Future<bool?> showPlaylistPicker(BuildContext context, {required List<String> trackIds}) {
  return showAppBottomSheet<bool>(
    context: context,
    builder: (sheetContext) => _PlaylistPickerSheet(trackIds: trackIds),
  );
}

class _PlaylistPickerSheet extends ConsumerStatefulWidget {
  const _PlaylistPickerSheet({required this.trackIds});

  final List<String> trackIds;

  @override
  ConsumerState<_PlaylistPickerSheet> createState() => _PlaylistPickerSheetState();
}

class _PlaylistPickerSheetState extends ConsumerState<_PlaylistPickerSheet> {
  final _search = TextEditingController();
  final _name = TextEditingController();
  var _query = '';
  String? _nameError;
  String? _duplicateNoticeFor;
  var _busy = false;
  var _showFeedback = false;

  @override
  void dispose() {
    _search.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final playlists = ref.watch(playlistsProvider);
    final media = MediaQuery.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: _sheetMaxHeight(media)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 8, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.addToPlaylist,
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
              ),
              if (_showFeedback)
                const Padding(padding: EdgeInsets.fromLTRB(18, 0, 18, 8), child: UndoFeedback()),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
                child: TextField(
                  controller: _search,
                  onChanged: (value) => setState(() => _query = value.trim()),
                  decoration: InputDecoration(
                    hintText: l10n.playlistSearchHint,
                    prefixIcon: const Icon(Icons.search),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              Flexible(child: _playlistList(l10n, colors, playlists)),
              Divider(height: 1, color: colors.line),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.newPlaylist,
                      style: TextStyle(color: colors.text, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _name,
                      textInputAction: TextInputAction.done,
                      onChanged: (_) {
                        if (_nameError != null) setState(() => _nameError = null);
                      },
                      onSubmitted: (_) => _createAndAdd(),
                      decoration: appInputDecoration(
                        context: context,
                        labelText: l10n.playlistName,
                        errorText: _nameError,
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      style: appFilledButtonStyle(context),
                      onPressed: _busy ? null : _createAndAdd,
                      child: Text(l10n.create),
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

  Widget _playlistList(
    AppLocalizations l10n,
    AppColors colors,
    AsyncValue<List<PlaylistSummary>> playlists,
  ) {
    return playlists.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
        child: Row(
          children: [
            Expanded(child: Text(l10n.playlistLoadFailed)),
            TextButton(onPressed: () => ref.invalidate(playlistsProvider), child: Text(l10n.retry)),
          ],
        ),
      ),
      data: (items) {
        if (items.isEmpty) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Text(l10n.noPlaylists, style: TextStyle(color: colors.muted)),
          );
        }
        final query = _query.toLowerCase();
        final filtered = query.isEmpty
            ? items
            : items.where((playlist) => playlist.name.toLowerCase().contains(query)).toList();
        if (filtered.isEmpty) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Text(l10n.searchNoResults, style: TextStyle(color: colors.muted)),
          );
        }
        return ListView.builder(
          shrinkWrap: true,
          itemCount: filtered.length,
          itemBuilder: (context, index) => _playlistTile(l10n, colors, filtered[index]),
        );
      },
    );
  }

  Widget _playlistTile(AppLocalizations l10n, AppColors colors, PlaylistSummary playlist) {
    final duplicate = _duplicateNoticeFor == playlist.id;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetActionRow(
          icon: Icons.queue_music_rounded,
          label: playlist.name,
          subtitle: l10n.trackCount(playlist.itemCount),
          trailing: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: colors.accentSoft, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: ExcludeSemantics(
              child: Icon(Icons.add_rounded, size: 18, color: colors.accentFg),
            ),
          ),
          enabled: !_busy,
          onTap: () => _onPlaylistTap(playlist),
        ),
        if (duplicate)
          Padding(
            padding: const EdgeInsets.fromLTRB(76, 0, 20, 6),
            child: Semantics(
              liveRegion: true,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  l10n.playlistAlreadyContains,
                  style: TextStyle(color: colors.accentFg, fontSize: 12),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _onPlaylistTap(PlaylistSummary playlist) async {
    if (_busy) return;
    if (_duplicateNoticeFor != playlist.id) {
      setState(() => _busy = true);
      var contains = false;
      try {
        final items = await ref.read(playlistRepositoryProvider).watchItems(playlist.id).first;
        final ids = widget.trackIds.toSet();
        contains = items.any((item) => ids.contains(item.trackId));
      } catch (_) {
        contains = false;
      }
      if (!mounted) return;
      setState(() {
        _busy = false;
        _duplicateNoticeFor = contains ? playlist.id : null;
      });
      if (contains) return;
    }
    await _addToPlaylist(playlist.id, playlist.name);
  }

  Future<void> _addToPlaylist(String playlistId, String playlistName) async {
    if (_busy || widget.trackIds.isEmpty) return;
    final l10n = AppLocalizations.of(context)!;
    final repository = ref.read(playlistRepositoryProvider);
    final notifier = ref.read(undoControllerProvider.notifier);
    setState(() => _busy = true);
    final itemIds = <String>[];
    var skipped = 0;
    for (final trackId in widget.trackIds) {
      try {
        itemIds.add(await repository.addTrack(playlistId, trackId));
      } catch (_) {
        skipped += 1;
      }
    }
    if (itemIds.isEmpty) {
      notifier.pushMessage(l10n.batchPartialResult(0, skipped));
      if (mounted) {
        setState(() {
          _busy = false;
          _showFeedback = true;
        });
      }
      return;
    }
    notifier.push(
      UndoAction(
        message: skipped > 0
            ? l10n.batchPartialResult(itemIds.length, skipped)
            : widget.trackIds.length == 1
            ? l10n.addedToPlaylist(playlistName)
            : l10n.addedToPlaylistCount(itemIds.length, playlistName),
        tone: skipped > 0 ? UndoTone.warning : UndoTone.success,
        revert: () async {
          for (final itemId in itemIds.reversed) {
            await repository.removeItem(itemId);
          }
        },
      ),
    );
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _createAndAdd() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = l10n.playlistNameEmpty);
      return;
    }
    final repository = ref.read(playlistRepositoryProvider);
    setState(() {
      _busy = true;
      _nameError = null;
    });
    final String playlistId;
    try {
      playlistId = await repository.createPlaylist(name);
    } on CollectionsFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _nameError = switch (failure.kind) {
          'name_taken' => l10n.playlistNameTaken,
          'empty_name' => l10n.playlistNameEmpty,
          _ => null,
        };
      });
      if (_nameError == null) _warn(l10n.playlistLoadFailed);
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _warn(l10n.playlistLoadFailed);
      return;
    }
    await _addToPlaylist(playlistId, name);
  }

  void _warn(String message) {
    ref.read(undoControllerProvider.notifier).pushMessage(message);
    if (mounted) setState(() => _showFeedback = true);
  }
}

double _sheetMaxHeight(MediaQueryData media) {
  final available = media.size.height - media.viewInsets.bottom - media.padding.top;
  final height = available * 0.9;
  return height < 240 ? 240 : height;
}
