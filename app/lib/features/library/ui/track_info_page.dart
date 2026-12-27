import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/track_editor_repository.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/app_surface_card.dart';
import 'package:minusic/shared/widgets/genre_picker_sheet.dart';

class TrackInfoPage extends ConsumerStatefulWidget {
  const TrackInfoPage({super.key, required this.trackId});
  final String trackId;

  @override
  ConsumerState<TrackInfoPage> createState() => _TrackInfoPageState();
}

class _TrackInfoPageState extends ConsumerState<TrackInfoPage> {
  String get trackId => widget.trackId;

  Future<void> _openEditor() async {
    final prefix = browseBranchPrefix(context);
    await context.push<bool>('$prefix/tracks/$trackId/edit');
    if (!mounted) return;
    ref.invalidate(trackDetailProvider(trackId));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final detail = ref.watch(trackDetailProvider(trackId));
    final prefix = browseBranchPrefix(context);
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(colors.background, colors.accentSoft, 0.5)!, colors.background],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: detail.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => BrowseMessage(
            icon: Icons.error_outline,
            message: l10n.trackInfoUnavailable,
            actionLabel: l10n.retry,
            onAction: () => ref.invalidate(trackDetailProvider(trackId)),
          ),
          data: (value) => value == null
              ? BrowseMessage(icon: Icons.music_off, message: l10n.trackInfoUnavailable)
              : SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(18, 10, 18, 122 + bottomInset),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _TopBar(onBack: () => Navigator.of(context).maybePop(), onEdit: _openEditor),
                      const SizedBox(height: 18),
                      _HeroCard(value: value),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _openEditor,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(48, 50),
                                backgroundColor: colors.accent,
                                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 19),
                              label: Text(l10n.editTrack),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                await showGenrePicker(context, trackId: trackId);
                                if (!mounted) return;
                                ref.invalidate(trackDetailProvider(trackId));
                              },
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(48, 50),
                                foregroundColor: colors.accentFg,
                                backgroundColor: colors.accentSoft.withValues(alpha: 0.45),
                                side: BorderSide(color: colors.accent.withValues(alpha: 0.3)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              icon: const Icon(Icons.category_outlined, size: 19),
                              label: Text(l10n.editGenres),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      _LyricsPreviewCard(value: value, onAdd: _openEditor),
                      const SizedBox(height: 22),
                      _SectionHeader(icon: Icons.queue_music_rounded, title: l10n.musicInfoSection),
                      const SizedBox(height: 10),
                      AppSurfaceCard(
                        radius: 22,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _LabelValueRow(
                              icon: Icons.album_outlined,
                              label: l10n.album,
                              value: value.albumName?.trim().isNotEmpty == true
                                  ? value.albumName!
                                  : '--',
                            ),
                            const SizedBox(height: 14),
                            _GenreChipsBlock(
                              label: l10n.trackManualGenresLabel,
                              genres: value.effectiveGenreNames,
                              emptyLabel: l10n.unknownGenre,
                            ),
                            const SizedBox(height: 14),
                            _RawTagsRow(
                              label: l10n.trackRawGenresLabel,
                              text: value.rawGenreTags.isEmpty
                                  ? l10n.unknownGenre
                                  : value.rawGenreTags.join('、'),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _StatTile(
                                    icon: Icons.schedule_rounded,
                                    label: l10n.duration,
                                    value: _duration(value.durationMs),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _StatTile(
                                    icon: Icons.audio_file_outlined,
                                    label: l10n.format,
                                    value: _format(l10n, value),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      _SectionHeader(
                        icon: Icons.folder_open_outlined,
                        title: l10n.fileAndSourceSection,
                      ),
                      const SizedBox(height: 10),
                      AppSurfaceCard(
                        radius: 22,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 14),
                            _AvailabilityRow(
                              label: l10n.availability,
                              text: browseAvailabilityLabel(l10n, value.availability),
                              available: value.availability == 'available',
                            ),
                            const SizedBox(height: 14),
                            _LabelValueRow(
                              icon: Icons.source_outlined,
                              label: l10n.trackSourceLabel,
                              value: '${value.sourceName} · ${value.sourceStatus}',
                            ),
                            const SizedBox(height: 14),
                            _LabelValueRow(
                              icon: Icons.subdirectory_arrow_right_rounded,
                              label: l10n.trackPathLabel,
                              value: value.relativePath,
                              selectable: true,
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: () => context.push('$prefix/sources'),
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  foregroundColor: colors.accentFg,
                                  backgroundColor: colors.accentSoft.withValues(alpha: 0.55),
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon: const Icon(Icons.link_rounded, size: 18),
                                label: Text(l10n.trackViewSources),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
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

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onBack, required this.onEdit});
  final VoidCallback onBack;
  final VoidCallback onEdit;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final l10n = AppLocalizations.of(context)!;
    return Row(
      children: [
        Material(
          color: colors.surface,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: IconButton(
            onPressed: onBack,
            icon: Icon(Icons.arrow_back_rounded, color: colors.text, size: 22),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          ),
        ),
        Expanded(
          child: Text(
            l10n.trackInfo,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w600, color: colors.text),
          ),
        ),
        Material(
          color: colors.accentSoft,
          borderRadius: BorderRadius.circular(15),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const Key('track-info-edit'),
            onTap: onEdit,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 28),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(
                      child: Icon(Icons.edit_outlined, size: 17, color: colors.accentFg),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      l10n.editShort,
                      style: TextStyle(
                        color: colors.accentFg,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.value});
  final TrackDetail value;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final l10n = AppLocalizations.of(context)!;
    final artist = value.artistName.trim().isEmpty ? l10n.unknownArtist : value.artistName;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(colors.surface, colors.accentSoft, 0.55)!, colors.surface],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: colors.line.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: colors.text.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: colors.text.withValues(alpha: 0.12),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: value.artworkRef == null
                      ? _CoverPlaceholder(colors: colors)
                      : Image.file(
                          File(value.artworkRef!),
                          fit: BoxFit.cover,
                          cacheWidth: 420,
                          cacheHeight: 420,
                          errorBuilder: (_, _, _) => _CoverPlaceholder(colors: colors),
                        ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(color: colors.text, fontWeight: FontWeight.w600, height: 1.2),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      artist,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: colors.muted, fontWeight: FontWeight.w400),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _StatusPill(
                          text: browseAvailabilityLabel(l10n, value.availability),
                          active: value.availability == 'available',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CoverPlaceholder extends StatelessWidget {
  const _CoverPlaceholder({required this.colors});
  final AppColors colors;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [colors.accentSoft, Color.lerp(colors.accentSoft, colors.accent, 0.18)!],
      ),
    ),
    alignment: Alignment.center,
    child: Icon(Icons.album_outlined, color: colors.accentFg, size: 44),
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.text, required this.active});
  final String text;
  final bool active;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: active ? colors.accentSoft : colors.line.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? colors.accent : colors.muted,
            ),
          ),
          const SizedBox(width: 6),
          Text(text, style: TextStyle(color: colors.text, fontSize: 11.5)),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.title});
  final IconData icon;
  final String title;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Row(
      children: [
        ExcludeSemantics(child: Icon(icon, size: 19, color: colors.accentFg)),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: colors.text, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _LyricsPreviewCard extends StatelessWidget {
  const _LyricsPreviewCard({required this.value, required this.onAdd});
  final TrackDetail value;
  final VoidCallback onAdd;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final l10n = AppLocalizations.of(context)!;
    final raw = value.lyricsText?.trim() ?? '';
    final preview = raw.isEmpty ? '' : lyricsPreviewText(raw, maxLines: 4);
    return AppSurfaceCard(
      key: const Key('track-info-lyrics-card'),
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: ExcludeSemantics(
                  child: Icon(Icons.lyrics_outlined, size: 20, color: colors.accentFg),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.lyricsSection,
                  style: TextStyle(color: colors.text, fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
              if (raw.isNotEmpty)
                Text(
                  isLrcLyrics(raw) ? l10n.lrcLyricsLabel : l10n.plainLyricsLabel,
                  style: TextStyle(color: colors.accentFg, fontSize: 11.5),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (raw.isEmpty) ...[
            Text(
              l10n.lyricsEmptyPreview,
              style: TextStyle(color: colors.muted, fontSize: 13.5, height: 1.5),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onAdd,
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: colors.accentFg,
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(l10n.addLyrics),
              ),
            ),
          ] else
            Text(
              preview.isEmpty ? raw : preview,
              maxLines: 5,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: colors.text, fontSize: 15, height: 1.65),
            ),
        ],
      ),
    );
  }
}

