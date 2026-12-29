import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/backup/data/backup_file_gateway.dart';
import 'package:minusic/features/backup/data/backup_repository.dart';
import 'package:minusic/features/backup/domain/backup_codec.dart';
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
  Future<void> Function()? onCreate;
  @override
  Future<String?> createDocument(String fileName, String contents) async {
    createCalls += 1;
    if (cancel) return null;
    if (failCreate) throw StateError('write failed');
    await onCreate?.call();
    written[fileName] = contents;
    return 'saf://$fileName';
  }

  @override
  Future<String> readDocument(String uri) async => written[uri.replaceFirst('saf://', '')]!;
}

class _SpyRepository implements BackupRepository {
  _SpyRepository(this.inner, {this.failPendingSources = false});
  final BackupRepository inner;
  final bool failPendingSources;
  int replaceCalls = 0;
  @override
  Future<BackupArtifact> exportBackup(String requestId, {bool safety = false}) =>
      inner.exportBackup(requestId, safety: safety);
  @override
  Future<RestorePreview> inspectBackup(String requestId, String uri) =>
      inner.inspectBackup(requestId, uri);
  @override
  Future<BackupPayload> readCurrentPayload() => inner.readCurrentPayload();
  @override
  Future<Set<String>> existingTrackIds() => inner.existingTrackIds();
  @override
  Future<BackupPayload> resolveTrackReferences(BackupPayload payload) =>
      inner.resolveTrackReferences(payload);
  @override
  Future<List<String>> pendingSourceNames() async {
    if (failPendingSources) throw StateError('sources query failed');
    return inner.pendingSourceNames();
  }

  @override
  Future<String?> writeSafetyBackup(String requestId, BackupPayload payload) =>
      inner.writeSafetyBackup(requestId, payload);
  @override
  Future<void> replaceUserData(BackupPayload payload, {required BackupPayload expectedCurrent}) {
    replaceCalls += 1;
    return inner.replaceUserData(payload, expectedCurrent: expectedCurrent);
  }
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

  Future<void> seedAllCategories() async {
    await database.favoriteDao.setFavorite(
      'track-fab096379bd8eb3636966d5649a975de',
      true,
      now: DateTime(2026, 1, 1),
    );
    final playlist = await database.playlistDao.createPlaylist('原歌单');
    await database.playlistDao.addTrack(playlist, 'track-fab096379bd8eb3636966d5649a975de');
    await database.historyDao.record(
      trackId: 'track-fab096379bd8eb3636966d5649a975de',
      playedAt: DateTime(2026, 1, 2),
      listenedMs: 31000,
    );
    await database.saveSetting('appearance', 'light');
  }

  void expectPayloadRowsEqual(BackupPayload a, BackupPayload b) {
    expect(a.favorites, b.favorites);
    expect(a.playlists, b.playlists);
    expect(a.playlistItems, b.playlistItems);
    expect(a.history, b.history);
    expect(a.settings, b.settings);
  }

  test('cancelled or failed safety backup performs zero replacement calls', () async {
    await seedAllCategories();
    for (final entry in <(_StubGateway, Type)>[
      (_StubGateway(cancel: true), SafetyBackupCancelled),
      (_StubGateway(failCreate: true), SafetyBackupFailed),
    ]) {
      final spy = _SpyRepository(DriftBackupRepository(database: database, gateway: entry.$1));
      final localService = BackupService(repository: spy);
      final before = await repository.readCurrentPayload();
      await expectLater(
        localService.replaceAll('r1', before),
        throwsA(isA<Object>().having((e) => e.runtimeType, 'type', entry.$2)),
      );
      expect(spy.replaceCalls, 0);
      expectPayloadRowsEqual(await repository.readCurrentPayload(), before);
    }
  });

