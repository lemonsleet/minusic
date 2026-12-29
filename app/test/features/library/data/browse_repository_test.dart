import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/collections/data/history_repository.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/library/data/browse_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/library_platform_gateway.dart';
import 'package:minusic/features/library/data/sources_repository.dart';
import 'package:minusic/features/library/data/library_repository.dart';

import '../fixtures.dart';
import '../data/library_repository_test.dart' show FakeGateway;

void main() {
  late AppDatabase database;
  late DriftBrowseRepository browse;

  setUp(() async {
    database = AppDatabase.forTest(NativeDatabase.memory());
    browse = DriftBrowseRepository(database);
  });

  tearDown(() async => database.close());

  Future<void> seedLibrary() async {
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '1', identityKey: 't1', title: 'A', artist: '甲'),
    );
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '2', identityKey: 't2', title: 'B', artist: '乙'),
    );
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '3', identityKey: 't3', title: 'C', artist: '乙'),
    );
  }

  test('albums group by name with unknown last and filter by album', () async {
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '1', identityKey: 't1', title: 'A', albumName: '乙专辑'),
    );
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '2', identityKey: 't2', title: 'B', albumName: '乙专辑'),
    );
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '3', identityKey: 't3', title: 'C', albumName: null),
    );
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '4', identityKey: 't4', title: 'D', albumName: ' \n\t '),
    );
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '5', identityKey: 't5', title: 'E', albumName: '\t\r\n'),
    );
    final albums = await browse.watchAlbums().first;
    expect(albums.map((album) => album.name), ['乙专辑', null]);
    expect(albums.first.trackCount, 2);
    expect(albums.last.trackCount, 3);

    final albumTracks = await database.libraryDao.loadTracks(const TrackQuery(albumName: '乙专辑'));
    expect(
      albumTracks.map((track) => track.id),
      containsAll(<String>[
        stableTrackIdForFile('media-store:1'),
        stableTrackIdForFile('media-store:2'),
      ]),
    );
    final unknown = await database.libraryDao.loadTracks(const TrackQuery(unknownAlbumOnly: true));
    expect(unknown.map((track) => track.id), [
      stableTrackIdForFile('media-store:3'),
      stableTrackIdForFile('media-store:4'),
      stableTrackIdForFile('media-store:5'),
    ]);
  });

  test('artists list reports distinct track counts and puts unknown last', () async {
    await seedLibrary();
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '4', identityKey: 't4', title: 'D', artist: '未知歌手'),
    );
    final artists = await browse.watchArtists().first;
    expect(artists.firstWhere((artist) => artist.name == '乙').trackCount, 2);
    expect(artists.last.name, '未知歌手');
  });

  test(
    'reconcile marks files the platform no longer reports offline and keeps user data',
    () async {
      await seedLibrary();
      await database.favoriteDao.setFavorite(stableTrackIdForFile('media-store:2'), true);
      final playlistId = await database.playlistDao.createPlaylist('通勤');
      await database.playlistDao.addTrack(playlistId, stableTrackIdForFile('media-store:2'));
      await database.historyDao.record(
        trackId: stableTrackIdForFile('media-store:2'),
        playedAt: DateTime(2026, 12, 24),
        listenedMs: 30000,
      );

      final library = DriftLibraryRepository(
        database: database,
        gateway: FakeGateway([
          ScanEvent.batch(
            items: [scannedAudio(externalId: '1', identityKey: 't1', title: 'A', artist: '甲')],
            processedCount: 1,
          ),
          const ScanEvent.complete(processedCount: 1),
        ]),
      );
      final sources = DriftSourcesRepository(database: database, library: library);

      await sources.reconcile('reconcile-1', 'media-store').last;

      final remaining = await database.libraryDao.loadTracks(const TrackQuery());
      expect(
        remaining.map((track) => track.id),
        containsAll(<String>[
          stableTrackIdForFile('media-store:1'),
          stableTrackIdForFile('media-store:2'),
        ]),
      );
      final t2 = remaining.firstWhere((track) => track.id == stableTrackIdForFile('media-store:2'));
      expect(t2.availability, isNot('available'));
      expect(
        await DriftFavoriteRepository(database)
            .watchFavorite(stableTrackIdForFile('media-store:2'))
            .first,
        isTrue,
      );
      expect(await DriftPlaylistRepository(database).watchItems(playlistId).first, hasLength(1));
      expect(await DriftHistoryRepository(database).watchRecent().first, hasLength(1));
    },
  );

  test('removing a source keeps tracks and user references', () async {
    await seedLibrary();
    await database.favoriteDao.setFavorite(stableTrackIdForFile('media-store:1'), true);
    final library = DriftLibraryRepository(database: database, gateway: FakeGateway(const []));
    final sources = DriftSourcesRepository(database: database, library: library);

    await sources.removeSource('media-store');

    final snapshots = await sources.watchSources().first;
    expect(snapshots.single.status, 'removed');
    final tracks = await database.libraryDao.loadTracks(const TrackQuery());
    expect(tracks, hasLength(3));
    // Removed source and files share one word; revoked is permission-only.
    expect(tracks.map((track) => track.availability), everyElement('removed'));
    expect(await database.favoriteDao.count(), 1);
  });

  test('one offline file makes the source partial, not unavailable', () async {
    await seedLibrary();
    final library = DriftLibraryRepository(database: database, gateway: FakeGateway(const []));
    final sources = DriftSourcesRepository(database: database, library: library);

    await database.libraryDao.markUnseenFilesOffline('media-store', {
      'media-store:1',
      'media-store:2',
    });

    expect((await sources.watchSources().first).single.status, 'partial');
    final tracks = await database.libraryDao.loadTracks(const TrackQuery());
    expect(
      tracks.firstWhere((track) => track.id == stableTrackIdForFile('media-store:1')).availability,
      'available',
    );
    expect(
      tracks.firstWhere((track) => track.id == stableTrackIdForFile('media-store:3')).availability,
      'offline',
    );
  });

  test('all files offline makes the source offline', () async {
    await seedLibrary();
    final library = DriftLibraryRepository(database: database, gateway: FakeGateway(const []));
    final sources = DriftSourcesRepository(database: database, library: library);

    await database.libraryDao.markUnseenFilesOffline('media-store', const {});

    expect((await sources.watchSources().first).single.status, 'offline');
  });

  test('a single-file rescan never washes the whole source status', () async {
    await seedLibrary();
    final library = DriftLibraryRepository(database: database, gateway: FakeGateway(const []));
    final sources = DriftSourcesRepository(database: database, library: library);
    await database.libraryDao.markUnseenFilesOffline('media-store', {'media-store:1'});
    expect((await sources.watchSources().first).single.status, 'partial');

    // Rescanning one available file keeps partial while others are offline...
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '1', identityKey: 't1', title: 'A', artist: '甲'),
    );
    expect((await sources.watchSources().first).single.status, 'partial');

    // ...restoring only some files keeps partial too...
    await database.libraryDao.restoreFilesAvailable(const ['media-store:2']);
    expect((await sources.watchSources().first).single.status, 'partial');
    await database.libraryDao.restoreFilesAvailable(const ['media-store:3']);
    expect((await sources.watchSources().first).single.status, 'online');

    // ...and a single file cannot clear a revoked authorization state.
    await database.libraryDao.setSourceAvailability('media-store', 'revoked');
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '1', identityKey: 't1', title: 'A', artist: '甲'),
    );
    expect((await sources.watchSources().first).single.status, 'revoked');
  });

  test('a successful full reconcile clears revoked and derives partial', () async {
    await seedLibrary();
    await database.libraryDao.setSourceAvailability('media-store', 'revoked');
    final library = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        ScanEvent.batch(
          items: [scannedAudio(externalId: '1', identityKey: 't1', title: 'A', artist: '甲')],
          processedCount: 1,
        ),
        const ScanEvent.complete(processedCount: 1, totalCount: 1),
      ]),
    );
    final sources = DriftSourcesRepository(database: database, library: library);

    await sources.reconcile('reconcile-revoked', 'media-store').last;

    expect((await sources.watchSources().first).single.status, 'partial');
    final tracks = await database.libraryDao.loadTracks(const TrackQuery());
    expect(
      tracks.firstWhere((track) => track.id == stableTrackIdForFile('media-store:1')).availability,
      'available',
    );
    // Files not seen by the full scan are offline, not stuck at revoked.
    expect(
      tracks.firstWhere((track) => track.id == stableTrackIdForFile('media-store:2')).availability,
      'offline',
    );
    expect(
      tracks.firstWhere((track) => track.id == stableTrackIdForFile('media-store:3')).availability,
      'offline',
    );
  });

  test('a fatal reconcile error restores pending files instead of marking them offline', () async {
    await seedLibrary();
    final gateway = FakeGateway(const [])
      ..scanHandler = (_) => Stream.error(StateError('permission lost'));
    final library = DriftLibraryRepository(database: database, gateway: gateway);
    final sources = DriftSourcesRepository(database: database, library: library);

    final progress = await sources.reconcile('reconcile-error', 'media-store').toList();

    expect(progress.last.isComplete, isTrue);
    expect(progress.last.isSuccessful, isFalse);
    final tracks = await database.libraryDao.loadTracks(const TrackQuery());
    expect(tracks.map((track) => track.availability), everyElement('available'));
  });

  test('cancelling reconcile cancels native work and restores availability', () async {
    await seedLibrary();
    final events = StreamController<ScanEvent>();
    final gateway = FakeGateway(const [])..scanHandler = (_) => events.stream;
    final library = DriftLibraryRepository(database: database, gateway: gateway);
    final sources = DriftSourcesRepository(database: database, library: library);
    final subscription = sources.reconcile('reconcile-cancel', 'media-store').listen((_) {});
    await pumpEventQueue();

    await sources.cancelReconcile('reconcile-cancel');
    await events.close();
    await subscription.cancel();
    await pumpEventQueue();

    expect(gateway.cancelCalls, ['reconcile-cancel']);
    final tracks = await database.libraryDao.loadTracks(const TrackQuery());
    expect(tracks.map((track) => track.availability), everyElement('available'));
  });

  test('refreshing SAF imports only that source URI', () async {
    await seedLibrary();
    final safAudio = scannedAudio(
      sourceId: 'saf-source',
      sourceType: SourceType.saf,
      externalId: 'document-1',
      identityKey: 'saf-track',
    );
    final seedGateway = FakeGateway([
      ScanEvent.batch(items: [safAudio], processedCount: 1),
      const ScanEvent.complete(processedCount: 1),
    ]);
    await DriftLibraryRepository(
      database: database,
      gateway: seedGateway,
    ).importSaf('seed-saf', ['content://saf-source']).last;
    final refreshGateway = FakeGateway([
      ScanEvent.batch(items: [safAudio], processedCount: 1),
      const ScanEvent.complete(processedCount: 1),
    ]);
    final library = DriftLibraryRepository(database: database, gateway: refreshGateway);
    final sources = DriftSourcesRepository(database: database, library: library);

    await sources.reconcile('refresh-saf', 'saf-source').last;

    expect(refreshGateway.importSafCalls, [
      ['content://saf-source'],
    ]);
    expect(refreshGateway.scanAllCalls, isEmpty);
    final tracks = await database.libraryDao.loadTracks(const TrackQuery());
    expect(
      tracks.firstWhere((track) => track.id == stableTrackIdForFile('media-store:1')).availability,
      'available',
    );
    expect(
      tracks
          .firstWhere((track) => track.id == stableTrackIdForFile('saf-source:document-1'))
          .availability,
      'available',
    );
  });

  test('scan failures are readable again for the sources page', () async {
    await seedLibrary();
    final library = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        const ScanEvent.failure(
          processedCount: 1,
          failure: ScanFailure(uri: 'content://bad', reason: '无法读取标签'),
        ),
        const ScanEvent.complete(processedCount: 1),
      ]),
    );
    await library.scanAll('request-9').last;
    final sources = DriftSourcesRepository(database: database, library: library);

    final failures = await sources.latestFailures();
    expect(failures.single.reason, '无法读取标签');
    expect(failures.single.uri, 'content://bad');
  });
  test('artist search escapes percent, underscore and backslash LIKE wildcards', () async {
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '10', identityKey: 'ta1', title: 'A', artist: '100%纯'),
    );
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '11', identityKey: 'ta2', title: 'B', artist: '100X纯'),
    );
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '12', identityKey: 'ta3', title: 'C', artist: r'A\B'),
    );
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '13', identityKey: 'ta4', title: 'D', artist: 'AXB'),
    );
    final pct = await browse.watchArtists(search: '%').first;
    expect(pct.map((a) => a.name), ['100%纯']);
    final underscore = await browse.watchArtists(search: '100_纯').first;
    expect(underscore.map((a) => a.name), isEmpty);
    final backslash = await browse.watchArtists(search: r'\').first;
    expect(backslash.map((a) => a.name), [r'A\B']);
  });

  test('a failed SAF file is preserved instead of being finalized as disappeared', () async {
    await database.libraryDao.upsertAudio(
      scannedAudio(
        sourceId: 'saf-source',
        sourceType: SourceType.saf,
        externalId: 'document-1',
        identityKey: 'saf-track',
      ),
    );
    final library = DriftLibraryRepository(
      database: database,
      gateway: FakeGateway([
        const ScanEvent.failure(
          processedCount: 1,
          failure: ScanFailure(
            uri: 'content://saf-source/document-1',
            reason: '无法读取文件',
            fileId: 'saf-source:document-1',
          ),
        ),
        const ScanEvent.complete(processedCount: 1),
      ]),
    );
    final sources = DriftSourcesRepository(database: database, library: library);
    await sources.reconcile('saf-failure', 'saf-source').last;
    expect(
      (await database.libraryDao.findTrackById(stableTrackIdForFile('saf-source:document-1')))!
          .availability,
      'available',
    );
  });
}
