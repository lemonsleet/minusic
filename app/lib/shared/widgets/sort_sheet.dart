// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/app_bottom_sheet.dart';
import 'package:minusic/shared/widgets/app_list_row.dart';

/// Single-choice sort panel shared by library, artist and genre lists.
Future<TrackSort?> showSortSheet(BuildContext context, {required TrackSort current}) {
  final l10n = AppLocalizations.of(context)!;
  return showAppBottomSheet<TrackSort>(
    context: context,
    builder: (sheetContext) => SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.sortPanelTitle,
                    style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                      color: appColorsOf(sheetContext).text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  icon: const Icon(Icons.close_rounded),
                  tooltip: l10n.close,
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                ),
              ],
            ),
          ),
          for (final sort in TrackSort.values)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              child: AppRadioRow<TrackSort>(
                value: sort,
                groupValue: current,
                onChanged: (value) => Navigator.of(sheetContext).pop(value),
                title: Row(
                  children: [
                    ExcludeSemantics(
                      child: Icon(_icon(sort), size: 20, color: appColorsOf(sheetContext).accentFg),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _label(l10n, sort),
                        style: TextStyle(color: appColorsOf(sheetContext).text),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 10),
        ],
      ),
    ),
  );
}

IconData _icon(TrackSort sort) => switch (sort) {
  TrackSort.title => Icons.sort_by_alpha_rounded,
  TrackSort.artist => Icons.person_outline_rounded,
  TrackSort.duration => Icons.schedule_rounded,
  TrackSort.recentlyAdded => Icons.history_rounded,
};

String _label(AppLocalizations l10n, TrackSort sort) => switch (sort) {
  TrackSort.title => l10n.sortByTitle,
  TrackSort.artist => l10n.sortByArtist,
  TrackSort.duration => l10n.sortByDuration,
  TrackSort.recentlyAdded => l10n.sortByRecentlyAdded,
};
