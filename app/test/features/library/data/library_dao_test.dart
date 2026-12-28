import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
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

  test('rescan replaces automatic genre tags and retains every raw value', () async {
    await database.libraryDao.upsertAudio(scannedAudio(genres: ['摇滚', '现场']));
    await database.libraryDao.upsertAudio(scannedAudio(genres: ['摇滚', '独立']));

    final track = await database.libraryDao
        .watchTracks(const TrackQuery())
        .first
        .then((tracks) => tracks.single);

    expect(track.genres, ['摇滚', '独立']);
    final rawTags = await database.libraryDao.rawGenreTags(
      'track-fab096379bd8eb3636966d5649a975de',
    );
    expect(rawTags, ['摇滚', '独立']);
  });

  test('duplicate raw genre occurrences retain their original order', () async {
    await database.libraryDao.upsertAudio(scannedAudio(genres: ['摇滚', '摇滚', '独立']));

    expect(await database.libraryDao.rawGenreTags('track-fab096379bd8eb3636966d5649a975de'), [
      '摇滚',
      '摇滚',
      '独立',
    ]);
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
    await database.libraryDao.saveGenreOverrides(trackId, {'preset:流行'});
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
      scannedAudio(
        identityKey: 'content-sha256:new',
        title: '新标题',
        artist: '新歌手',
        genres: const ['爵士'],
      ),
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
    expect(await database.libraryDao.effectiveGenreIds(trackId), {'preset:流行'});
    final history = await database.select(database.playHistory).get();
    expect(history.single.trackId, trackId);
    expect(await database.libraryDao.rawGenreTags(trackId), ['爵士']);
    final file = await database.select(database.audioFiles).getSingle();
    expect(file.trackId, trackId);
    expect(file.identityKey, 'content-sha256:new');
  });

  test('same content under a second source de-duplicates by identity', () async {
    await database.libraryDao.upsertAudio(scannedAudio(identityKey: 'content-sha256:same'));
    await database.libraryDao.upsertAudio(
      scannedAudio(
        sourceId: 'saf:xyz',
        sourceType: SourceType.saf,
        externalId: 'doc-1',
        identityKey: 'content-sha256:same',
      ),
    );
    final tracks = await database.libraryDao.watchTracks(const TrackQuery()).first;
    expect(tracks, hasLength(1));
    final files = await database.select(database.audioFiles).get();
    expect(files, hasLength(2));
    expect(files.every((file) => file.trackId == tracks.single.id), isTrue);
  });
}