  test('a late settings-stage failure rolls back all five user-data sets byte for byte', () async {
    await seedAllCategories();
    final before = await repository.readCurrentPayload();
    final payload = BackupPayload(
      createdAt: DateTime.utc(2026, 12, 24),
      favorites: const [],
      playlists: const [PlaylistBackup(id: 'new-p', name: '新', createdAtMs: 1, updatedAtMs: 1)],
      playlistItems: const [
        PlaylistItemBackup(
          itemId: 'new-i',
          playlistId: 'new-p',
          trackId: 'track-fab096379bd8eb3636966d5649a975de',
          position: 0,
        ),
      ],
      history: const [
        HistoryBackup(
          id: 999,
          trackId: 'track-fab096379bd8eb3636966d5649a975de',
          playedAtMs: 5,
          listenedMs: 40000,
        ),
      ],
      // Duplicate setting keys fail on the last write stage, after every other set was inserted.
      settings: const [
        SettingBackup(key: 'dup', value: '1'),
        SettingBackup(key: 'dup', value: '2'),
      ],
    );
    await expectLater(service.replaceAll('r1', payload), throwsA(anything));
    expectPayloadRowsEqual(await repository.readCurrentPayload(), before);
  });

  test('restore keeps duplicate order, overrides and history while leaving playback snapshot untouched', () async {
    await seedAllCategories();
    await database
        .into(database.playbackSnapshots)
        .insert(
          PlaybackSnapshotsCompanion.insert(
            id: const Value(1),
            currentTrackId: const Value('track-fab096379bd8eb3636966d5649a975de'),
            positionMs: const Value(12345),
            queueJson: '{"queue":"original"}',
            mode: const Value('sequence'),
            queueVersion: const Value(3),
            updatedAt: 777,
          ),
        );
    final playlist = (await database.select(database.playlists).get()).single.id;
    await database.playlistDao.addTrack(playlist, 'track-fab096379bd8eb3636966d5649a975de');
    final payload = await repository.readCurrentPayload();
    expect(BackupCodec.encode(payload), isNot(contains('queueJson')));
    expect(BackupCodec.encode(payload), isNot(contains('original')));

    await database.delete(database.favorites).go();
    await database.playlistDao.deletePlaylist(playlist);

    await service.replaceAll('r1', payload);

    final items = await database.playlistDao.watchItems(playlist).first;
    expect(
      items.map((i) => i.itemId).toList(),
      payload.playlistItems.map((i) => i.itemId).toList(),
    );
    expect(items.map((i) => i.position).toList(), [0, 1]);
    expect(await database.favoriteDao.isFavorite('track-fab096379bd8eb3636966d5649a975de'), isTrue);
    final snapshots = await database.select(database.playbackSnapshots).get();
    expect(snapshots, hasLength(1));
    expect(snapshots.single.queueJson, '{"queue":"original"}');
    expect(snapshots.single.positionMs, 12345);
  });

