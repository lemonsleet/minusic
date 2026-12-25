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

    expect(await repository.watchFavorite('recording-1').first, isFalse);
    expect(await repository.toggleFavorite('recording-1'), isTrue);
    expect(await repository.watchFavorite('recording-1').first, isTrue);
    expect(await DriftFavoriteRepository(database).toggleFavorite('recording-1'), isFalse);
  });

  test('setting the current favorite state is idempotent', () async {
    await database.libraryDao.upsertAudio(scannedAudio());
    final repository = DriftFavoriteRepository(database);

    await repository.setFavorite('recording-1', true);
    await repository.setFavorite('recording-1', true);

    expect(await repository.watchFavorite('recording-1').first, isTrue);
    expect(await database.favoriteDao.count(), 1);
  });
  test('re-adding a removed favorite with explicit addedAt restores original timestamp', () async {
    await database.libraryDao.upsertAudio(scannedAudio());
    final repository = DriftFavoriteRepository(database);
    final original = DateTime.fromMillisecondsSinceEpoch(1700000000123);
    await repository.setFavorite('recording-1', true, addedAt: original);
    final captured = await repository.favoriteAddedAt('recording-1');
    expect(captured, original);

    await repository.setFavorite('recording-1', false);
    expect(await repository.favoriteAddedAt('recording-1'), isNull);
    await repository.setFavorite('recording-1', true, addedAt: captured);

    final entry = (await repository.watchFavoriteTracks().first).single;
    expect(entry.addedAt.millisecondsSinceEpoch, original.millisecondsSinceEpoch);
  });
}