class _LabelValueRow extends StatelessWidget {
  const _LabelValueRow({
    required this.icon,
    required this.label,
    required this.value,
    this.selectable = false,
  });
  final IconData icon;
  final String label;
  final String value;
  final bool selectable;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: ExcludeSemantics(child: Icon(icon, size: 20, color: colors.muted)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: colors.muted, fontSize: 12.5)),
              const SizedBox(height: 4),
              if (selectable)
                SelectableText(
                  value,
                  style: TextStyle(color: colors.text, fontSize: 14.5, height: 1.4),
                )
              else
                Text(value, style: TextStyle(color: colors.text, fontSize: 14.5, height: 1.4)),
            ],
          ),
        ),
      ],
    );
  }
}

class _GenreChipsBlock extends StatelessWidget {
  const _GenreChipsBlock({required this.label, required this.genres, required this.emptyLabel});
  final String label;
  final List<String> genres;
  final String emptyLabel;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: colors.muted, fontSize: 12.5)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (genres.isEmpty)
              Text(emptyLabel, style: TextStyle(color: colors.muted))
            else
              for (final genre in genres)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(genre, style: TextStyle(color: colors.accentFg, fontSize: 12.5)),
                ),
          ],
        ),
      ],
    );
  }
}

class _RawTagsRow extends StatelessWidget {
  const _RawTagsRow({required this.label, required this.text});
  final String label;
  final String text;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: colors.muted, fontSize: 12.5)),
        const SizedBox(height: 4),
        Text(text, style: TextStyle(color: colors.text, fontSize: 14, height: 1.4)),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Color.lerp(colors.surface, colors.accentSoft, 0.32),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(child: Icon(icon, size: 16, color: colors.accentFg)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(label, style: TextStyle(color: colors.muted, fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: colors.text,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _AvailabilityRow extends StatelessWidget {
  const _AvailabilityRow({required this.label, required this.text, required this.available});
  final String label;
  final String text;
  final bool available;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: ExcludeSemantics(
            child: Icon(
              Icons.verified_outlined,
              size: 20,
              color: available ? colors.accentFg : colors.muted,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: colors.muted, fontSize: 12.5)),
              const SizedBox(height: 4),
              Text(text, style: TextStyle(color: colors.text, fontSize: 14.5)),
            ],
          ),
        ),
      ],
    );
  }
}