  test('equal-timestamp history retains ids and deterministic recency order', () async {
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '2', identityKey: 'track-2', title: 'B'),
    );
    await database.historyDao.record(
      trackId: 'track-fab096379bd8eb3636966d5649a975de',
      playedAt: DateTime.fromMillisecondsSinceEpoch(1000),
      listenedMs: 30000,
    );
    await database.historyDao.record(
      trackId: stableTrackIdForFile('media-store:2'),
      playedAt: DateTime.fromMillisecondsSinceEpoch(1000),
      listenedMs: 30000,
    );
    final payload = await repository.readCurrentPayload();
    await database.historyDao.clearAll();
    await service.replaceAll('r1', payload);
    final recent = await database.historyDao.watchRecent().first;
    expect(recent.map((e) => e.trackId).toList(), [
      stableTrackIdForFile('media-store:2'),
      'track-fab096379bd8eb3636966d5649a975de',
    ]);
  });

  test(
    'a pendingSourceNames failure happens before commit and leaves current data unchanged',
    () async {
      await seedAllCategories();
      final before = await repository.readCurrentPayload();
      final spy = _SpyRepository(repository, failPendingSources: true);
      final localService = BackupService(repository: spy);
      await expectLater(localService.replaceAll('r1', before), throwsA(isA<StateError>()));
      expect(spy.replaceCalls, 0);
      expectPayloadRowsEqual(await repository.readCurrentPayload(), before);
    },
  );

  test('a write committed after the safety snapshot aborts restore and keeps that write', () async {
    await database.favoriteDao.setFavorite('track-fab096379bd8eb3636966d5649a975de', true);
    final gateway = _StubGateway()
      ..onCreate = () async {
        await database.historyDao.record(
          trackId: 'track-fab096379bd8eb3636966d5649a975de',
          playedAt: DateTime(2026, 1, 1),
          listenedMs: 30000,
        );
      };
    final repo = DriftBackupRepository(database: database, gateway: gateway);
    service = BackupService(repository: repo);
    final restore = BackupPayload(
      createdAt: DateTime.utc(2026, 12, 24),
      favorites: const [],
      playlists: const [],
      playlistItems: const [],
      history: const [],
      settings: const [],
    );
    await expectLater(
      service.replaceAll('r1', restore),
      throwsA(isA<RestoreConcurrentModification>()),
    );
    expect(await database.select(database.playHistory).get(), hasLength(1));
    expect(await database.favoriteDao.isFavorite('track-fab096379bd8eb3636966d5649a975de'), isTrue);
  });

  test(
    'permission markers and lyrics token are excluded from backup and survive restore',
    () async {
      await database.saveSetting('audio_permission_requested', 'true');
      await database.saveSetting('notification_permission_requested', 'true');
      await database.saveSetting('appearance', 'light');
      await database.saveSetting('lyrics_token', 'local-secret');
      final exported = await repository.readCurrentPayload();
      expect(exported.settings.map((s) => s.key), ['appearance']);
      final payload = BackupPayload(
        createdAt: DateTime.utc(2026, 12, 24),
        favorites: const [],
        playlists: const [],
        playlistItems: const [],
        history: const [],
        settings: const [
          SettingBackup(key: 'appearance', value: 'dark', schemaVersion: 4),
          SettingBackup(key: 'audio_permission_requested', value: 'false'),
          SettingBackup(key: 'lyrics_token', value: 'foreign-secret'),
        ],
      );
      await service.replaceAll('r-perm', payload);
      expect(await database.readSetting('audio_permission_requested'), 'true');
      expect(await database.readSetting('notification_permission_requested'), 'true');
      expect(await database.readSetting('lyrics_token'), 'local-secret');
      final appearanceRow = (await database.select(database.settingsEntries).get()).firstWhere(
        (r) => r.key == 'appearance',
      );
      expect(appearanceRow.value, 'dark');
      expect(appearanceRow.schemaVersion, 4);
    },
  );

  test('restore validates references again and refuses ghost tracks', () async {
    final payload = BackupPayload(
      createdAt: DateTime.utc(2026, 12, 24),
      favorites: const [FavoriteBackup(trackId: 'ghost', addedAtMs: 1)],
      playlists: const [],
      playlistItems: const [],
      history: const [],
      settings: const [],
    );
    await expectLater(service.replaceAll('r1', payload), throwsA(isA<UnresolvedReferences>()));
  });

  // Regression (A3): trackMetadata references count in the restore
  // guard. A legacy metadata id that is ambiguous between two copies
  // stays unresolved and must block the restore, not be silently
  // dropped while the rest of the payload replaces user data.
  test('restore refuses ambiguous trackMetadata reference', () async {
    // Second copy of the same content: identity 'recording-1' now
    // names two tracks, so a legacy metadata reference to it is
    // ambiguous.
    await database.libraryDao.upsertAudio(
      scannedAudio(
        sourceId: 'saf:xyz',
        sourceType: SourceType.saf,
        externalId: 'doc-1',
        identityKey: 'recording-1',
      ),
    );
    expect(await database.select(database.tracks).get(), hasLength(2));
    final spy = _SpyRepository(repository);
    final localService = BackupService(repository: spy);
    final payload = BackupPayload(
      createdAt: DateTime.utc(2026, 12, 24),
      favorites: const [],
      playlists: const [],
      playlistItems: const [],
      history: const [],
      settings: const [],
      trackMetadata: const [TrackMetadataBackup(trackId: 'recording-1', title: '劫持标题')],
    );
    await expectLater(
      localService.replaceAll('r1', payload),
      throwsA(
        isA<UnresolvedReferences>().having((error) => error.trackIds, 'trackIds', ['recording-1']),
      ),
    );
    expect(spy.replaceCalls, 0);
    final titles = (await database.select(database.tracks).get()).map((row) => row.title);
    expect(titles, isNot(contains('劫持标题')));
  });
}
