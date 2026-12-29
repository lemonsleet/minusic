import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/database/data_repair.dart';
import 'package:minusic/features/library/data/library_channel_gateway.dart';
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

    expect(firstPage.single.id, stableTrackIdForFile('media-store:1'));
    expect(firstPage.single.id, isNot('recording-a'));
    expect(secondPage.single.id, stableTrackIdForFile('media-store:2'));
  });

  test('two files by the same singer aggregate into one artist', () async {
    Map<String, Object?> item(String externalId, String hash) => {
      'sourceId': 'media-store',
      'sourceType': 'mediaStore',
      'sourceUri': 'content://media/external/audio/media',
      'sourceName': '设备音频',
      'externalId': externalId,
      'identityKey': 'content-sha256:$hash',
      'contentHash': hash,
      'uri': 'content://media/external/audio/media/$externalId',
      'relativePath': 'Music/$externalId.mp3',
      'embeddedTitle': '歌$externalId',
      'embeddedArtist': '林一',
    };
    final event = ScanEventCodec.decode({
      'type': 'batch',
      'processedCount': 2,
      'items': [item('1', 'aaa'), item('2', 'bbb')],
    });
    for (final audio in event.items) {
      await database.libraryDao.upsertAudio(audio);
    }
    final artists = await database.libraryDao.watchArtists().first;
    expect(artists, hasLength(1));
    expect(artists.single.name, '林一');
    expect(artists.single.trackCount, 2);
  });

  test('external tag edit rescan keeps one track and every user reference', () async {
    await database.libraryDao.upsertAudio(
      scannedAudio(identityKey: 'content-sha256:old', title: '旧标题', artist: '旧歌手'),
    );
    final trackId = stableTrackIdForFile('media-store:1');
    await database.favoriteDao.setFavorite(trackId, true);
    final playlistId = await database.playlistDao.createPlaylist('通勤');
    await database.playlistDao.addTrack(playlistId, trackId);
    await database.historyDao.record(
      trackId: trackId,
      playedAt: DateTime(2026, 12, 28),
      listenedMs: 45000,
    );
    await (database.update(database.tracks)..where((row) => row.id.equals(trackId))).write(
      const TracksCompanion(lyricsText: Value('[00:01.00]歌词'), lyricsSource: Value('paste')),
    );

    // Same file (same source + externalId), tags edited externally: the
    // full-file hash and therefore identityKey change completely.
    await database.libraryDao.upsertAudio(
      scannedAudio(identityKey: 'content-sha256:new', title: '新标题', artist: '新歌手'),
    );

    final tracks = await database.libraryDao.watchTracks(const TrackQuery()).first;
    expect(tracks, hasLength(1));
    expect(tracks.single.id, trackId);
    expect(tracks.single.title, '新标题');
    expect(tracks.single.artistName, '新歌手');
    final row = await (database.select(
      database.tracks,
    )..where((item) => item.id.equals(trackId))).getSingle();
    expect(row.identityKey, 'content-sha256:new');
    expect(row.lyricsText, '[00:01.00]歌词');
    expect(await database.favoriteDao.isFavorite(trackId), isTrue);
    final items = await database.select(database.playlistItems).get();
    expect(items.single.trackId, trackId);
    final history = await database.select(database.playHistory).get();
    expect(history.single.trackId, trackId);
    final file = await database.select(database.audioFiles).getSingle();
    expect(file.trackId, trackId);
    expect(file.identityKey, 'content-sha256:new');
  });

  // Regression (batch A review F1): identical content in two places is
  // two tracks. The content hash is a weak hint and must not merge a
  // copy whose primary file is still available.
  test('same content under a second source stays two tracks', () async {
    await database.libraryDao.upsertAudio(scannedAudio(identityKey: 'content-sha256:same'));
    final firstId = stableTrackIdForFile('media-store:1');
    await database.favoriteDao.setFavorite(firstId, true);
    await database.libraryDao.upsertAudio(
      scannedAudio(
        sourceId: 'saf:xyz',
        sourceType: SourceType.saf,
        externalId: 'doc-1',
        identityKey: 'content-sha256:same',
      ),
    );
    final tracks = await database.libraryDao.watchTracks(const TrackQuery()).first;
    expect(tracks, hasLength(2));
    final files = await database.select(database.audioFiles).get();
    expect(files, hasLength(2));
    expect(files.map((file) => file.trackId).toSet(), hasLength(2));

    // Editing one copy's tags externally must not hijack the other
    // copy's track or its favorite.
    await database.libraryDao.upsertAudio(
      scannedAudio(
        sourceId: 'saf:xyz',
        sourceType: SourceType.saf,
        externalId: 'doc-1',
        identityKey: 'content-sha256:edited',
        title: '改过的标题',
      ),
    );
    final after = await database.libraryDao.watchTracks(const TrackQuery()).first;
    expect(after, hasLength(2));
    expect(after.singleWhere((track) => track.id == firstId).title, isNot('改过的标题'));
    expect(await database.favoriteDao.isFavorite(firstId), isTrue);
  });

  // Regression (batch A review F5): two legacy tracks claiming the same
  // primary file with a null file link must merge, not crash the scan.
  test('split pair with null link and shared primary merges without crashing', () async {
    await database.libraryDao.upsertAudio(scannedAudio(identityKey: 'content-sha256:a'));
    final file = await database.select(database.audioFiles).getSingle();
    final survivor = await database.select(database.tracks).getSingle();
    // Forge the legacy split: a second track with the same primary file
    // and the file link cleared.
    await database
        .into(database.tracks)
        .insert(
          TracksCompanion.insert(
            id: 'legacy-split',
            identityKey: 'content-sha256:stale',
            primaryFileId: file.id,
            title: '旧标题',
          ),
        );
    await database.favoriteDao.setFavorite('legacy-split', true);
    await (database.update(database.audioFiles)..where((row) => row.id.equals(file.id))).write(
      const AudioFilesCompanion(trackId: Value(null)),
    );

    await database.libraryDao.upsertAudio(scannedAudio(identityKey: 'content-sha256:a'));

    final tracks = await database.select(database.tracks).get();
    expect(tracks, hasLength(1));
    expect(await database.favoriteDao.isFavorite(tracks.single.id), isTrue);
    // A4 deterministic order: with the file link null there is no
    // file-link target, so the claimant carrying the user reference
    // (the favorite) survives instead of whichever row came first.
    expect(tracks.single.id, 'legacy-split');
    expect(survivor.id, isNot(tracks.single.id));
  });

  // Regression (A4): the file-link target outranks a primary claimant
  // carrying more references, so a rescan never swaps the track id a
  // file is already linked to.
  test('split pair survivor prefers the file-link target over references', () async {
    await database.libraryDao.upsertAudio(scannedAudio(identityKey: 'content-sha256:a'));
    final file = await database.select(database.audioFiles).getSingle();
    final linked = await database.select(database.tracks).getSingle();
    await database
        .into(database.tracks)
        .insert(
          TracksCompanion.insert(
            id: 'legacy-split',
            identityKey: 'content-sha256:stale',
            primaryFileId: file.id,
            title: '旧标题',
          ),
        );
    await database.favoriteDao.setFavorite('legacy-split', true);
    // File link stays pointing at the original track.
    expect(file.trackId, linked.id);

    await database.libraryDao.upsertAudio(scannedAudio(identityKey: 'content-sha256:a'));

    final tracks = await database.select(database.tracks).get();
    expect(tracks, hasLength(1));
    expect(tracks.single.id, linked.id);
    expect(await database.favoriteDao.isFavorite(linked.id), isTrue);
  });

  // Regression (A4): adoption among several identity matches whose
  // copies are gone is deterministic -- references/manual first --
  // not whichever candidate the storage order returns first.
  test('identity adoption prefers the candidate with user references', () async {
    await database.libraryDao.upsertAudio(scannedAudio(identityKey: 'content-sha256:same'));
    await database.libraryDao.upsertAudio(
      scannedAudio(
        sourceId: 'saf:xyz',
        sourceType: SourceType.saf,
        externalId: 'doc-1',
        identityKey: 'content-sha256:same',
      ),
    );
    final referencedId = stableTrackIdForFile('saf:xyz:doc-1');
    await database.favoriteDao.setFavorite(referencedId, true);
    // Both copies vanish, so both tracks are adoptable.
    await database
        .update(database.audioFiles)
        .write(const AudioFilesCompanion(availability: Value('offline')));

    // The song returns under a third source/file.
    await database.libraryDao.upsertAudio(
      scannedAudio(
        sourceId: 'saf:return',
        sourceType: SourceType.saf,
        externalId: 'doc-2',
        identityKey: 'content-sha256:same',
      ),
    );

    final tracks = await database.select(database.tracks).get();
    expect(tracks, hasLength(2));
    final returnedFile = await (database.select(
      database.audioFiles,
    )..where((row) => row.id.equals('saf:return:doc-2'))).getSingle();
    expect(returnedFile.trackId, referencedId);
    final adopted = tracks.singleWhere((track) => track.id == referencedId);
    expect(adopted.primaryFileId, 'saf:return:doc-2');
    expect(await database.favoriteDao.isFavorite(referencedId), isTrue);
  });

  // Regression (batch A review F2): when the donor is fresher, its
  // scanned tag originals replace the survivor's stale ones so
  // "restore tag artist" returns the new name, not the pre-edit one.
  test('merge adopts fresher donor scanned tag originals', () async {
    await database.libraryDao.upsertAudio(
      scannedAudio(identityKey: 'content-sha256:old', title: '旧标题', artist: '旧歌手'),
    );
    final survivorId = stableTrackIdForFile('media-store:1');
    // Donor: the post-edit duplicate whose file identity matches its
    // track identity (fresher), carrying the new tag values.
    await database
        .into(database.audioFiles)
        .insert(
          AudioFilesCompanion.insert(
            id: 'media-store:2',
            sourceId: 'media-store',
            externalId: '2',
            uri: 'content://audio/2',
            relativePath: '2.mp3',
            identityKey: 'content-sha256:new',
            availability: const Value('available'),
          ),
        );
    await database
        .into(database.artists)
        .insert(ArtistsCompanion.insert(id: 'artist-新歌手', name: '新歌手', normalizedName: '新歌手'));
    await database
        .into(database.tracks)
        .insert(
          TracksCompanion.insert(
            id: 'donor',
            identityKey: 'content-sha256:new',
            primaryFileId: 'media-store:2',
            title: '新标题',
            artistId: const Value('artist-新歌手'),
            scannedTitle: const Value('新标题'),
            scannedArtistName: const Value('新歌手'),
          ),
        );

    await (database.update(database.audioFiles)..where((row) => row.id.equals('media-store:2')))
        .write(const AudioFilesCompanion(trackId: Value('donor')));
    // The survivor's file was edited externally, so its stored identity
    // is stale relative to the file: the donor is the fresher side.
    await (database.update(database.audioFiles)..where((row) => row.id.equals('media-store:1')))
        .write(const AudioFilesCompanion(identityKey: Value('content-sha256:new')));
    await mergeTrackInto(database, survivorId, 'donor');

    final row = await (database.select(
      database.tracks,
    )..where((item) => item.id.equals(survivorId))).getSingle();
    expect(row.title, '新标题');
    expect(row.scannedTitle, '新标题');
    expect(row.scannedArtistName, '新歌手');
  });
}
