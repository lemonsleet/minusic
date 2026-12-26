// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/genre_picker_panel.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';
import 'package:minusic/shared/widgets/playlist_picker_panel.dart';
import 'package:minusic/shared/widgets/track_inline_actions.dart';

enum _InlinePanel { none, playlist, genres }

/// Track info plus every page-inline song action (2026-12-26): favorite,
/// play next, add to queue, add to playlist and edit genres all live here
/// now that the song menu popup is gone. Playlist/genre pickers expand in
/// the page instead of opening a bottom sheet.
class TrackInfoPage extends ConsumerStatefulWidget {
  const TrackInfoPage({super.key, required this.trackId});
  final String trackId;

  @override
  ConsumerState<TrackInfoPage> createState() => _TrackInfoPageState();
}

class _TrackInfoPageState extends ConsumerState<TrackInfoPage> {
  var _panel = _InlinePanel.none;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final detail = ref.watch(trackDetailProvider(widget.trackId));
    final isFavorite = ref.watch(favoriteIdsProvider).value?.contains(widget.trackId) ?? false;
    final prefix = browseBranchPrefix(context);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 122 + MediaQuery.viewPaddingOf(context).bottom),
        child: detail.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => BrowseMessage(
            icon: Icons.error_outline,
            message: l10n.trackInfoUnavailable,
            actionLabel: l10n.retry,
            onAction: () => ref.invalidate(trackDetailProvider(widget.trackId)),
          ),
          data: (value) => value == null
              ? BrowseMessage(icon: Icons.music_off, message: l10n.trackInfoUnavailable)
              : ListView(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => context.pop(),
                          icon: const Icon(Icons.chevron_left),
                          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                          style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                        ),
                        Expanded(
                          child: Text(
                            l10n.trackInfo,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                    const UndoFeedback(),
                    const SizedBox(height: 16),
                    Text(
                      value.title,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 16),
                    _InfoRow(
                      label: l10n.artistsTitle,
                      value: value.artistName.isEmpty ? l10n.unknownArtist : value.artistName,
                    ),
                    _InfoRow(label: l10n.album, value: value.albumName ?? '--'),
                    _InfoRow(
                      label: l10n.trackRawGenresLabel,
                      value: value.rawGenreTags.isEmpty
                          ? l10n.unknownGenre
                          : value.rawGenreTags.join('、'),
                    ),
                    _InfoRow(
                      label: l10n.trackManualGenresLabel,
                      value: value.effectiveGenreNames.isEmpty
                          ? l10n.unknownGenre
                          : value.effectiveGenreNames.join('、'),
                    ),
                    _InfoRow(label: l10n.duration, value: _duration(value.durationMs)),
                    _InfoRow(label: l10n.format, value: _format(l10n, value)),
                    _InfoRow(
                      label: l10n.availability,
                      value: browseAvailabilityLabel(l10n, value.availability),
                    ),
                    _InfoRow(
                      label: l10n.trackSourceLabel,
                      value: '${value.sourceName} · ${value.sourceStatus}',
                    ),
                    _InfoRow(label: l10n.trackPathLabel, value: value.relativePath),
                    const SizedBox(height: 16),
                    ..._actions(context, l10n, value, isFavorite, prefix),
                  ],
                ),
        ),
      ),
    );
  }

  List<Widget> _actions(
    BuildContext context,
    AppLocalizations l10n,
    TrackDetail value,
    bool isFavorite,
    String prefix,
  ) {
    final playable = value.availability != 'revoked';
    final reason = playable ? null : browseAvailabilityLabel(l10n, value.availability);
    final colors = Theme.of(context).extension<AppColors>()!;
    return [
      OutlinedButton.icon(
        onPressed: () => toggleTrackFavoriteInline(
          context,
          ref,
          trackId: widget.trackId,
          title: value.title,
          isFavorite: isFavorite,
        ),
        icon: Icon(
          isFavorite ? Icons.favorite : Icons.favorite_border,
          color: isFavorite ? colors.accent : null,
        ),
        label: Text(
          isFavorite ? l10n.unfavoriteTrack(value.title) : l10n.favoriteTrack(value.title),
        ),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: playable
            ? () => enqueueTrackInline(context, ref, trackId: widget.trackId, playNext: true)
            : null,
        icon: const Icon(Icons.queue_play_next),
        label: Text(l10n.playNextTrack),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: playable
            ? () => enqueueTrackInline(context, ref, trackId: widget.trackId, playNext: false)
            : null,
        icon: const Icon(Icons.playlist_add),
        label: Text(l10n.addToQueue),
      ),
      if (reason != null)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(reason, style: TextStyle(color: colors.accent, fontSize: 12)),
        ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => setState(
          () =>
              _panel = _panel == _InlinePanel.playlist ? _InlinePanel.none : _InlinePanel.playlist,
        ),
        icon: const Icon(Icons.playlist_add_check),
        label: Text(l10n.addToPlaylist),
      ),
      if (_panel == _InlinePanel.playlist)
        PlaylistPickerPanel(
          trackIds: [widget.trackId],
          onDone: () => setState(() => _panel = _InlinePanel.none),
        ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => setState(
          () => _panel = _panel == _InlinePanel.genres ? _InlinePanel.none : _InlinePanel.genres,
        ),
        icon: const Icon(Icons.category_outlined),
        label: Text(l10n.editGenres),
      ),
      if (_panel == _InlinePanel.genres)
        GenrePickerPanel(
          trackId: widget.trackId,
          onSaved: () {
            ref.invalidate(trackDetailProvider(widget.trackId));
            setState(() => _panel = _InlinePanel.none);
          },
        ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => context.push('$prefix/sources'),
        icon: const Icon(Icons.link),
        label: Text(l10n.trackViewSources),
      ),
    ];
  }

  static String _duration(int? ms) {
    if (ms == null || ms <= 0) return '--:--';
    final seconds = ms ~/ 1000;
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  static String _format(AppLocalizations l10n, TrackDetail value) {
    final parts = [
      value.container,
      value.codec,
      value.mimeType,
    ].whereType<String>().where((part) => part.trim().isNotEmpty).toSet().toList();
    return parts.isEmpty ? l10n.trackFormatUnknown : parts.join(' · ');
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(label, style: TextStyle(color: colors.muted)),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}
