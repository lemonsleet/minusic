import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/library/data/track_editor_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';

import '../fixtures.dart';

void main() {
  late AppDatabase db;
  late DriftTrackEditorRepository repository;

  setUp(() {
    db = AppDatabase.forTest(NativeDatabase.memory());
    repository = DriftTrackEditorRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('manual metadata and lyrics update detail and survive a later scan', () async {
    await db.libraryDao.upsertAudio(scannedAudio());
    await repository.saveTrackEdits(
      trackId: 'track-fab096379bd8eb3636966d5649a975de',
      newArtworkRef: '/private/track-covers/custom.jpg',
      title: '夜色航线',
      artistName: '新歌手',
      albumName: '星港',
      lyricsText: '[00:01.00]第一句\n第二句',
      lyricsSource: 'file',
      lyricsFileName: 'night.lrc',
    );

    var detail = (await db.libraryDao.findTrackDetail('track-fab096379bd8eb3636966d5649a975de'))!;
    expect(detail.title, '夜色航线');
    expect(detail.artistName, '新歌手');
    expect(detail.albumName, '星港');
    expect(detail.lyricsText, '[00:01.00]第一句\n第二句');
    expect(detail.lyricsSource, 'file');
    expect(detail.lyricsFileName, 'night.lrc');
    final track = (await db.libraryDao.findTrackById('track-fab096379bd8eb3636966d5649a975de'))!;
    expect(track.title, '夜色航线');
    expect(track.artistName, '新歌手');

    await db.libraryDao.upsertAudio(scannedAudio(title: '扫描标题', artist: '扫描歌手', albumName: '扫描专辑'));
    detail = (await db.libraryDao.findTrackDetail('track-fab096379bd8eb3636966d5649a975de'))!;
    expect(detail.title, '夜色航线');
    expect(detail.artistName, '新歌手');
    expect(detail.albumName, '星港');
    expect(detail.artworkRef, '/private/track-covers/custom.jpg');
    expect(detail.lyricsText, contains('第一句'));
  });

  test('blank title is rejected and blank album or lyrics clear cleanly', () async {
    await db.libraryDao.upsertAudio(scannedAudio());
    await expectLater(
      repository.saveTrackEdits(
        trackId: 'track-fab096379bd8eb3636966d5649a975de',
        title: '   ',
        artistName: '歌手',
      ),
      throwsArgumentError,
    );
    await repository.saveTrackEdits(
      trackId: 'track-fab096379bd8eb3636966d5649a975de',
      title: '保留标题',
      artistName: '',
      albumName: '   ',
      lyricsText: '   ',
    );
    final detail = (await db.libraryDao.findTrackDetail('track-fab096379bd8eb3636966d5649a975de'))!;
    expect(detail.title, '保留标题');
    // Clearing the artist restores the scanned tag value instead of
    // pinning a manual unknown artist.
    expect(detail.artistName, '林一');
    expect(detail.artistSource, 'embedded');
    expect(detail.albumName, isNull);
    expect(detail.lyricsText, isNull);
  });

  test('manual artist link is isolated from another track sharing an artist row', () async {
    await db.libraryDao.upsertAudio(scannedAudio());
    await db.libraryDao.upsertAudio(
      scannedAudio(externalId: '2', identityKey: 'track-2', artist: '共享歌手'),
    );
    await repository.saveTrackEdits(
      trackId: 'track-fab096379bd8eb3636966d5649a975de',
      title: '夜航',
      artistName: '共享歌手',
    );
    final source = AudioSource(
      id: 'media-store',
      type: SourceType.mediaStore,
      uri: 'content://media-store',
      displayName: '设备音频',
    );
    // Simulate the same native artist row changing its reported name on rescan.
    final secondAudio = scannedAudio(externalId: '2', identityKey: 'track-2', artist: '共享歌手');
    await db.libraryDao.upsertAudio(
      ScannedAudio(
        source: source,
        file: secondAudio.file,
        metadata: AudioMetadata(
          title: secondAudio.metadata.title,
          artistName: '改名后的歌手',
          artistId: secondAudio.metadata.artistId,
        ),
      ),
    );
    expect(
      (await db.libraryDao.findTrackDetail('track-fab096379bd8eb3636966d5649a975de'))!.artistName,
      '共享歌手',
    );
  });

  test(
    'renamed manual artist leaves no zero-track ghost artist on rescan or artist list',
    () async {
      await db.libraryDao.upsertAudio(scannedAudio(artist: '旧歌手甲'));
      await db.libraryDao.upsertAudio(
        scannedAudio(externalId: '2', identityKey: 't2', artist: '旧歌手乙'),
      );
      await repository.saveTrackEdits(
        trackId: 'track-fab096379bd8eb3636966d5649a975de',
        title: '夜航',
        artistName: '新歌手',
      );
      var artists = await db.libraryDao.watchArtists().first;
      expect(artists.where((a) => a.trackCount == 0), isEmpty);
      expect(artists.map((a) => a.name), isNot(contains('旧歌手甲')));

      await db.libraryDao.upsertAudio(scannedAudio(artist: '旧歌手甲'));
      artists = await db.libraryDao.watchArtists().first;
      expect(artists.where((a) => a.trackCount == 0), isEmpty);
      expect(artists.map((a) => a.name), isNot(contains('旧歌手甲')));
    },
  );

  test('lyricsText is tri-state: omitted keeps, empty clears, text replaces', () async {
    await db.libraryDao.upsertAudio(scannedAudio());
    final trackId = stableTrackIdForFile('media-store:1');
    await repository.saveTrackEdits(
      trackId: trackId,
      title: '夜航',
      artistName: '林一',
      lyricsText: '第一句',
      lyricsSource: 'file',
      lyricsFileName: 'night.lrc',
    );
    // Editing only title/album (lyrics omitted) must not wipe lyrics.
    await repository.saveTrackEdits(
      trackId: trackId,
      title: '新标题',
      artistName: '林一',
      albumName: '新专辑',
    );
    var detail = (await db.libraryDao.findTrackDetail(trackId))!;
    expect(detail.title, '新标题');
    expect(detail.lyricsText, '第一句');
    expect(detail.lyricsSource, 'file');
    expect(detail.lyricsFileName, 'night.lrc');

    await repository.saveTrackEdits(
      trackId: trackId,
      title: '新标题',
      artistName: '林一',
      lyricsText: '第二句',
    );
    detail = (await db.libraryDao.findTrackDetail(trackId))!;
    expect(detail.lyricsText, '第二句');
    expect(detail.lyricsSource, 'paste');
    expect(detail.lyricsFileName, isNull);

    await repository.saveTrackEdits(
      trackId: trackId,
      title: '新标题',
      artistName: '林一',
      lyricsText: '',
    );
    detail = (await db.libraryDao.findTrackDetail(trackId))!;
    expect(detail.lyricsText, isNull);
    expect(detail.lyricsSource, isNull);
  });

  test('clearing the artist restores the tag value and rescan follows the tag', () async {
    await db.libraryDao.upsertAudio(scannedAudio(artist: '标签歌手'));
    final trackId = stableTrackIdForFile('media-store:1');
    await repository.saveTrackEdits(trackId: trackId, title: '夜航', artistName: '手动歌手');
    expect((await db.libraryDao.findTrackDetail(trackId))!.artistName, '手动歌手');
    expect((await db.libraryDao.findTrackDetail(trackId))!.tagArtistName, '标签歌手');

    await repository.saveTrackEdits(trackId: trackId, title: '夜航', artistName: '  ');
    var detail = (await db.libraryDao.findTrackDetail(trackId))!;
    expect(detail.artistName, '标签歌手');
    expect(detail.artistSource, 'embedded');

    // Not pinned: a later rescan with a corrected tag wins.
    await db.libraryDao.upsertAudio(scannedAudio(artist: '更正歌手'));
    detail = (await db.libraryDao.findTrackDetail(trackId))!;
    expect(detail.artistName, '更正歌手');
  });

  test('restoreArtistFromTag reverts only the artist', () async {
    await db.libraryDao.upsertAudio(scannedAudio(artist: '标签歌手'));
    final trackId = stableTrackIdForFile('media-store:1');
    await repository.saveTrackEdits(
      trackId: trackId,
      title: '手动标题',
      artistName: '手动歌手',
      albumName: '手动专辑',
      lyricsText: '歌词',
    );
    await repository.restoreArtistFromTag(trackId);
    final detail = (await db.libraryDao.findTrackDetail(trackId))!;
    expect(detail.artistName, '标签歌手');
    expect(detail.artistSource, 'embedded');
    expect(detail.title, '手动标题');
    expect(detail.albumName, '手动专辑');
    expect(detail.lyricsText, '歌词');
  });
}
