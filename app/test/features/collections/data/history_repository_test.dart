import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/collections/data/history_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';

import '../../library/fixtures.dart';

void main() {
  late AppDatabase database;
  late DriftHistoryRepository repository;

  setUp(() async {
    database = AppDatabase.forTest(NativeDatabase.memory());
    repository = DriftHistoryRepository(database, clock: () => DateTime(2026, 12, 24, 10, 30));
    await database.libraryDao.upsertAudio(scannedAudio());
  });

  tearDown(() async => database.close());

  test('recent list is deduplicated by track and newest first', () async {
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '2', identityKey: 'recording-2', title: '晚风'),
    );
    await repository.recordPlay('track-fab096379bd8eb3636966d5649a975de', 31000);
    await repository.recordPlay(stableTrackIdForFile('media-store:2'), 40000);
    await repository.recordPlay('track-fab096379bd8eb3636966d5649a975de', 50000);

    final entries = await repository.watchRecent().first;
    expect(entries.map((entry) => entry.trackId), [
      'track-fab096379bd8eb3636966d5649a975de',
      stableTrackIdForFile('media-store:2'),
    ]);
    expect(entries.first.title, '夜航');
    expect(await repository.countTracks(), 2);
  });

  test('plays group by local calendar day', () async {
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '2', identityKey: 'recording-2'),
    );
    await database.historyDao.record(
      trackId: 'track-fab096379bd8eb3636966d5649a975de',
      playedAt: DateTime(2026, 12, 24, 8),
      listenedMs: 30000,
    );
    await database.historyDao.record(
      trackId: stableTrackIdForFile('media-store:2'),
      playedAt: DateTime(2026, 12, 23, 22),
      listenedMs: 30000,
    );

    final groups = groupByDay(
      await repository.watchRecent().first,
      today: DateTime(2026, 12, 24, 12),
    );
    expect(groups.map((group) => group.entries.length), [1, 1]);
    expect(groups.first.day, DateTime(2026, 12, 24));
    expect(groups.last.day, DateTime(2026, 12, 23));
  });

  test('clearing history leaves favorites, playlists and tracks untouched', () async {
    await repository.recordPlay('track-fab096379bd8eb3636966d5649a975de', 30000);
    await database.favoriteDao.setFavorite('track-fab096379bd8eb3636966d5649a975de', true);
    final playlistId = await database.playlistDao.createPlaylist('通勤');
    await database.playlistDao.addTrack(playlistId, 'track-fab096379bd8eb3636966d5649a975de');

    expect(await repository.clearAll(), 1);
    expect(await repository.watchRecent().first, isEmpty);
    expect(await database.favoriteDao.count(), 1);
    expect(await database.playlistDao.watchItems(playlistId).first, hasLength(1));
    expect(await database.libraryDao.loadTracks(const TrackQuery()), hasLength(1));
  });

  test('offline tracks stay visible in the recent list', () async {
    await repository.recordPlay('track-fab096379bd8eb3636966d5649a975de', 30000);
    await database.libraryDao.setSourceAvailability('media-store', 'offline');

    final entries = await repository.watchRecent().first;
    expect(entries, hasLength(1));
    expect(entries.single.availability, isNot('available'));
  });
}
