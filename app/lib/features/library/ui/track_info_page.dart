// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/genre_picker_sheet.dart';

class TrackInfoPage extends ConsumerWidget {
  const TrackInfoPage({super.key, required this.trackId});
  final String trackId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final detail = ref.watch(trackDetailProvider(trackId));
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
            onAction: () => ref.invalidate(trackDetailProvider(trackId)),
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
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await showGenrePicker(context, trackId: trackId);
                        ref.invalidate(trackDetailProvider(trackId));
                      },
                      icon: const Icon(Icons.category_outlined),
                      label: Text(l10n.editGenres),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => context.push('$prefix/sources'),
                      icon: const Icon(Icons.link),
                      label: Text(l10n.trackViewSources),
                    ),
                  ],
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
