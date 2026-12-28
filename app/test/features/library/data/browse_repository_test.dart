import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/collections/data/history_repository.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/library/data/browse_repository.dart';
import 'package:minusic/features/library/data/classification_service.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/library_platform_gateway.dart';
import 'package:minusic/features/library/data/preset_genres.dart';
import 'package:minusic/features/library/data/sources_repository.dart';
import 'package:minusic/features/library/data/library_repository.dart';

import '../fixtures.dart';
import '../data/library_repository_test.dart' show FakeGateway;

void main() {
  late AppDatabase database;
  late DriftClassificationService classification;
  late DriftBrowseRepository browse;

  setUp(() async {
    database = AppDatabase.forTest(NativeDatabase.memory());
    classification = DriftClassificationService(database);
    browse = DriftBrowseRepository(database);
  });

  tearDown(() async => database.close());

  Future<void> seedLibrary() async {
    await database.libraryDao.upsertAudio(
      scannedAudio(
        externalId: '1',
        identityKey: 't1',
        title: 'A',
        artist: '甲',
        genres: ['Classical', 'Jazz'],
      ),
    );
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '2', identityKey: 't2', title: 'B', artist: '乙', genres: ['Jazz']),
    );
    await database.libraryDao.upsertAudio(
      scannedAudio(
        externalId: '3',
        identityKey: 't3',
        title: 'C',
        artist: '乙',
        genres: ['Trip Hop'],
      ),
    );
  }

  test('raw tags map onto presets by the alias table while originals survive', () async {
    await seedLibrary();
    final detail = await browse.findTrackDetail(stableTrackIdForFile('media-store:1'));
    expect(detail, isNotNull);
    expect(detail!.effectiveGenreIds, containsAll(<String>['preset:古典', 'preset:爵士']));
    expect(detail.rawGenreTags, unorderedEquals(['Classical', 'Jazz']));
    expect(detail.hasManualOverride, isFalse);
  });

  test('an unmapped tag is neither a preset nor classified by guesswork', () async {
    await seedLibrary();
    final detail = await browse.findTrackDetail(stableTrackIdForFile('media-store:3'));
    expect(detail!.effectiveGenreIds, [tagGenreId('Trip Hop')]);
    final genres = await classification.watchGenres().first;
    expect(genres.map((genre) => genre.id), isNot(contains(tagGenreId('Trip Hop'))));
  });

  test('genre counts are per distinct track and a multi-genre track counts in each', () async {
    await seedLibrary();
    final genres = await classification.watchGenres().first;
    GenreSummary byId(String id) => genres.firstWhere((genre) => genre.id == id);
    expect(byId('preset:古典').trackCount, 1);
    expect(byId('preset:爵士').trackCount, 2);
    expect(byId('preset:流行').trackCount, 0);
    expect(byId(unclassifiedGenreId).trackCount, 1);
  });

  test('tag genres group raw tags, count multi-tag tracks in each, untagged last', () async {
    await seedLibrary();
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '4', identityKey: 't4', title: 'D', artist: '丙', genres: const []),
    );
    final tagGenres = await browse.watchTagGenres().first;
    TagGenreSummary byId(String id) => tagGenres.firstWhere((genre) => genre.id == id);
    expect(tagGenres.map((genre) => genre.id), [
      'raw:Classical',
      'raw:Jazz',
      'raw:Trip Hop',
      untaggedGenreId,
    ]);
    expect(byId('raw:Classical').name, 'Classical');
    expect(byId('raw:Classical').rawTag, 'Classical');
    expect(byId('raw:Classical').trackCount, 1);
    expect(byId('raw:Jazz').trackCount, 2);
    expect(byId('raw:Trip Hop').name, 'Trip Hop');
    expect(byId('raw:Trip Hop').rawTag, 'Trip Hop');
    expect(tagGenres.last.id, untaggedGenreId);
    expect(tagGenres.last.isUntagged, isTrue);
    expect(tagGenres.last.name, '');
    expect(tagGenres.last.rawTag, isNull);
    expect(tagGenres.last.trackCount, 1);

    // Raw-tag detail ignores manual classification overrides.
    await classification.saveGenreOverrides(stableTrackIdForFile('media-store:2'), {'preset:电子'});
    final jazzTracks = await database.libraryDao.loadTracks(
      const TrackQuery(tagGenreRawTag: 'Jazz'),
    );
    expect(jazzTracks.map((track) => track.id), [
      stableTrackIdForFile('media-store:1'),
      stableTrackIdForFile('media-store:2'),
    ]);
    final untagged = await database.libraryDao.loadTracks(const TrackQuery(untaggedOnly: true));
    expect(untagged.map((track) => track.id), [stableTrackIdForFile('media-store:4')]);
  });

  test('raw tag buckets stay separate from preset mapping and keep artwork slots', () async {
    await seedLibrary();
    for (final entry in [
      ('5', 't5', 'E', 'pop', 'shared.jpg'),
      ('6', 't6', 'F', 'pop music', 'shared.jpg'),
      ('7', 't7', 'S1', 'Slot Rock', null),
      ('8', 't8', 'S2', 'Slot Rock', 'dup.jpg'),
      ('9', 't9', 'S3', 'Slot Rock', null),
      ('10', 't10', 'S4', 'Slot Rock', 'dup.jpg'),
      ('11', 't11', 'S5', 'Slot Rock', 'fifth.jpg'),
    ]) {
      await database.libraryDao.upsertAudio(
        scannedAudio(
          externalId: entry.$1,
          identityKey: entry.$2,
          title: entry.$3,
          artist: '丙',
          genres: [entry.$4],
        ),
      );
      await (database.update(database.tracks)
            ..where((row) => row.id.equals(stableTrackIdForFile('media-store:${entry.$1}'))))
          .write(TracksCompanion(artworkRef: Value(entry.$5)));
    }

    final tagGenres = await browse.watchTagGenres().first;
    TagGenreSummary byId(String id) => tagGenres.firstWhere((genre) => genre.id == id);
    // Both raw tags map to preset:流行 but remain separate raw-tag buckets.
    expect(
      (await browse.findTrackDetail(stableTrackIdForFile('media-store:5')))!.effectiveGenreIds,
      contains('preset:流行'),
    );
    expect(
      (await browse.findTrackDetail(stableTrackIdForFile('media-store:6')))!.effectiveGenreIds,
      contains('preset:流行'),
    );
    expect(byId('raw:pop').name, 'pop');
    expect(byId('raw:pop').rawTag, 'pop');
    expect(byId('raw:pop').trackCount, 1);
    expect(byId('raw:pop music').name, 'pop music');
    expect(byId('raw:pop music').rawTag, 'pop music');
    expect(byId('raw:pop music').trackCount, 1);
    expect(tagGenres.map((genre) => genre.id), isNot(contains('preset:流行')));
    expect(tagGenres.map((genre) => genre.id), isNot(contains('流行')));

    // First 4 distinct track slots by title order S1..S5: null slots are kept
    // in place and duplicate artwork paths are not deduplicated.
    final slotGenre = byId('raw:Slot Rock');
    expect(slotGenre.trackCount, 5);
    expect(slotGenre.representativeTitles, ['S1', 'S2']);
    expect(slotGenre.artworkRefs, [null, 'dup.jpg', null, 'dup.jpg']);
  });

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

  test('filtering by genre returns tracks in any selected category', () async {
    await seedLibrary();
    final tracks = await database.libraryDao.loadTracks(
      TrackQuery(genreIds: ['preset:古典', 'preset:民谣']),
    );
    expect(tracks.map((track) => track.id), [stableTrackIdForFile('media-store:1')]);
  });

  test('the unclassified view also holds explicitly unclassified tracks', () async {
    await seedLibrary();
    await classification.saveGenreOverrides(stableTrackIdForFile('media-store:2'), {
      unclassifiedGenreId,
    });
    final unclassified = await database.libraryDao.loadTracks(
      const TrackQuery(unclassifiedOnly: true),
    );
    expect(
      unclassified.map((track) => track.id),
      containsAll(<String>[
        stableTrackIdForFile('media-store:2'),
        stableTrackIdForFile('media-store:3'),
      ]),
    );
    expect(
      unclassified.map((track) => track.id),
      isNot(contains(stableTrackIdForFile('media-store:1'))),
    );
  });

  test('manual classification overrides tags and keeps them for a later reset', () async {
    await seedLibrary();
    final result = await classification.saveGenreOverrides(stableTrackIdForFile('media-store:1'), {
      'preset:电子',
      'preset:流行',
    });
    expect(result.changed, isTrue);
    expect(await classification.effectiveGenreIds(stableTrackIdForFile('media-store:1')), {
      'preset:电子',
      'preset:流行',
    });

    final tagRows = await (database.select(
      database.trackGenres,
    )..where((row) => row.trackId.equals(stableTrackIdForFile('media-store:1')))).get();
    expect(tagRows, hasLength(2));
  });

  test('confirming the automatic selection persists it as manual overrides', () async {
    await seedLibrary();
    final result = await classification.saveGenreOverrides(stableTrackIdForFile('media-store:1'), {
      'preset:古典',
      'preset:爵士',
    });
    expect(result.changed, isTrue);
    final overrides = await database.select(database.genreOverrides).get();
    expect(overrides.map((row) => row.genreId), unorderedEquals(['preset:古典', 'preset:爵士']));

    // A later rescan with different tags must not reclassify the confirmed track.
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '1', identityKey: 't1', title: 'A', artist: '甲', genres: ['Pop']),
    );
    expect(await classification.effectiveGenreIds(stableTrackIdForFile('media-store:1')), {
      'preset:古典',
      'preset:爵士',
    });

    // Re-saving the identical manual selection is the only no-write case.
    final again = await classification.saveGenreOverrides(stableTrackIdForFile('media-store:1'), {
      'preset:古典',
      'preset:爵士',
    });
    expect(again.changed, isFalse);
  });

  test('unclassified is mutually exclusive with preset categories', () async {
    await seedLibrary();
    await classification.saveGenreOverrides(stableTrackIdForFile('media-store:1'), {
      unclassifiedGenreId,
      'preset:电子',
    });
    final overrides = await (database.select(
      database.genreOverrides,
    )..where((row) => row.trackId.equals(stableTrackIdForFile('media-store:1')))).get();
    expect(overrides.map((row) => row.genreId), ['preset:电子']);
    expect(await classification.effectiveGenreIds(stableTrackIdForFile('media-store:1')), {
      'preset:电子',
    });

    // Legacy/restored rows holding both must not leak the explicitly
    // classified track into the unclassified view or its count.
    await database
        .into(database.genreOverrides)
        .insert(
          GenreOverridesCompanion.insert(
            trackId: stableTrackIdForFile('media-store:1'),
            genreId: unclassifiedGenreId,
            createdAt: 1,
          ),
        );
    expect(await classification.effectiveGenreIds(stableTrackIdForFile('media-store:1')), {
      'preset:电子',
    });
    final unclassified = await database.libraryDao.loadTracks(
      const TrackQuery(unclassifiedOnly: true),
    );
    expect(
      unclassified.map((track) => track.id),
      isNot(contains(stableTrackIdForFile('media-store:1'))),
    );
    final genres = await classification.watchGenres().first;
    expect(
      genres.firstWhere((genre) => genre.id == unclassifiedGenreId).trackCount,
      unclassified.length,
    );
  });

  test('clearing every override returns the track to automatic mapping', () async {
    await seedLibrary();
    await classification.saveGenreOverrides(stableTrackIdForFile('media-store:1'), {'preset:电子'});
    final cleared = await classification.saveGenreOverrides(
      stableTrackIdForFile('media-store:1'),
      const <String>{},
    );
    expect(cleared.changed, isTrue);
    expect(await classification.effectiveGenreIds(stableTrackIdForFile('media-store:1')), {
      'preset:古典',
      'preset:爵士',
    });
  });

  test('undoing an automatic classification follows later tag changes', () async {
    await seedLibrary();
    final before = await browse.findTrackDetail(stableTrackIdForFile('media-store:1'));
    expect(before!.hasManualOverride, isFalse);
    expect(before.manualGenreIds, isEmpty);

    await classification.saveGenreOverrides(stableTrackIdForFile('media-store:1'), {'preset:电子'});
    expect((await browse.findTrackDetail(stableTrackIdForFile('media-store:1')))!.manualGenreIds, [
      'preset:电子',
    ]);
    await classification.saveGenreOverrides(
      stableTrackIdForFile('media-store:1'),
      before.manualGenreIds.toSet(),
    );
    await database.libraryDao.upsertAudio(
      scannedAudio(externalId: '1', identityKey: 't1', title: 'A', artist: '甲', genres: ['Pop']),
    );

    expect(await classification.effectiveGenreIds(stableTrackIdForFile('media-store:1')), {
      'preset:流行',
    });
  });

  test('manual classification never stores an invisible raw tag genre', () async {
    await seedLibrary();
    await classification.saveGenreOverrides(stableTrackIdForFile('media-store:3'), {
      tagGenreId('Trip Hop'),
      'preset:电子',
    });

    final overrides = await (database.select(
      database.genreOverrides,
    )..where((row) => row.trackId.equals(stableTrackIdForFile('media-store:3')))).get();
    expect(overrides.map((row) => row.genreId), ['preset:电子']);
    expect(await database.libraryDao.rawGenreTags(stableTrackIdForFile('media-store:3')), [
      'Trip Hop',
    ]);
  });

  test('artists list reports distinct track counts and puts unknown last', () async {
    await seedLibrary();
    await database.libraryDao.upsertAudio(
      scannedAudio(
        externalId: '4',
        identityKey: 't4',
        title: 'D',
        artist: '未知歌手',
        genres: const [],
      ),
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
            items: [
              scannedAudio(
                externalId: '1',
                identityKey: 't1',
                title: 'A',
                artist: '甲',
                genres: ['Classical', 'Jazz'],
              ),
            ],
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
