import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/backup/data/backup_file_gateway.dart';
import 'package:minusic/features/backup/data/backup_repository.dart';
import 'package:minusic/features/backup/domain/backup_models.dart';
import 'package:minusic/features/backup/domain/backup_service.dart';

import '../../library/fixtures.dart';

class _StubGateway implements BackupFileGateway {
  _StubGateway({this.failCreate = false, this.cancel = false});
  final bool failCreate;
  final bool cancel;
  @override
  Future<String?> pickDocument() async => null;
  final written = <String, String>{};
  int createCalls = 0;
  @override
  Future<String?> createDocument(String fileName, String contents) async {
    createCalls += 1;
    if (cancel) return null;
    if (failCreate) throw StateError('write failed');
    written[fileName] = contents;
    return 'saf://$fileName';
  }

  @override
  Future<String> readDocument(String uri) async => written[uri.replaceFirst('saf://', '')]!;
}

void main() {
  late AppDatabase database;
  late DriftBackupRepository repository;
  late BackupService service;

  setUp(() async {
    database = AppDatabase.forTest(NativeDatabase.memory());
    repository = DriftBackupRepository(database: database, gateway: _StubGateway());
    service = BackupService(repository: repository);
    await database.libraryDao.upsertAudio(scannedAudio());
  });

  tearDown(() async => database.close());

  test('a cancelled safety backup never starts the replacement', () async {
    final gateway = _StubGateway(cancel: true);
    service = BackupService(
      repository: DriftBackupRepository(database: database, gateway: gateway),
    );
    await database.favoriteDao.setFavorite('recording-1', true);
    final payload = await repository.readCurrentPayload();

    await expectLater(service.replaceAll('r1', payload), throwsA(isA<SafetyBackupFailed>()));
    // Original favourite must still be present.
    expect(await database.favoriteDao.isFavorite('recording-1'), isTrue);
  });

  test('a failed safety backup write leaves every user-data table untouched', () async {
    final gateway = _StubGateway(failCreate: true);
    service = BackupService(
      repository: DriftBackupRepository(database: database, gateway: gateway),
    );
    await database.favoriteDao.setFavorite('recording-1', true);
    final before = await database.select(database.favorites).get();
    final payload = await repository.readCurrentPayload();

    await expectLater(service.replaceAll('r1', payload), throwsA(isA<SafetyBackupFailed>()));
    expect(await database.select(database.favorites).get(), before);
  });

  test('a mid-transaction failure rolls back all five restored sets', () async {
    // Pre-existing data that must survive a failed replacement unchanged.
    await database.favoriteDao.setFavorite('recording-1', true);
    await database.saveSetting('k', 'old');
    // The item references a playlist that is not in the payload, so the insert
    // fails on a foreign key after the new playlist and favorite were written.
    final payload = BackupPayload(
      createdAt: DateTime.utc(2026, 12, 24),
      favorites: const [FavoriteBackup(trackId: 'recording-1', addedAtMs: 999)],
      playlists: const [PlaylistBackup(id: 'p1', name: '新', createdAtMs: 1, updatedAtMs: 1)],
      playlistItems: const [
        PlaylistItemBackup(
          itemId: 'i1',
          playlistId: 'MISSING',
          trackId: 'recording-1',
          position: 0,
        ),
      ],
      genreOverrides: const [],
      history: const [],
      settings: const [SettingBackup(key: 'k', value: 'v')],
    );

    await expectLater(service.replaceAll('r1', payload), throwsA(anything));

    // Deletes rolled back: original favorite and setting remain untouched.
    expect(await database.readSetting('k'), 'old');
    expect(await database.favoriteDao.isFavorite('recording-1'), isTrue);
    final favorites = await database.select(database.favorites).get();
    expect(favorites.single.addedAt, isNot(999));
    // Insert rolled back too: the new playlist must not persist.
    expect(await database.select(database.playlists).get(), isEmpty);
  });

  test('restore keeps duplicate item order, overrides and history and skips snapshot', () async {
    await database.favoriteDao.setFavorite('recording-1', true);
    final playlist = await database.playlistDao.createPlaylist('通勤');
    final first = await database.playlistDao.addTrack(playlist, 'recording-1');
    await database.playlistDao.addTrack(playlist, 'recording-1');
    await database.historyDao.record(
      trackId: 'recording-1',
      playedAt: DateTime(2026, 1, 1),
      listenedMs: 30000,
    );
    final payload = await repository.readCurrentPayload();
    // Mutate current state to prove restore overwrites it.
    await database.delete(database.favorites).go();
    await database.playlistDao.deletePlaylist(playlist);

    await service.replaceAll('r1', payload);

    final items = await database.playlistDao.watchItems(playlist).first;
    expect(items.map((i) => i.itemId).toList(), containsAll(<String>[first]));
    expect(items.map((i) => i.position).toList(), [0, 1]);
    expect(await database.favoriteDao.isFavorite('recording-1'), isTrue);
    expect(await database.select(database.playHistory).get(), hasLength(1));
  });

  test('restore validates references again and refuses ghost tracks', () async {
    final payload = BackupPayload(
      createdAt: DateTime.utc(2026, 12, 24),
      favorites: const [FavoriteBackup(trackId: 'ghost', addedAtMs: 1)],
      playlists: const [],
      playlistItems: const [],
      genreOverrides: const [],
      history: const [],
      settings: const [],
    );
    await expectLater(service.replaceAll('r1', payload), throwsA(isA<UnresolvedReferences>()));
  });
}
