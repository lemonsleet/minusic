import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/backup/data/backup_file_gateway.dart';
import 'package:minusic/features/backup/data/backup_repository.dart';
import 'package:minusic/features/backup/domain/backup_service.dart';

import '../test/features/library/fixtures.dart';

class _MemoryDocuments implements BackupFileGateway {
  final docs = <String, String>{};
  @override
  Future<String?> pickDocument() async => docs.keys.firstOrNull;
  @override
  Future<String> readDocument(String uri) async => docs[uri]!;
  @override
  Future<String?> createDocument(String fileName, String contents) async {
    docs[fileName] = contents;
    return fileName;
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('backup export then restore round-trips user data end to end', (tester) async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    addTearDown(db.close);
    final gateway = _MemoryDocuments();
    final repository = DriftBackupRepository(database: db, gateway: gateway);
    final service = BackupService(repository: repository);

    await db.libraryDao.upsertAudio(scannedAudio());
    await db.favoriteDao.setFavorite('recording-1', true);
    final playlist = await db.playlistDao.createPlaylist('通勤');
    await db.playlistDao.addTrack(playlist, 'recording-1');
    await db.playlistDao.addTrack(playlist, 'recording-1');
    await db.historyDao.record(
      trackId: 'recording-1',
      playedAt: DateTime(2026, 12, 24),
      listenedMs: 30000,
    );
    await db.saveSetting('appearance', 'light');

    final artifact = await repository.exportBackup('export');
    final backupUri = await gateway.createDocument(artifact.suggestedFilename, artifact.content);
    final preview = await repository.inspectBackup('inspect', backupUri!);
    expect(preview.canReplace, isTrue);

    await db.delete(db.favorites).go();
    await db.playlistDao.deletePlaylist(playlist);
    await db.historyDao.clearAll();
    await db.saveSetting('appearance', 'other');

    final result = await service.replaceAll('restore', preview.payload);
    expect(result.safetyBackupUri, isNotNull);
    expect(await db.favoriteDao.isFavorite('recording-1'), isTrue);
    final items = await db.playlistDao.watchItems(playlist).first;
    expect(items.map((i) => i.position).toList(), [0, 1]);
    expect(await db.readSetting('appearance'), 'light');
    expect(await db.select(db.playHistory).get(), hasLength(1));
  });
}
