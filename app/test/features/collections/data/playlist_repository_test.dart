import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/collections/data/collections_failure.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';

import '../../library/fixtures.dart';

void main() {
  late AppDatabase database;
  late DriftPlaylistRepository repository;

  setUp(() async {
    database = AppDatabase.forTest(NativeDatabase.memory());
    repository = DriftPlaylistRepository(database);
    await database.libraryDao.upsertAudio(scannedAudio());
  });

  tearDown(() async => database.close());

  test('batch append keeps selection order and independent item identities', () async {
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '2', identityKey: 'track-2', title: '晚风'),
    );
    final id = await repository.createPlaylist('夜晚');
    final first = stableTrackIdForFile('media-store:1');
    final second = stableTrackIdForFile('media-store:2');
    await repository.addTrack(id, first);
    await repository.addTracks(id, [second, first]);
    final items = await repository.watchItems(id).first;
    expect(items.map((item) => item.trackId), [first, second, first]);
    expect(items.map((item) => item.itemId).toSet(), hasLength(3));
    expect(items.map((item) => item.position), [0, 1, 2]);
  });

  test('playlists can be created and receive duplicate tracks with stable item ids', () async {
    final id = await repository.createPlaylist('通勤');
    await repository.addTrack(id, 'track-fab096379bd8eb3636966d5649a975de');
    await repository.addTrack(id, 'track-fab096379bd8eb3636966d5649a975de');

    final playlists = await repository.watchPlaylists().first;
    expect(playlists.single.name, '通勤');
    expect(playlists.single.itemCount, 2);
    final items = await database.select(database.playlistItems).get();
    expect(items.map((item) => item.itemId).toSet(), hasLength(2));
    expect(items.map((item) => item.position).toList(), [0, 1]);
  });

  test('empty playlist names are rejected', () async {
    expect(
      () => repository.createPlaylist('   '),
      throwsA(isA<CollectionsFailure>().having((e) => e.kind, 'kind', 'empty_name')),
    );
  });

  test('playlist ordering has a covering index', () async {
    final indexes = await database.customSelect("PRAGMA index_list('playlist_items')").get();
    expect(indexes.map((row) => row.read<String>('name')), contains('idx_playlist_items_position'));
  });

  test('renaming rejects an existing name and accepts a fresh one', () async {
    final first = await repository.createPlaylist('通勤');
    await repository.createPlaylist('夜间');
    await expectLater(
      repository.renamePlaylist(first, '夜间'),
      throwsA(isA<CollectionsFailure>().having((e) => e.kind, 'kind', 'name_taken')),
    );
    await repository.renamePlaylist(first, '上班路上');
    final names = (await repository.watchPlaylists().first).map((p) => p.name);
    expect(names, contains('上班路上'));
  });

  test('deleting a playlist never touches the tracks themselves', () async {
    final id = await repository.createPlaylist('通勤');
    await repository.addTrack(id, 'track-fab096379bd8eb3636966d5649a975de');
    await repository.deletePlaylist(id);
    expect(await repository.count(), 0);
    expect(await database.libraryDao.loadTracks(const TrackQuery()), hasLength(1));
  });

  test('moving an item rewrites one contiguous position range', () async {
    final id = await repository.createPlaylist('通勤');
    final first = await repository.addTrack(id, 'track-fab096379bd8eb3636966d5649a975de');
    await repository.addTrack(id, 'track-fab096379bd8eb3636966d5649a975de');
    await repository.addTrack(id, 'track-fab096379bd8eb3636966d5649a975de');
    final before = await repository.watchItems(id).first;
    expect(before.map((item) => item.position), [0, 1, 2]);

    await repository.moveItem(first, 2);
    final after = await repository.watchItems(id).first;
    expect(after.map((item) => item.itemId).last, first);
    expect(after.map((item) => item.position), [0, 1, 2]);
  });

  test('removing an item can be undone at its original position', () async {
    final id = await repository.createPlaylist('通勤');
    await repository.addTrack(id, 'track-fab096379bd8eb3636966d5649a975de');
    final second = await repository.addTrack(id, 'track-fab096379bd8eb3636966d5649a975de');
    await repository.addTrack(id, 'track-fab096379bd8eb3636966d5649a975de');

    final removed = await repository.removeItem(second);
    expect(removed.position, 1);
    expect(await repository.watchItems(id).first, hasLength(2));

    await repository.restoreItem(removed);
    final restored = await repository.watchItems(id).first;
    expect(restored, hasLength(3));
    expect(restored[1].itemId, second);
    expect(restored.map((item) => item.position), [0, 1, 2]);
  });

  test('moveItemBefore resolves the target by stable id after a removal', () async {
    final id = await repository.createPlaylist('通勤');
    final first = await repository.addTrack(id, 'track-fab096379bd8eb3636966d5649a975de');
    final removed = await repository.addTrack(id, 'track-fab096379bd8eb3636966d5649a975de');
    await repository.addTrack(id, 'track-fab096379bd8eb3636966d5649a975de');
    final target = await repository.addTrack(id, 'track-fab096379bd8eb3636966d5649a975de');
    await repository.removeItem(removed);

    await repository.moveItemBefore(first, target);

    final items = await repository.watchItems(id).first;
    expect(items.map((item) => item.itemId).toList(), [items[0].itemId, first, target]);
    expect(items[0].itemId, isNot(first));
    expect(items.map((item) => item.position), [0, 1, 2]);
  });

  test('last used time is derived from play history, not from edits', () async {
    final id = await repository.createPlaylist('通勤');
    await repository.addTrack(id, 'track-fab096379bd8eb3636966d5649a975de');
    expect((await repository.watchPlaylists().first).single.lastUsedAt, isNull);

    await database.historyDao.record(
      trackId: 'track-fab096379bd8eb3636966d5649a975de',
      playedAt: DateTime(2026, 12, 24, 9),
      listenedMs: 30000,
    );
    final summary = (await repository.watchPlaylists().first).single;
    expect(summary.lastUsedAt, DateTime(2026, 12, 24, 9));
  });
  test('concurrent createPlaylist with equivalent names only creates one', () async {
    final results = await Future.wait<Object?>([
      repository.createPlaylist('通勤').then<Object?>((v) => v).catchError((Object e) => e),
      repository.createPlaylist(' 通勤 ').then<Object?>((v) => v).catchError((Object e) => e),
    ]);
    final failures = results.whereType<CollectionsFailure>().toList();
    expect(failures, hasLength(1));
    expect(failures.single.kind, 'name_taken');
    expect(await repository.count(), 1);
  });
}
