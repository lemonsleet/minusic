import 'dart:io';

import 'package:minusic/shared/widgets/playlist_picker_sheet.dart';

import 'package:minusic/features/library/ui/track_edit_page.dart';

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
import 'package:minusic/shared/widgets/track_tile.dart';
import 'package:minusic/shared/widgets/app_surface_card.dart';
import 'package:minusic/shared/widgets/bottom_clearance.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/haptics.dart';

class TrackInfoPage extends ConsumerStatefulWidget {
  const TrackInfoPage({super.key, required this.trackId});
  final String trackId;

  @override
  ConsumerState<TrackInfoPage> createState() => _TrackInfoPageState();
}

class _TrackInfoPageState extends ConsumerState<TrackInfoPage> {
  String get trackId => widget.trackId;

  Future<void> _openEditor() async {
    AppHaptics.selectionClick();
    final prefix = browseBranchPrefix(context);
    await context.push<bool>('$prefix/tracks/$trackId/edit');
    if (!mounted) return;
    ref.invalidate(trackDetailProvider(trackId));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final failed = FailedTrackScope.contains(context, trackId);
    final detail = ref.watch(trackDetailProvider(trackId));
    final prefix = browseBranchPrefix(context);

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
            icon: MinusicIcons.circleAlert,
            message: l10n.trackInfoUnavailable,
            actionLabel: l10n.retry,
            onAction: () => ref.invalidate(trackDetailProvider(trackId)),
          ),
          data: (value) => value == null
              ? BrowseMessage(icon: MinusicIcons.musicOff, message: l10n.trackInfoUnavailable)
              : SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    18,
                    10,
                    18,
                    bottomContentInset(context, discVisible: true),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _TopBar(onBack: () => Navigator.of(context).maybePop(), onEdit: _openEditor),
                      const SizedBox(height: 18),
                      _HeroCard(value: value, failed: failed),
                      const SizedBox(height: 14),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final actions = [
                            UiButton(
                              label: l10n.editTrack,
                              icon: MinusicIcons.edit,
                              onPressed: _openEditor,
                              padding: const EdgeInsets.all(10),
                            ),
                            UiButton(
                              label: l10n.addToPlaylist,
                              icon: MinusicIcons.listPlus,
                              variant: UiButtonVariant.secondary,
                              padding: const EdgeInsets.all(10),
                              onPressed: () {
                                AppHaptics.selectionClick();
                                showPlaylistPicker(context, trackIds: [trackId]);
                              },
                            ),
                          ];
                          if (constraints.maxWidth < 300 ||
                              MediaQuery.textScalerOf(context).scale(14) > 17) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 10,
                              children: actions,
                            );
                          }
                          return Row(
                            spacing: 10,
                            children: [for (final action in actions) Expanded(child: action)],
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      _LyricsPreviewCard(
                        value: value,
                        onAdd: () async {
                          AppHaptics.selectionClick();
                          final saved = await showAddLyrics(context, trackId, value);
                          if (mounted && saved == true) {
                            ref.invalidate(trackDetailProvider(trackId));
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      _InfoCard(
                        title: l10n.musicInfoSection,
                        rows: [
                          _LabelValueRow(
                            icon: MinusicIcons.music,
                            label: l10n.trackArtistLabel,
                            value: value.artistName.trim().isEmpty
                                ? l10n.unknownArtist
                                : value.artistName,
                          ),
                          _LabelValueRow(
                            icon: MinusicIcons.disc,
                            label: l10n.album,
                            value: value.albumName?.trim().isNotEmpty == true
                                ? value.albumName!
                                : '--',
                          ),
                          if ((value.durationMs ?? 0) > 0)
                            _LabelValueRow(
                              icon: MinusicIcons.clock,
                              label: l10n.duration,
                              value: _duration(value.durationMs!),
                            ),
                          _LabelValueRow(
                            icon: MinusicIcons.disc,
                            label: l10n.format,
                            value: _format(l10n, value),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _InfoCard(
                        title: l10n.fileAndSourceSection,
                        rows: [
                          _LabelValueRow(
                            icon: !failed && value.availability == 'available'
                                ? MinusicIcons.check
                                : MinusicIcons.musicOff,
                            label: l10n.availability,
                            value: failed
                                ? l10n.trackUnplayable
                                : browseAvailabilityLabel(l10n, value.availability),
                          ),
                          _LabelValueRow(
                            icon: MinusicIcons.folderOpen,
                            label: l10n.musicFileSize,
                            value: _fileSize(value.sizeBytes),
                          ),
                          _LabelValueRow(
                            icon: MinusicIcons.folderOpen,
                            label: l10n.trackSourceLabel,
                            value: '${value.sourceName} · ${value.sourceStatus}',
                          ),
                          _LabelValueRow(
                            icon: MinusicIcons.forward,
                            label: l10n.trackPathLabel,
                            value: value.relativePath,
                            selectable: true,
                          ),
                        ],
                        footer: UiButton(
                          label: l10n.trackViewSources,
                          variant: UiButtonVariant.secondary,
                          icon: MinusicIcons.linkIcon,
                          onPressed: () => context.push('$prefix/sources'),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  static String _fileSize(int? bytes) {
    if (bytes == null || bytes < 0) return '--';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1048576) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1048576).toStringAsFixed(2)} MB';
  }

  static String _duration(int ms) {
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
          child: UiIconButton(
            onPressed: onBack,
            icon: MinusicIcons.back,
            iconSize: 22,
            plain: true,
            semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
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
                      child: MinusicIcon(MinusicIcons.edit, size: 18, color: colors.accentFg),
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
  const _HeroCard({required this.value, required this.failed});
  final bool failed;
  final TrackDetail value;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final l10n = AppLocalizations.of(context)!;
    final format = value.container ?? value.codec ?? value.mimeType?.split("/").last;
    final artist = value.artistName.trim().isEmpty ? l10n.unknownArtist : value.artistName;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(colors.surface, colors.accentSoft, 0.55)!, colors.surface],
        ),
        borderRadius: BorderRadius.circular(24),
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
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: colors.text,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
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
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if ((value.durationMs ?? 0) > 0)
                          _InfoTag(_TrackInfoPageState._duration(value.durationMs!)),
                        if (format != null && format.trim().isNotEmpty)
                          _InfoTag(format.toUpperCase()),
                        _StatusPill(
                          text: failed
                              ? l10n.trackUnplayable
                              : browseAvailabilityLabel(l10n, value.availability),
                          active: !failed && value.availability == 'available',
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
    child: MinusicIcon(MinusicIcons.disc, color: colors.accentFg, size: 44),
  );
}

class _InfoTag extends StatelessWidget {
  const _InfoTag(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.line),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: colors.accentFg,
          fontSize: 11,
          height: 1.4,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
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
          Flexible(
            child: Text(text, style: TextStyle(color: colors.text, fontSize: 11.5)),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.title, required this.rows, this.footer});
  final String title;
  final List<Widget> rows;
  final Widget? footer;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return AppSurfaceCard(
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: colors.text),
          ),
          const SizedBox(height: 12),
          for (final (i, row) in rows.indexed) ...[
            if (i > 0) ColoredBox(color: colors.line, child: const SizedBox(height: 1)),
            Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: row),
          ],
          if (footer != null) ...[const SizedBox(height: 12), footer!],
        ],
      ),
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
    final preview = raw.isEmpty ? '' : lyricsPreviewText(raw, maxLines: null);
    return AppSurfaceCard(
      key: const Key('track-info-lyrics-card'),
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Text(
                l10n.lyricsSection,
                style: TextStyle(color: colors.text, fontSize: 15, fontWeight: FontWeight.w700),
              ),
              if (raw.isNotEmpty)
                _InfoTag(
                  [
                    isLrcLyrics(raw) ? l10n.lrcLyricsLabel : l10n.plainLyricsLabel,
                    ?value.lyricsFileName,
                  ].join(' · '),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (raw.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 18),
              child: Column(
                spacing: 8,
                children: [
                  MinusicIcon(MinusicIcons.file, color: colors.muted, size: 20),
                  Text(
                    l10n.lyricsEmptyPreview,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.muted, fontSize: 13, height: 1.5),
                  ),
                  UiButton(variant: UiButtonVariant.text, onPressed: onAdd, label: l10n.addLyrics),
                ],
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 188),
              child: SingleChildScrollView(
                primary: false,
                child: Text(
                  preview.isEmpty ? raw : preview,
                  style: TextStyle(color: colors.text, fontSize: 14, height: 1.85),
                ),
              ),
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
  final MinusicIconData icon;
  final String label;
  final String value;
  final bool selectable;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.accentSoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: ExcludeSemantics(child: MinusicIcon(icon, size: 17, color: colors.accentFg)),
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
