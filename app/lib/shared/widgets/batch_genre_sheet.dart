// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/library/data/classification_service.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/preset_genres.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/app_bottom_sheet.dart';
import 'package:minusic/shared/widgets/app_list_row.dart';

/// Batch manual classification with all / mixed / none states. Only changed
/// tracks are submitted through ClassificationService.
Future<void> showBatchGenrePicker(BuildContext context, {required List<String> trackIds}) {
  return showAppBottomSheet<void>(
    context: context,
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
  var _loadError = false;
  String? _notice;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = false;
    });
    final service = ref.read(classificationServiceProvider);
    try {
      for (final id in widget.trackIds) {
        _draft[id] = await service.effectiveGenreIds(id);
      }
    } catch (_) {
      if (mounted) setState(() => _loadError = true);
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
              AppListRow(
                title: Text(l10n.batchApplyGenres),
                trailing: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                  tooltip: l10n.close,
                ),
              ),
              if (_notice != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Semantics(liveRegion: true, child: Text(_notice!)),
                ),
              if (_loading)
                const Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator())
              else if (_loadError)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(l10n.batchLoadFailed),
                      TextButton(onPressed: _load, child: Text(l10n.retry)),
                    ],
                  ),
                )
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final genre in genres)
                        appSheetCheckboxTile(
                          tristate: true,
                          value: _valueFor(genre.id),
                          label: genre.name,
                          subtitle: l10n.trackCount(genre.trackCount),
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
                  style: appFilledButtonStyle(context),
                  onPressed: _loading || _loadError || _saving ? null : _save,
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
    var unchanged = 0;
    var failed = 0;
    for (final entry in _draft.entries) {
      final next = Set<String>.of(entry.value)
        ..removeWhere(_disabled.contains)
        ..addAll(_enabled);
      try {
        final result = await service.saveGenreOverrides(entry.key, next);
        if (result.changed) {
          changed += 1;
        } else {
          unchanged += 1;
        }
      } catch (_) {
        failed += 1;
      }
    }
    if (!mounted) return;
    final message = l10n.batchResult(changed, unchanged, failed);
    if (changed > 0 || failed == 0) {
      notifier.pushMessage(message, tone: failed == 0 ? UndoTone.success : UndoTone.warning);
      Navigator.pop(context);
      return;
    }
    setState(() {
      _saving = false;
      _notice = message;
    });
  }
}
