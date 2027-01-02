// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/features/collections/data/history_repository.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/shared/widgets/confirm_dialog.dart';
import 'package:minusic/shared/widgets/track_tile.dart';
import 'package:minusic/shared/widgets/app_list_row.dart';
import 'package:minusic/shared/widgets/bottom_clearance.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/icons.dart';

class RecentPage extends ConsumerWidget {
  const RecentPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final limit = ref.watch(recentListLimitProvider);
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          SizedBox(
            height: 68,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  l10n.recentTitle,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: UiIconButton(
                    plain: true,
                    icon: MinusicIcons.back,
                    semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
                    onPressed: () => Navigator.maybePop(context),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ref
                .watch(recentProvider)
                .when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Center(
                    child: UiButton(
                      label: l10n.retry,
                      variant: UiButtonVariant.text,
                      onPressed: () => ref.invalidate(recentProvider),
                    ),
                  ),
                  data: (entries) => RecentTracks(
                    tracks: [for (final e in entries) e.toTrack()],
                    footer: entries.isEmpty
                        ? Center(child: Text(l10n.recentEmpty))
                        : entries.length >= limit
                        ? UiButton(
                            label: l10n.loadMore,
                            variant: UiButtonVariant.text,
                            onPressed: () => ref.read(recentListLimitProvider.notifier).loadMore(),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
          ),
        ],
      ),
    );
  }
}

class HistoryManagementPage extends ConsumerWidget {
  const HistoryManagementPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final asyncEntries = ref.watch(recentProvider);
    final entries = asyncEntries.value ?? const <HistoryEntry>[];
    final limit = ref.watch(recentListLimitProvider);
    final tracks = entries.map((entry) => entry.toTrack()).toList();
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomContentInset(context, discVisible: true)),
        child: Column(
          children: [
            AppListRow(
              leading: UiIconButton(
                plain: true,
                icon: MinusicIcons.back,
                iconSize: 20,
                semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => Navigator.maybePop(context),
              ),
              title: Text(l10n.recentTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
              trailing: entries.isEmpty
                  ? null
                  : UiButton(
                      onPressed: () => _clear(context, ref),
                      label: l10n.clearHistory,
                      variant: UiButtonVariant.text,
                    ),
            ),
            Expanded(
              child: asyncEntries.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Center(
                  child: UiButton(
                    onPressed: () => ref.invalidate(recentProvider),
                    label: l10n.retry,
                    variant: UiButtonVariant.text,
                  ),
                ),
                data: (items) => items.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.all(24),
                        children: [Text(l10n.recentEmpty, textAlign: TextAlign.center)],
                      )
                    : ListView(
                        children: [
                          for (final group in groupByDay(items)) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
                              child: Text(
                                _dayLabel(context, l10n, group.day),
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                            for (final entry in group.entries)
                              TrackTile(
                                data: TrackTileData.fromHistory(entry)
                                    .copyWith(trailingText: _time(entry.playedAt)),
                                onTap: () => launchPlaybackFromTracks(
                                  context,
                                  tracks: tracks,
                                  trackId: entry.trackId,
                                  reason: 'recent',
                                ),
                              ),
                          ],
                          if (items.length >= limit)
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: UiButton(
                                onPressed: () =>
                                    ref.read(recentListLimitProvider.notifier).loadMore(),
                                label: l10n.loadMore,
                                variant: UiButtonVariant.text,
                              ),
                            ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _dayLabel(BuildContext context, AppLocalizations l10n, DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (day == today) return l10n.recentGroupToday;
    if (day == today.subtract(const Duration(days: 1))) return l10n.recentGroupYesterday;
    return DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag()).format(day);
  }

  static String _time(DateTime value) =>
      '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

  Future<void> _clear(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.clearHistory,
      message: l10n.clearHistoryConfirm,
      confirmLabel: l10n.clearHistory,
      danger: true,
    );
    if (!confirmed) return;
    await ref.read(historyRepositoryProvider).clearAll();
    ref
        .read(undoControllerProvider.notifier)
        .pushMessage(l10n.historyCleared, tone: UndoTone.success);
  }
}
