import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';

import '../../library/fixtures.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase.forTest(NativeDatabase.memory());
  });

  tearDown(() async => database.close());

  test('favorite changes persist and update their stream', () async {
    await database.libraryDao.upsertAudio(scannedAudio());
    final repository = DriftFavoriteRepository(database);

    expect(await repository.watchFavorite('track-fab096379bd8eb3636966d5649a975de').first, isFalse);
    expect(await repository.toggleFavorite('track-fab096379bd8eb3636966d5649a975de'), isTrue);
    expect(await repository.watchFavorite('track-fab096379bd8eb3636966d5649a975de').first, isTrue);
    expect(
      await DriftFavoriteRepository(database)
          .toggleFavorite('track-fab096379bd8eb3636966d5649a975de'),
      isFalse,
    );
  });

  test('setting the current favorite state is idempotent', () async {
    await database.libraryDao.upsertAudio(scannedAudio());
    final repository = DriftFavoriteRepository(database);

    await repository.setFavorite('track-fab096379bd8eb3636966d5649a975de', true);
    await repository.setFavorite('track-fab096379bd8eb3636966d5649a975de', true);

    expect(await repository.watchFavorite('track-fab096379bd8eb3636966d5649a975de').first, isTrue);
    expect(await database.favoriteDao.count(), 1);
  });
  test('re-adding a removed favorite with explicit addedAt restores original timestamp', () async {
    await database.libraryDao.upsertAudio(scannedAudio());
    final repository = DriftFavoriteRepository(database);
    final original = DateTime.fromMillisecondsSinceEpoch(1700000000123);
    await repository.setFavorite('track-fab096379bd8eb3636966d5649a975de', true, addedAt: original);
    final captured = await repository.favoriteAddedAt('track-fab096379bd8eb3636966d5649a975de');
    expect(captured, original);

    await repository.setFavorite('track-fab096379bd8eb3636966d5649a975de', false);
    expect(await repository.favoriteAddedAt('track-fab096379bd8eb3636966d5649a975de'), isNull);
    await repository.setFavorite('track-fab096379bd8eb3636966d5649a975de', true, addedAt: captured);

    final entry = (await repository.watchFavoriteTracks().first).single;
    expect(entry.addedAt.millisecondsSinceEpoch, original.millisecondsSinceEpoch);
  });
}
