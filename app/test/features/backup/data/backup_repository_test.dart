import 'package:drift/drift.dart' show InsertMode, Value;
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

  // Seeds one track + its primary file with independent identities, so
  // the byTrack and byFile resolution routes can be made to disagree.
  Future<void> seedTrack({
    required String trackId,
    required String trackIdentity,
    required String fileId,
    required String fileIdentity,
  }) async {
    await database
        .into(database.sources)
        .insert(
          SourcesCompanion.insert(
            id: 'media-store',
            type: 'mediaStore',
            uri: 'content://media',
            displayName: 'Device',
            lastSeenAt: 1,
          ),
          mode: InsertMode.insertOrIgnore,
        );
    await database
        .into(database.audioFiles)
        .insert(
          AudioFilesCompanion.insert(
            id: fileId,
            sourceId: 'media-store',
            externalId: fileId,
            uri: 'content://audio/$fileId',
            relativePath: '$fileId.mp3',
            identityKey: fileIdentity,
          ),
        );
    await database
        .into(database.tracks)
        .insert(
          TracksCompanion.insert(
            id: trackId,
            identityKey: trackIdentity,
            primaryFileId: fileId,
            title: trackId,
          ),
        );
    await (database.update(
      database.audioFiles,
    )..where((row) => row.id.equals(fileId))).write(AudioFilesCompanion(trackId: Value(trackId)));
  }

  test('export captures all five user-data sets plus settings', () async {
    await database.libraryDao.upsertAudio(scannedAudio());
    await database.favoriteDao.setFavorite('track-fab096379bd8eb3636966d5649a975de', true);
    final playlist = await database.playlistDao.createPlaylist('通勤');
    await database.playlistDao.addTrack(playlist, 'track-fab096379bd8eb3636966d5649a975de');
    await database.playlistDao.addTrack(playlist, 'track-fab096379bd8eb3636966d5649a975de');
    await database.historyDao.record(
      trackId: 'track-fab096379bd8eb3636966d5649a975de',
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
    await database.favoriteDao.setFavorite('track-fab096379bd8eb3636966d5649a975de', true);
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

  test('export and restore carry manual title artist album and lyrics', () async {
    await database.libraryDao.upsertAudio(scannedAudio());
    final trackId = stableTrackIdForFile('media-store:1');
    await (database.update(database.tracks)..where((row) => row.id.equals(trackId))).write(
      const TracksCompanion(
        title: Value('手动标题'),
        titleSource: Value('manual'),
        albumName: Value(null),
        albumSource: Value('manual'),
        lyricsText: Value('[00:01.00]歌词'),
        lyricsSource: Value('file'),
        lyricsFileName: Value('night.lrc'),
      ),
    );
    await database
        .into(database.artists)
        .insert(
          ArtistsCompanion.insert(id: 'manual-artist:手动歌手', name: '手动歌手', normalizedName: '手动歌手'),
        );
    await (database.update(database.tracks)..where((row) => row.id.equals(trackId))).write(
      const TracksCompanion(artistId: Value('manual-artist:手动歌手'), artistSource: Value('manual')),
    );

    final artifact = await repository.exportBackup('req-meta');
    final payload = BackupCodec.decode(artifact.content);
    expect(payload.trackMetadata, hasLength(1));
    expect(payload.trackMetadata!.single.title, '手动标题');
    expect(payload.trackMetadata!.single.artistName, '手动歌手');
    expect(payload.trackMetadata!.single.albumSource, 'manual');
    expect(payload.trackMetadata!.single.albumName, isNull);
    expect(payload.trackMetadata!.single.lyricsText, '[00:01.00]歌词');

    // Simulate a fresh library state: overrides gone, then restore.
    final current = await repository.readCurrentPayload();
    await (database.update(database.tracks)..where((row) => row.id.equals(trackId))).write(
      const TracksCompanion(
        title: Value('夜航'),
        titleSource: Value('embedded'),
        artistId: Value('artist-林一'),
        artistSource: Value('embedded'),
        albumName: Value('测试专辑'),
        albumSource: Value('embedded'),
        lyricsText: Value(null),
        lyricsSource: Value(null),
        lyricsFileName: Value(null),
      ),
    );
    final expected = await repository.readCurrentPayload();
    expect(expected.trackMetadata, isEmpty);
    await repository.replaceUserData(payload, expectedCurrent: expected);
    final detail = (await database.libraryDao.findTrackDetail(trackId))!;
    expect(detail.title, '手动标题');
    expect(detail.artistName, '手动歌手');
    expect(detail.albumName, isNull);
    expect(detail.lyricsText, '[00:01.00]歌词');
    expect(detail.lyricsFileName, 'night.lrc');
    expect(current.trackMetadata, hasLength(1));
  });

  test('restoring a legacy backup without metadata preserves manual edits', () async {
    await database.libraryDao.upsertAudio(scannedAudio());
    final trackId = stableTrackIdForFile('media-store:1');
    await (database.update(database.tracks)..where((row) => row.id.equals(trackId))).write(
      const TracksCompanion(
        title: Value('手动标题'),
        titleSource: Value('manual'),
        lyricsText: Value('歌词'),
        lyricsSource: Value('paste'),
      ),
    );
    final legacy = BackupPayload(
      createdAt: DateTime.utc(2026, 12, 24),
      favorites: const [],
      playlists: const [],
      playlistItems: const [],
      history: const [],
      settings: const [],
    );
    final expected = await repository.readCurrentPayload();
    await repository.replaceUserData(legacy, expectedCurrent: expected);
    final detail = (await database.libraryDao.findTrackDetail(trackId))!;
    expect(detail.title, '手动标题');
    expect(detail.lyricsText, '歌词');
  });

  // Regression (batch A review F3): restoring must not destroy manual
  // edits whose scanned tag original is unknown (legacy scanned=null),
  // even when the backup does not mention the track.
  test('restore preserves manual edits when scanned originals are null', () async {
    await database.libraryDao.upsertAudio(scannedAudio());
    final trackId = stableTrackIdForFile('media-store:1');
    await database
        .into(database.artists)
        .insert(
          ArtistsCompanion.insert(id: 'manual-artist:手动歌手', name: '手动歌手', normalizedName: '手动歌手'),
        );
    await (database.update(database.tracks)..where((row) => row.id.equals(trackId))).write(
      const TracksCompanion(
        title: Value('手动标题'),
        titleSource: Value('manual'),
        artistId: Value('manual-artist:手动歌手'),
        artistSource: Value('manual'),
        albumName: Value('手动专辑'),
        albumSource: Value('manual'),
        scannedTitle: Value(null),
        scannedArtistName: Value(null),
        scannedAlbumName: Value(null),
      ),
    );
    final payload = BackupPayload(
      createdAt: DateTime.utc(2026, 12, 28),
      favorites: const [],
      playlists: const [],
      playlistItems: const [],
      history: const [],
      settings: const [],
      trackMetadata: const [],
    );
    final expected = await repository.readCurrentPayload();
    await repository.replaceUserData(payload, expectedCurrent: expected);
    final row = await (database.select(
      database.tracks,
    )..where((item) => item.id.equals(trackId))).getSingle();
    expect(row.title, '手动标题');
    expect(row.titleSource, 'manual');
    expect(row.artistId, 'manual-artist:手动歌手');
    expect(row.artistSource, 'manual');
    expect(row.albumName, '手动专辑');
    expect(row.albumSource, 'manual');
  });

  // Regression (batch A review F4): a legacy backup referencing tracks
  // by content identity resolves against a freshly scanned library.
  test('legacy backup track ids resolve by content identity', () async {
    await database.libraryDao.upsertAudio(scannedAudio(identityKey: 'content-sha256:legacy'));
    final trackId = stableTrackIdForFile('media-store:1');
    final legacy = BackupCodec.encode(
      BackupPayload(
        createdAt: DateTime.utc(2026, 12, 24),
        favorites: const [FavoriteBackup(trackId: 'content-sha256:legacy', addedAtMs: 7)],
        playlists: const [PlaylistBackup(id: 'pl-1', name: '通勤', createdAtMs: 1, updatedAtMs: 2)],
        playlistItems: const [
          PlaylistItemBackup(
            itemId: 'item-1',
            playlistId: 'pl-1',
            trackId: 'content-sha256:legacy',
            position: 0,
          ),
        ],
        history: const [],
        settings: const [],
        trackMetadata: const [
          TrackMetadataBackup(trackId: 'content-sha256:legacy', title: '旧手动标题'),
        ],
      ),
    );
    final uri = await gateway.createDocument('legacy.json', legacy);
    final preview = await repository.inspectBackup('req-legacy', uri!);
    expect(preview.unresolvedTrackIds, isEmpty);
    expect(preview.payload.favorites.single.trackId, trackId);
    expect(preview.payload.playlistItems.single.trackId, trackId);
    expect(preview.payload.trackMetadata!.single.trackId, trackId);

    final expected = await repository.readCurrentPayload();
    await repository.replaceUserData(preview.payload, expectedCurrent: expected);
    expect(await database.favoriteDao.isFavorite(trackId), isTrue);
    final detail = (await database.libraryDao.findTrackDetail(trackId))!;
    expect(detail.title, '旧手动标题');
  });

  // Regression (A2): two tracks sharing one content identity make a
  // legacy reference to that identity ambiguous; it must stay
  // unresolved instead of resolving to either copy.
  test('legacy id shared by two tracks stays unresolved', () async {
    await seedTrack(
      trackId: 'track-a',
      trackIdentity: 'content-sha256:same',
      fileId: 'file-a',
      fileIdentity: 'content-sha256:same',
    );
    await seedTrack(
      trackId: 'track-b',
      trackIdentity: 'content-sha256:same',
      fileId: 'file-b',
      fileIdentity: 'content-sha256:same',
    );
    final payload = BackupPayload(
      createdAt: DateTime.utc(2026, 12, 24),
      favorites: const [FavoriteBackup(trackId: 'content-sha256:same', addedAtMs: 1)],
      playlists: const [],
      playlistItems: const [],
      history: const [],
      settings: const [],
    );
    final resolved = await repository.resolveTrackReferences(payload);
    expect(resolved.favorites.single.trackId, 'content-sha256:same');
  });

  // Regression (A2): mixed ambiguity -- the track-identity route names
  // one track while a file link names another. Taking the union (not
  // short-circuiting on the first route) keeps it unresolved.
  test('legacy id ambiguous across track and file routes stays unresolved', () async {
    await seedTrack(
      trackId: 'track-a',
      trackIdentity: 'content-sha256:legacy',
      fileId: 'file-a',
      fileIdentity: 'content-sha256:edited-a',
    );
    await seedTrack(
      trackId: 'track-b',
      trackIdentity: 'content-sha256:other',
      fileId: 'file-b',
      fileIdentity: 'content-sha256:legacy',
    );
    final payload = BackupPayload(
      createdAt: DateTime.utc(2026, 12, 24),
      favorites: const [FavoriteBackup(trackId: 'content-sha256:legacy', addedAtMs: 1)],
      playlists: const [],
      playlistItems: const [],
      history: const [],
      settings: const [],
      trackMetadata: const [TrackMetadataBackup(trackId: 'content-sha256:legacy', title: '旧手动标题')],
    );
    final resolved = await repository.resolveTrackReferences(payload);
    expect(resolved.favorites.single.trackId, 'content-sha256:legacy');
    expect(resolved.trackMetadata!.single.trackId, 'content-sha256:legacy');
  });
}
