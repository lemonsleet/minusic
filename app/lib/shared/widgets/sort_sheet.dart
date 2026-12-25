// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/l10n/app_localizations.dart';

/// Single-choice sort panel shared by library, artist and genre lists.
Future<TrackSort?> showSortSheet(BuildContext context, {required TrackSort current}) {
  final l10n = AppLocalizations.of(context)!;
  return showModalBottomSheet<TrackSort>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: RadioGroup<TrackSort>(
        groupValue: current,
        onChanged: (value) => Navigator.of(sheetContext).pop(value),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.sortPanelTitle,
                      style: Theme.of(sheetContext).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: l10n.close,
                  ),
                ],
              ),
            ),
            for (final sort in TrackSort.values)
              RadioListTile<TrackSort>(
                controlAffinity: ListTileControlAffinity.trailing,
                value: sort,
                title: Text(_label(l10n, sort)),
              ),
          ],
        ),
      ),
    ),
  );
}

String _label(AppLocalizations l10n, TrackSort sort) => switch (sort) {
  TrackSort.title => l10n.sortByTitle,
  TrackSort.artist => l10n.sortByArtist,
  TrackSort.duration => l10n.sortByDuration,
  TrackSort.recentlyAdded => l10n.sortByRecentlyAdded,
};
