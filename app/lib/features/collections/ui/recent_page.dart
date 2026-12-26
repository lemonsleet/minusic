// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/collections/data/history_repository.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/shared/widgets/confirm_dialog.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';
import 'package:minusic/shared/widgets/track_inline_actions.dart';
import 'package:minusic/shared/widgets/track_tile.dart';

class RecentPage extends ConsumerWidget {
  const RecentPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final asyncEntries = ref.watch(recentProvider);
    final entries = asyncEntries.value ?? const <HistoryEntry>[];
    final limit = ref.watch(recentListLimitProvider);
    final tracks = entries.map((entry) => entry.toTrack()).toList();
    final favoriteIds = ref.watch(favoriteIdsProvider).value ?? const <String>{};
    final snapshot = ref.watch(playbackSnapshotProvider).value;
    final prefix = browseBranchPrefix(context);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: 122 + MediaQuery.viewPaddingOf(context).bottom),
        child: Column(
          children: [
            ListTile(
              leading: BackButton(onPressed: () => Navigator.maybePop(context)),
              title: Text(l10n.recentTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
              trailing: entries.isEmpty
                  ? null
                  : TextButton(
                      onPressed: () => _clear(context, ref),
                      child: Text(l10n.clearHistory),
                    ),
            ),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: UndoFeedback()),
            Expanded(
              child: asyncEntries.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Center(
                  child: TextButton(
                    onPressed: () => ref.invalidate(recentProvider),
                    child: Text(l10n.retry),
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
                                _dayLabel(l10n, group.day),
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                            for (final entry in group.entries)
                              TrackTile(
                                data: TrackTileData.fromHistory(entry)
                                    .copyWith(trailingText: _time(entry.playedAt)),
                                isFavorite: favoriteIds.contains(entry.trackId),
                                isCurrent: snapshot?.currentTrackId == entry.trackId,
                                isPlayingCurrent:
                                    snapshot?.currentTrackId == entry.trackId &&
                                    snapshot?.status == PlaybackStatus.playing,
                                onTap: () => launchPlaybackFromTracks(
                                  context,
                                  tracks: tracks,
                                  trackId: entry.trackId,
                                  reason: 'recent',
                                ),
                                onToggleFavorite: () => toggleTrackFavoriteInline(
                                  context,
                                  ref,
                                  trackId: entry.trackId,
                                  title: entry.title,
                                  isFavorite: favoriteIds.contains(entry.trackId),
                                ),
                                onOpenInfo: () => context.push('$prefix/tracks/${entry.trackId}'),
                              ),
                          ],
                          if (items.length >= limit)
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: TextButton(
                                onPressed: () =>
                                    ref.read(recentListLimitProvider.notifier).loadMore(),
                                child: Text(l10n.loadMore),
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

  static String _dayLabel(AppLocalizations l10n, DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (day == today) return l10n.recentGroupToday;
    if (day == today.subtract(const Duration(days: 1))) return l10n.recentGroupYesterday;
    return '${day.year}年${day.month}月${day.day}日';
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
