import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/library/data/library_models.dart';

import '../fixtures.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase.forTest(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('watchTracks uses stable ordering and paginates without duplicate rows', () async {
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '2', identityKey: 'recording-b', title: 'Beta'),
    );
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '1', identityKey: 'recording-a', title: 'Alpha'),
    );

    final firstPage = await database.libraryDao.watchTracks(const TrackQuery(limit: 1)).first;
    final secondPage = await database.libraryDao
        .watchTracks(
          TrackQuery(
            limit: 1,
            after: TrackCursor(sortKey: firstPage.single.sortKey, id: firstPage.single.id),
          ),
        )
        .first;

    expect(firstPage.single.id, 'recording-a');
    expect(secondPage.single.id, 'recording-b');
  });

  test('rescan replaces automatic genre tags and retains every raw value', () async {
    await database.libraryDao.upsertAudio(scannedAudio(genres: ['摇滚', '现场']));
    await database.libraryDao.upsertAudio(scannedAudio(genres: ['摇滚', '独立']));

    final track = await database.libraryDao
        .watchTracks(const TrackQuery())
        .first
        .then((tracks) => tracks.single);

    expect(track.genres, ['摇滚', '独立']);
    final rawTags = await database.libraryDao.rawGenreTags('recording-1');
    expect(rawTags, ['摇滚', '独立']);
  });

  test('duplicate raw genre occurrences retain their original order', () async {
    await database.libraryDao.upsertAudio(scannedAudio(genres: ['摇滚', '摇滚', '独立']));

    expect(await database.libraryDao.rawGenreTags('recording-1'), ['摇滚', '摇滚', '独立']);
  });
}
