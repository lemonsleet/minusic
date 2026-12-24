import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/library/data/classification_service.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/preset_genres.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';

/// Batch manual classification with all / mixed / none states. Only changed
/// tracks are submitted through ClassificationService.
Future<void> showBatchGenrePicker(BuildContext context, {required List<String> trackIds}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _BatchGenrePicker(trackIds: trackIds),
  );
}

class _BatchGenrePicker extends ConsumerStatefulWidget {
  const _BatchGenrePicker({required this.trackIds});
  final List<String> trackIds;
  @override
  ConsumerState<_BatchGenrePicker> createState() => _BatchGenrePickerState();
}

class _BatchGenrePickerState extends ConsumerState<_BatchGenrePicker> {
  final Map<String, Set<String>> _draft = {};
  final Set<String> _enabled = {};
  final Set<String> _disabled = {};
  var _loading = true;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    final service = ref.read(classificationServiceProvider);
    for (final id in widget.trackIds) {
      _draft[id] = await service.effectiveGenreIds(id);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final genres = ref.watch(browseGenresProvider).value ?? const <GenreSummary>[];
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(l10n.batchApplyGenres),
                trailing: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                  tooltip: l10n.close,
                ),
              ),
              if (_loading)
                const Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator())
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final genre in genres)
                        CheckboxListTile(
                          tristate: true,
                          value: _valueFor(genre.id),
                          title: Text(genre.name),
                          subtitle: Text(l10n.trackCount(genre.trackCount)),
                          onChanged: _saving ? null : (_) => _toggle(genre.id),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(l10n.genresUnclassifiedNote),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  onPressed: _loading || _saving ? null : _save,
                  child: Text(l10n.save),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool? _valueFor(String id) {
    if (_enabled.contains(id)) return true;
    if (_disabled.contains(id)) return false;
    final count = _draft.values.where((ids) => ids.contains(id)).length;
    if (count == 0) return false;
    return count == _draft.length ? true : null;
  }

  void _toggle(String id) {
    setState(() {
      final value = _valueFor(id);
      _enabled.remove(id);
      _disabled.remove(id);
      if (value == true) {
        _disabled.add(id);
      } else {
        _enabled.add(id);
        if (id == unclassifiedGenreId) {
          for (final genre in presetGenres) {
            _enabled.remove(genre.id);
            _disabled.add(genre.id);
          }
        } else {
          _enabled.remove(unclassifiedGenreId);
          _disabled.add(unclassifiedGenreId);
        }
      }
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _saving = true);
    final service = ref.read(classificationServiceProvider);
    final notifier = ref.read(undoControllerProvider.notifier);
    var changed = 0;
    var skipped = 0;
    for (final entry in _draft.entries) {
      final next = Set<String>.of(entry.value)
        ..removeWhere(_disabled.contains)
        ..addAll(_enabled);
      try {
        final result = await service.saveGenreOverrides(entry.key, next);
        if (result.changed) changed += 1;
      } catch (_) {
        skipped += 1;
      }
    }
    if (!mounted) return;
    if (changed > 0) {
      notifier.pushMessage(
        skipped == 0 ? l10n.genresSaved : l10n.batchPartialResult(changed, skipped),
        tone: skipped == 0 ? UndoTone.success : UndoTone.warning,
      );
    }
    Navigator.pop(context);
  }
}
