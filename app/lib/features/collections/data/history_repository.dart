import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/features/collections/data/history_dao.dart';
import 'package:minusic/features/collections/data/collection_list_controller.dart';

export 'package:minusic/features/collections/data/history_dao.dart' show HistoryEntry;

/// A calendar day of plays, used by the recent page.
class HistoryGroup {
  const HistoryGroup({required this.day, required this.entries});

  final DateTime day;
  final List<HistoryEntry> entries;
}

abstract interface class HistoryRepository {
  Stream<List<HistoryEntry>> watchRecent({int limit});
  Future<void> recordPlay(String trackId, int listenedMs);
  Future<int> clearAll();
  Future<int> countTracks();
}

class DriftHistoryRepository implements HistoryRepository {
  DriftHistoryRepository(this._database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _database;
  final DateTime Function() _clock;

  @override
  Stream<List<HistoryEntry>> watchRecent({int limit = 500}) =>
      _database.historyDao.watchRecent(limit: limit);

  @override
  Future<void> recordPlay(String trackId, int listenedMs) =>
      _database.historyDao.record(trackId: trackId, playedAt: _clock(), listenedMs: listenedMs);

  @override
  Future<int> clearAll() => _database.historyDao.clearAll();

  @override
  Future<int> countTracks() => _database.historyDao.countTracks();
}

/// Groups plays by local calendar day, newest day first, as PAGE-RECENT requires.
List<HistoryGroup> groupByDay(List<HistoryEntry> entries, {DateTime? today}) {
  final groups = <HistoryGroup>[];
  for (final entry in entries) {
    final day = DateTime(entry.playedAt.year, entry.playedAt.month, entry.playedAt.day);
    if (groups.isNotEmpty && groups.last.day == day) {
      groups[groups.length - 1] = HistoryGroup(day: day, entries: [...groups.last.entries, entry]);
    } else {
      groups.add(HistoryGroup(day: day, entries: [entry]));
    }
  }
  return groups;
}

final historyRepositoryProvider = Provider<HistoryRepository>(
  (ref) => DriftHistoryRepository(ref.watch(appDatabaseProvider)),
);

final recentProvider = StreamProvider<List<HistoryEntry>>(
  (ref) =>
      ref.watch(historyRepositoryProvider).watchRecent(limit: ref.watch(recentListLimitProvider)),
);

final recentListLimitProvider = NotifierProvider<CollectionListLimitController, int>(
  CollectionListLimitController.new,
);

final recentGroupsProvider = Provider<AsyncValue<List<HistoryGroup>>>(
  (ref) => ref.watch(recentProvider).whenData(groupByDay),
);
