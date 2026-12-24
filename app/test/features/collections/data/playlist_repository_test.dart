import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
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

  test('playlists can be created and receive duplicate tracks with stable item ids', () async {
    final id = await repository.createPlaylist('通勤');
    await repository.addTrack(id, 'recording-1');
    await repository.addTrack(id, 'recording-1');

    final playlists = await repository.watchPlaylists().first;
    expect(playlists.single.name, '通勤');
    expect(playlists.single.itemCount, 2);
    final items = await database.select(database.playlistItems).get();
    expect(items.map((item) => item.itemId).toSet(), hasLength(2));
    expect(items.map((item) => item.position).toList(), [0, 1]);
  });

  test('empty playlist names are rejected', () async {
    expect(() => repository.createPlaylist('   '), throwsArgumentError);
  });

  test('playlist ordering has a covering index', () async {
    final indexes = await database.customSelect("PRAGMA index_list('playlist_items')").get();
    expect(indexes.map((row) => row.read<String>('name')), contains('idx_playlist_items_position'));
  });
}
