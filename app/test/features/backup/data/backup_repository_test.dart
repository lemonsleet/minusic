import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/backup/data/backup_file_gateway.dart';
import 'package:minusic/features/backup/data/backup_repository.dart';
import 'package:minusic/features/backup/domain/backup_codec.dart';
import 'package:minusic/features/backup/domain/backup_models.dart';
import 'package:minusic/features/library/data/library_models.dart';

import '../../library/fixtures.dart';

class _MemoryGateway implements BackupFileGateway {
  final Map<String, String> files = {};
  @override
  Future<String?> pickDocument() async => null;
  @override
  Future<String?> createDocument(String fileName, String contents) async {
    files[fileName] = contents;
    return 'saf://$fileName';
  }

  @override
  Future<String> readDocument(String uri) async {
    final value = files[uri.replaceFirst('saf://', '')];
    if (value == null) throw BackupFormatException('missing document');
    return value;
  }
}

void main() {
  late AppDatabase database;
  late DriftBackupRepository repository;
  late _MemoryGateway gateway;

  setUp(() async {
    database = AppDatabase.forTest(NativeDatabase.memory());
    gateway = _MemoryGateway();
    repository = DriftBackupRepository(database: database, gateway: gateway);
  });

  tearDown(() async => database.close());

  test('export captures all five user-data sets plus settings', () async {
    await database.libraryDao.upsertAudio(scannedAudio());
    await database.favoriteDao.setFavorite('recording-1', true);
    final playlist = await database.playlistDao.createPlaylist('通勤');
    await database.playlistDao.addTrack(playlist, 'recording-1');
    await database.playlistDao.addTrack(playlist, 'recording-1');
    await database.historyDao.record(
      trackId: 'recording-1',
      playedAt: DateTime.now(),
      listenedMs: 30000,
    );
    await database.saveSetting('appearance', 'light');
    final artifact = await repository.exportBackup('req-1');
    final payload = BackupCodec.decode(artifact.content);
    expect(payload.counts.favorites, 1);
    expect(payload.counts.playlists, 1);
    expect(payload.counts.playlistItems, 2);
    expect(payload.counts.playHistory, 1);
    expect(payload.settings.map((s) => s.key), contains('appearance'));
    expect(artifact.suggestedFilename, startsWith('minusic-'));
  });

  test('preview flags references missing from the current library and blocks replace', () async {
    // A backup from another library references a track the current DB lacks.
    final foreign = BackupCodec.encode(
      BackupPayload(
        createdAt: DateTime.utc(2026, 12, 24),
        favorites: const [FavoriteBackup(trackId: 'ghost', addedAtMs: 1)],
        playlists: const [],
        playlistItems: const [],
        genreOverrides: const [],
        history: const [],
        settings: const [],
      ),
    );
    final uri = await gateway.createDocument('foreign.json', foreign);
    final preview = await repository.inspectBackup('req-3', uri!);
    expect(preview.unresolvedTrackIds, contains('ghost'));
    expect(preview.canReplace, isFalse);
  });

  test('preview allows replace when every reference resolves', () async {
    await database.libraryDao.upsertAudio(scannedAudio());
    await database.favoriteDao.setFavorite('recording-1', true);
    final artifact = await repository.exportBackup('req-4');
    final uri = await gateway.createDocument('same.json', artifact.content);
    final preview = await repository.inspectBackup('req-5', uri!);
    expect(preview.unresolvedTrackIds, isEmpty);
    expect(preview.canReplace, isTrue);
    expect(preview.backupCounts.favorites, 1);
  });

  test('pending authorization sources include revoked and removed, not partial', () async {
    await database.libraryDao.upsertAudio(scannedAudio());
    await database.libraryDao.upsertAudio(
      scannedAudio(
        sourceId: 'saf-source',
        sourceType: SourceType.saf,
        externalId: 'document-1',
        identityKey: 'saf-track',
      ),
    );
    await database.libraryDao.upsertAudio(
      scannedAudio(
        sourceId: 'saf-partial',
        sourceType: SourceType.saf,
        externalId: 'document-2',
        identityKey: 'partial-track',
      ),
    );
    await database.libraryDao.setSourceAvailability('media-store', 'revoked');
    await database.libraryDao.removeSource('saf-source');
    await database.libraryDao.markUnseenFilesOffline('saf-partial', const {});

    // 设备音频 (revoked) and 手动来源 (removed) both need re-authorization;
    // the offline/partial source does not.
    expect(await repository.pendingSourceNames(), containsAll(<String>['设备音频', '手动来源']));
    expect(await repository.pendingSourceNames(), hasLength(2));
  });
}
