// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/data/classification_service.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/preset_genres.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';

/// Manual classification panel (docs/design/PAGES.md 3).
///
/// Preset categories are multi-select; 「未分类」 is exclusive with everything
/// else. The raw tag values stay read-only below the list, because a manual
/// choice never erases what the file actually carried (AGENTS.md 6). Saving
/// goes through ClassificationService, the only writer for genre overrides,
/// and undo restores the effective set that was read when the panel opened.
Future<void> showGenrePicker(BuildContext context, {required String trackId}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => _GenrePickerSheet(trackId: trackId),
  );
}

class _GenrePickerSheet extends ConsumerStatefulWidget {
  const _GenrePickerSheet({required this.trackId});

  final String trackId;

  @override
  ConsumerState<_GenrePickerSheet> createState() => _GenrePickerSheetState();
}

class _GenrePickerSheetState extends ConsumerState<_GenrePickerSheet> {
  Set<String>? _draft;
  var _saving = false;
  var _showFeedback = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final detailAsync = ref.watch(trackDetailProvider(widget.trackId));
    final genresAsync = ref.watch(browseGenresProvider);
    final media = MediaQuery.of(context);
    final detail = detailAsync.value;
    final genres = genresAsync.value;
    final loading = detailAsync.isLoading || genresAsync.isLoading;
    final ready =
        !loading &&
        !detailAsync.hasError &&
        !genresAsync.hasError &&
        detail != null &&
        genres != null;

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
                        l10n.genresPanelTitle,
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
              if (loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (!loading && !ready)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.trackInfoUnavailable, style: TextStyle(color: colors.muted)),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(onPressed: _retry, child: Text(l10n.retry)),
                      ),
                    ],
                  ),
                ),
              if (ready) ...[
                Flexible(child: _genreList(l10n, colors, detail, genres)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
                  child: FilledButton(
                    onPressed: _saving ? null : () => _save(detail),
                    child: Text(l10n.save),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _genreList(
    AppLocalizations l10n,
    AppColors colors,
    TrackDetail detail,
    List<GenreSummary> genres,
  ) {
    final draft = _draft ?? _editableSelection(detail).toSet();
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
      children: [
        Text(
          detail.hasManualOverride ? l10n.genresManualNote : l10n.genresAutoNote,
          style: TextStyle(color: colors.muted, fontSize: 12),
        ),
        const SizedBox(height: 4),
        for (final genre in genres)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: draft.contains(genre.id),
            onChanged: _saving ? null : (checked) => _toggle(genre.id, checked ?? false, detail),
            title: Text(genre.name),
            subtitle: Text(l10n.trackCount(genre.trackCount)),
          ),
        const SizedBox(height: 4),
        Text(l10n.genresUnclassifiedNote, style: TextStyle(color: colors.muted, fontSize: 12)),
        const SizedBox(height: 16),
        Text(
          l10n.genresRawLabel,
          style: TextStyle(color: colors.text, fontSize: 12, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(detail.rawGenreTags.isEmpty ? l10n.unknownGenre : detail.rawGenreTags.join('、')),
      ],
    );
  }

  void _toggle(String genreId, bool checked, TrackDetail detail) {
    final next = Set<String>.of(_draft ?? _editableSelection(detail));
    if (checked) {
      if (genreId == unclassifiedGenreId) {
        next
          ..clear()
          ..add(unclassifiedGenreId);
      } else {
        next
          ..remove(unclassifiedGenreId)
          ..add(genreId);
      }
    } else {
      next.remove(genreId);
    }
    setState(() => _draft = next);
  }

  Future<void> _save(TrackDetail detail) async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context)!;
    final service = ref.read(classificationServiceProvider);
    final notifier = ref.read(undoControllerProvider.notifier);
    final container = ProviderScope.containerOf(context, listen: false);
    final provider = trackDetailProvider(widget.trackId);
    final before = detail.manualGenreIds.toSet();
    final selection = _draft ?? _editableSelection(detail);
    setState(() => _saving = true);
    try {
      final result = await service.saveGenreOverrides(widget.trackId, selection);
      if (result.changed) {
        notifier.push(
          UndoAction(
            message: l10n.genresSaved,
            revert: () async {
              await service.saveGenreOverrides(widget.trackId, before);
              container.invalidate(provider);
            },
          ),
        );
      }
      if (mounted) Navigator.of(context).pop();
      container.invalidate(provider);
    } catch (_) {
      notifier.pushMessage(l10n.genresSaveFailed);
      if (mounted) {
        setState(() {
          _saving = false;
          _showFeedback = true;
        });
      }
    }
  }

  void _retry() {
    setState(() => _draft = null);
    ref.invalidate(trackDetailProvider(widget.trackId));
    ref.invalidate(browseGenresProvider);
  }
}

Set<String> _editableSelection(TrackDetail detail) =>
    detail.effectiveGenreIds.where(editableManualGenreIds.contains).toSet();

double _sheetMaxHeight(MediaQueryData media) {
  final available = media.size.height - media.viewInsets.bottom - media.padding.top;
  final height = available * 0.9;
  return height < 240 ? 240 : height;
}
