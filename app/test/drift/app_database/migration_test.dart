// dart format width=80
// ignore_for_file: unused_local_variable, unused_import
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';

import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;
import 'generated/schema_v5.dart' as v5;
import 'generated/schema_v6.dart' as v6;
import 'generated/schema_v7.dart' as v7;
import 'generated/schema_v8.dart' as v8;
import 'generated/schema_v9.dart' as v9;
import 'generated/schema_v10.dart' as v10;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = AppDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  test('migration from v1 to v2 does not corrupt data', () async {
    final oldSettingsEntriesData = <v1.SettingsEntriesData>[
      const v1.SettingsEntriesData(
        key: 'audio_permission_requested',
        value: 'true',
        schemaVersion: 1,
      ),
    ];
    final expectedNewSettingsEntriesData = <v2.SettingsEntriesData>[
      const v2.SettingsEntriesData(
        key: 'audio_permission_requested',
        value: 'true',
        schemaVersion: 1,
      ),
    ];

    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.settingsEntries, oldSettingsEntriesData);
      },
      validateItems: (newDb) async {
        expect(
          expectedNewSettingsEntriesData,
          await newDb.select(newDb.settingsEntries).get(),
        );
      },
    );
  });

  test(
    'migration from v3 to v4 retains settings and adds playback snapshot',
    () async {
      final oldSettings = <v3.SettingsEntriesData>[
        const v3.SettingsEntriesData(
          key: 'audio_permission_requested',
          value: 'true',
          schemaVersion: 1,
        ),
      ];
      final expectedSettings = <v4.SettingsEntriesData>[
        const v4.SettingsEntriesData(
          key: 'audio_permission_requested',
          value: 'true',
          schemaVersion: 1,
        ),
      ];

      await verifier.testWithDataIntegrity(
        oldVersion: 3,
        newVersion: 4,
        createOld: v3.DatabaseAtV3.new,
        createNew: v4.DatabaseAtV4.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) {
          batch.insertAll(oldDb.settingsEntries, oldSettings);
        },
        validateItems: (newDb) async {
          expect(
            expectedSettings,
            await newDb.select(newDb.settingsEntries).get(),
          );
          expect(await newDb.select(newDb.playbackSnapshot).get(), isEmpty);
        },
      );
    },
  );

  test('migration from v4 to v5 retains settings and adds favorites', () async {
    final oldSettings = <v4.SettingsEntriesData>[
      const v4.SettingsEntriesData(
        key: 'audio_permission_requested',
        value: 'true',
        schemaVersion: 1,
      ),
    ];
    final expectedSettings = <v5.SettingsEntriesData>[
      const v5.SettingsEntriesData(
        key: 'audio_permission_requested',
        value: 'true',
        schemaVersion: 1,
      ),
    ];

    await verifier.testWithDataIntegrity(
      oldVersion: 4,
      newVersion: 5,
      createOld: v4.DatabaseAtV4.new,
      createNew: v5.DatabaseAtV5.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.settingsEntries, oldSettings);
      },
      validateItems: (newDb) async {
        expect(
          expectedSettings,
          await newDb.select(newDb.settingsEntries).get(),
        );
        expect(await newDb.select(newDb.favorites).get(), isEmpty);
      },
    );
  });

  test('migration from v5 to v6 retains settings and favorites', () async {
    await verifier.testWithDataIntegrity(
      oldVersion: 5,
      newVersion: 6,
      createOld: v5.DatabaseAtV5.new,
      createNew: v6.DatabaseAtV6.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.settingsEntries, [
          const v5.SettingsEntriesData(
            key: 'audio_permission_requested',
            value: 'true',
            schemaVersion: 1,
          ),
        ]);
        batch.insertAll(oldDb.sources, [
          const v5.SourcesData(
            id: 'media-store',
            type: 'mediaStore',
            uri: 'content://media',
            displayName: 'Device',
            lastSeenAt: 1,
            status: 'online',
          ),
        ]);
        batch.insertAll(oldDb.audioFiles, [
          const v5.AudioFilesData(
            id: 'file-1',
            sourceId: 'media-store',
            externalId: '1',
            uri: 'content://audio/1',
            relativePath: '1.mp3',
            identityKey: 'track-1',
            availability: 'available',
          ),
        ]);
        batch.insertAll(oldDb.artists, [
          const v5.ArtistsData(
            id: 'artist-1',
            name: 'Artist',
            normalizedName: 'artist',
          ),
        ]);
        batch.insertAll(oldDb.tracks, [
          const v5.TracksData(
            id: 'track-1',
            identityKey: 'track-1',
            primaryFileId: 'file-1',
            title: 'Song',
            artistId: 'artist-1',
            titleSource: 'embedded',
            artistSource: 'embedded',
          ),
        ]);
        batch.insertAll(oldDb.favorites, [
          const v5.FavoritesData(trackId: 'track-1', addedAt: 10),
        ]);
      },
      validateItems: (newDb) async {
        expect(
          (await newDb.select(newDb.settingsEntries).get()).single.value,
          'true',
        );
        expect(
          (await newDb.select(newDb.favorites).get()).single.trackId,
          'track-1',
        );
        expect(await newDb.select(newDb.playlists).get(), isEmpty);
        expect(await newDb.select(newDb.playlistItems).get(), isEmpty);
      },
    );
  });

  test('migration from v6 to v7 keeps collections (genre presets no longer seeded)', () async {
    await verifier.testWithDataIntegrity(
      oldVersion: 6,
      newVersion: 7,
      createOld: v6.DatabaseAtV6.new,
      createNew: v7.DatabaseAtV7.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.settingsEntries, [
          const v6.SettingsEntriesData(
            key: 'audio_permission_requested',
            value: 'true',
            schemaVersion: 1,
          ),
        ]);
        batch.insertAll(oldDb.sources, [
          const v6.SourcesData(
            id: 'media-store',
            type: 'mediaStore',
            uri: 'content://media',
            displayName: 'Device',
            lastSeenAt: 1,
            status: 'online',
          ),
        ]);
        batch.insertAll(oldDb.audioFiles, [
          const v6.AudioFilesData(
            id: 'file-1',
            sourceId: 'media-store',
            externalId: '1',
            uri: 'content://audio/1',
            relativePath: '1.mp3',
            identityKey: 'track-1',
            availability: 'available',
          ),
        ]);
        batch.insertAll(oldDb.artists, [
          const v6.ArtistsData(
            id: 'artist-1',
            name: 'Artist',
            normalizedName: 'artist',
          ),
        ]);
        batch.insertAll(oldDb.tracks, [
          const v6.TracksData(
            id: 'track-1',
            identityKey: 'track-1',
            primaryFileId: 'file-1',
            title: 'Song',
            artistId: 'artist-1',
            titleSource: 'embedded',
            artistSource: 'embedded',
          ),
        ]);
        batch.insertAll(oldDb.favorites, [
          const v6.FavoritesData(trackId: 'track-1', addedAt: 10),
        ]);
        batch.insertAll(oldDb.playlists, [
          const v6.PlaylistsData(
            id: 'playlist-1',
            name: '通勤',
            createdAt: 1,
            updatedAt: 1,
          ),
        ]);
        batch.insertAll(oldDb.playlistItems, [
          const v6.PlaylistItemsData(
            itemId: 'item-1',
            playlistId: 'playlist-1',
            trackId: 'track-1',
            position: 0,
          ),
          const v6.PlaylistItemsData(
            itemId: 'item-2',
            playlistId: 'playlist-1',
            trackId: 'track-1',
            position: 1,
          ),
        ]);
      },
      validateItems: (newDb) async {
        expect(
          (await newDb.select(newDb.settingsEntries).get()).single.value,
          'true',
        );
        expect(
          (await newDb.select(newDb.favorites).get()).single.trackId,
          'track-1',
        );
        expect((await newDb.select(newDb.playlists).get()).single.name, '通勤');
        final items = await newDb.select(newDb.playlistItems).get();
        expect(
          items.map((item) => item.itemId),
          containsAll(<String>['item-1', 'item-2']),
        );
        expect(await newDb.select(newDb.playHistory).get(), isEmpty);
        expect(await newDb.select(newDb.genreOverrides).get(), isEmpty);
        // v1.13 removed categories/genres: the historical tables are
        // still created by this step (dropped again at v10) but preset
        // seeding no longer runs.
        expect(await newDb.select(newDb.genres).get(), isEmpty);
        expect(await newDb.select(newDb.genreAliases).get(), isEmpty);
      },
    );
  });

  test('migration from v7 to v9 preserves tracks and initializes metadata edit columns', () async {
    await verifier.testWithDataIntegrity(
      oldVersion: 7,
      newVersion: 9,
      createOld: v7.DatabaseAtV7.new,
      createNew: v9.DatabaseAtV9.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.sources, [
          const v7.SourcesData(
            id: 'media-store',
            type: 'mediaStore',
            uri: 'content://media',
            displayName: 'Device',
            lastSeenAt: 1,
            status: 'online',
          ),
        ]);
        batch.insertAll(oldDb.audioFiles, [
          const v7.AudioFilesData(
            id: 'file-1',
            sourceId: 'media-store',
            externalId: '1',
            uri: 'content://audio/1',
            relativePath: '1.mp3',
            identityKey: 'track-1',
            availability: 'available',
          ),
        ]);
        batch.insertAll(oldDb.tracks, [
          const v7.TracksData(
            id: 'track-1',
            identityKey: 'track-1',
            primaryFileId: 'file-1',
            title: '旧标题',
            albumName: '旧专辑',
            titleSource: 'embedded',
            artistSource: 'embedded',
          ),
        ]);
      },
      validateItems: (newDb) async {
        final row = (await newDb.select(newDb.tracks).get()).single;
        expect(row.title, '旧标题');
        expect(row.albumName, '旧专辑');
        expect(row.albumSource, 'embedded');
        expect(row.lyricsText, equals(null));
        expect(row.lyricsSource, equals(null));
        expect(row.lyricsFileName, equals(null));
      },
    );
  });

  test(
    'migration from v8 to v9 merges split artists and split tracks',
    () async {
      await verifier.testWithDataIntegrity(
        oldVersion: 8,
        newVersion: 9,
        createOld: v8.DatabaseAtV8.new,
        createNew: v9.DatabaseAtV9.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) {
          batch.insertAll(oldDb.sources, [
            const v8.SourcesData(
              id: 'media-store',
              type: 'mediaStore',
              uri: 'content://media',
              displayName: 'Device',
              lastSeenAt: 1,
              status: 'online',
            ),
          ]);
          // File 1 was tag-edited externally: its current identity is the
          // new hash, shared by the fresh duplicate track.
          batch.insertAll(oldDb.audioFiles, [
            const v8.AudioFilesData(
              id: 'media-store:1',
              sourceId: 'media-store',
              externalId: '1',
              uri: 'content://audio/1',
              relativePath: '1.mp3',
              identityKey: 'content-sha256:new',
              availability: 'available',
            ),
            const v8.AudioFilesData(
              id: 'media-store:2',
              sourceId: 'media-store',
              externalId: '2',
              uri: 'content://audio/2',
              relativePath: '2.mp3',
              identityKey: 'content-sha256:two',
              availability: 'available',
            ),
            const v8.AudioFilesData(
              id: 'media-store:3',
              sourceId: 'media-store',
              externalId: '3',
              uri: 'content://audio/3',
              relativePath: '3.mp3',
              identityKey: 'content-sha256:three',
              availability: 'available',
            ),
          ]);
          // One singer split into per-song artist rows by the hash bug,
          // plus a manual unknown artist pinned by the editor trap.
          batch.insertAll(oldDb.artists, [
            const v8.ArtistsData(
              id: 'metadata-artist:content-sha256:old',
              name: '林一',
              normalizedName: '林一',
            ),
            const v8.ArtistsData(
              id: 'metadata-artist:content-sha256:new',
              name: '林一',
              normalizedName: '林一',
            ),
            const v8.ArtistsData(
              id: 'metadata-artist:content-sha256:two',
              name: '林一',
              normalizedName: '林一',
            ),
            const v8.ArtistsData(
              id: 'manual-artist:未知歌手',
              name: '未知歌手',
              normalizedName: '未知歌手',
            ),
          ]);
          batch.insertAll(oldDb.tracks, [
            // Old track: holds every user reference and the manual edits.
            const v8.TracksData(
              id: 'content-sha256:old',
              identityKey: 'content-sha256:old',
              primaryFileId: 'media-store:1',
              title: '手动标题',
              artistId: 'metadata-artist:content-sha256:old',
              albumName: '旧专辑',
              titleSource: 'manual',
              artistSource: 'embedded',
              albumSource: 'embedded',
              lyricsText: '[00:01.00]歌词',
              lyricsSource: 'paste',
            ),
            // Fresh duplicate created by the rescan after the tag edit.
            const v8.TracksData(
              id: 'content-sha256:new',
              identityKey: 'content-sha256:new',
              primaryFileId: 'media-store:1',
              title: '新标签标题',
              artistId: 'metadata-artist:content-sha256:new',
              albumName: '新专辑',
              titleSource: 'embedded',
              artistSource: 'embedded',
              albumSource: 'embedded',
            ),
            const v8.TracksData(
              id: 'content-sha256:two',
              identityKey: 'content-sha256:two',
              primaryFileId: 'media-store:2',
              title: '第二首',
              artistId: 'metadata-artist:content-sha256:two',
              titleSource: 'embedded',
              artistSource: 'embedded',
              albumSource: 'embedded',
            ),
            const v8.TracksData(
              id: 'content-sha256:three',
              identityKey: 'content-sha256:three',
              primaryFileId: 'media-store:3',
              title: '第三首',
              artistId: 'manual-artist:未知歌手',
              titleSource: 'embedded',
              artistSource: 'manual',
              albumSource: 'embedded',
            ),
          ]);
          batch.insertAll(oldDb.genres, [
            const v8.GenresData(
              id: 'preset:流行',
              name: '流行',
              isPreset: 1,
              sortOrder: 1,
            ),
          ]);
          batch.insertAll(oldDb.favorites, [
            const v8.FavoritesData(trackId: 'content-sha256:old', addedAt: 10),
          ]);
          batch.insertAll(oldDb.playlists, [
            const v8.PlaylistsData(
              id: 'playlist-1',
              name: '通勤',
              createdAt: 1,
              updatedAt: 1,
            ),
          ]);
          batch.insertAll(oldDb.playlistItems, [
            const v8.PlaylistItemsData(
              itemId: 'item-1',
              playlistId: 'playlist-1',
              trackId: 'content-sha256:old',
              position: 0,
            ),
            const v8.PlaylistItemsData(
              itemId: 'item-2',
              playlistId: 'playlist-1',
              trackId: 'content-sha256:new',
              position: 1,
            ),
          ]);
          batch.insertAll(oldDb.genreOverrides, [
            const v8.GenreOverridesData(
              trackId: 'content-sha256:old',
              genreId: 'preset:流行',
              createdAt: 5,
            ),
          ]);
          batch.insertAll(oldDb.playHistory, [
            const v8.PlayHistoryData(
              id: 1,
              trackId: 'content-sha256:old',
              playedAt: 100,
              listenedMs: 40000,
            ),
          ]);
          batch.insertAll(oldDb.playbackSnapshot, [
            const v8.PlaybackSnapshotData(
              id: 1,
              currentTrackId: 'content-sha256:new',
              positionMs: 0,
              queueJson: '{"source":[{"entryId":"e1","track":{"id":"content-sha256:new"}}]}',
              mode: 'sequence',
              queueVersion: 1,
              updatedAt: 1,
            ),
          ]);
        },
        validateItems: (newDb) async {
          final tracks = await newDb.select(newDb.tracks).get();
          // Split pair merged; the other two songs remain.
          expect(tracks, hasLength(3));
          final survivor = tracks.singleWhere(
            (track) => track.id == 'content-sha256:old',
          );
          expect(survivor.identityKey, 'content-sha256:new');
          expect(survivor.title, '手动标题');
          expect(survivor.lyricsText, '[00:01.00]歌词');
          expect(survivor.artistId, 'metadata-artist:林一');
          expect(survivor.scannedArtistName, '林一');

          final artists = await newDb.select(newDb.artists).get();
          expect(artists.map((artist) => artist.id).toSet(), {
            'metadata-artist:林一',
            'metadata-artist:未知歌手',
          });
          final second = tracks.singleWhere(
            (track) => track.id == 'content-sha256:two',
          );
          expect(second.artistId, 'metadata-artist:林一');
          // Manual unknown artist unpinned back to embedded.
          final third = tracks.singleWhere(
            (track) => track.id == 'content-sha256:three',
          );
          expect(third.artistId, 'metadata-artist:未知歌手');
          expect(third.artistSource, 'embedded');

          expect(
            (await newDb.select(newDb.favorites).get()).single.trackId,
            'content-sha256:old',
          );
          final items = await newDb.select(newDb.playlistItems).get();
          expect(items.map((item) => item.trackId).toSet(), {
            'content-sha256:old',
          });
          expect(items, hasLength(2));
          expect(
            (await newDb.select(newDb.genreOverrides).get()).single.trackId,
            'content-sha256:old',
          );
          expect(
            (await newDb.select(newDb.playHistory).get()).single.trackId,
            'content-sha256:old',
          );
          final snapshot =
              (await newDb.select(newDb.playbackSnapshot).get()).single;
          expect(snapshot.currentTrackId, 'content-sha256:old');
          expect(snapshot.queueJson, contains('"id":"content-sha256:old"'));
          final files = await newDb.select(newDb.audioFiles).get();
          expect(
            files.singleWhere((file) => file.id == 'media-store:1').trackId,
            'content-sha256:old',
          );
          expect(
            files.singleWhere((file) => file.id == 'media-store:2').trackId,
            'content-sha256:two',
          );
        },
      );
    },
  );

  // v1.13: category/genre tables are dropped; favorites, playlists,
  // history, lyrics and manual metadata survive untouched.
  test('migration from v9 to v10 drops genre tables and keeps user data', () async {
    await verifier.testWithDataIntegrity(
      oldVersion: 9,
      newVersion: 10,
      createOld: v9.DatabaseAtV9.new,
      createNew: v10.DatabaseAtV10.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.sources, [
          const v9.SourcesData(
            id: 'media-store',
            type: 'mediaStore',
            uri: 'content://media',
            displayName: 'Device',
            lastSeenAt: 1,
            status: 'online',
          ),
        ]);
        batch.insertAll(oldDb.audioFiles, [
          const v9.AudioFilesData(
            id: 'media-store:1',
            sourceId: 'media-store',
            externalId: '1',
            uri: 'content://audio/1',
            relativePath: '1.mp3',
            identityKey: 'content-sha256:one',
            availability: 'available',
            trackId: 'track-1',
          ),
        ]);
        batch.insertAll(oldDb.artists, [
          const v9.ArtistsData(
            id: 'artist-1',
            name: '林一',
            normalizedName: '林一',
          ),
        ]);
        batch.insertAll(oldDb.tracks, [
          const v9.TracksData(
            id: 'track-1',
            identityKey: 'content-sha256:one',
            primaryFileId: 'media-store:1',
            title: '手动标题',
            artistId: 'artist-1',
            albumName: '手动专辑',
            titleSource: 'manual',
            artistSource: 'embedded',
            albumSource: 'manual',
            lyricsText: '[00:01.00]歌词',
            lyricsSource: 'paste',
            scannedTitle: '夜航',
            scannedArtistName: '林一',
            scannedAlbumName: '测试专辑',
          ),
        ]);
        batch.insertAll(oldDb.genres, [
          const v9.GenresData(
            id: 'preset:流行',
            name: '流行',
            isPreset: 1,
            sortOrder: 1,
          ),
          const v9.GenresData(
            id: 'unclassified',
            name: '未分类',
            isPreset: 1,
            sortOrder: 99,
          ),
        ]);
        batch.insertAll(oldDb.trackGenres, [
          const v9.TrackGenresData(
            trackId: 'track-1',
            genreId: 'preset:流行',
            origin: 'tag',
            rawTagValue: 'Pop',
          ),
        ]);
        batch.insertAll(oldDb.trackGenreTags, [
          const v9.TrackGenreTagsData(
            id: 1,
            trackId: 'track-1',
            genreId: 'preset:流行',
            rawTagValue: 'Pop',
            position: 0,
          ),
        ]);
        batch.insertAll(oldDb.genreOverrides, [
          const v9.GenreOverridesData(
            trackId: 'track-1',
            genreId: 'preset:流行',
            createdAt: 5,
          ),
        ]);
        batch.insertAll(oldDb.genreAliases, [
          const v9.GenreAliasesData(alias: 'pop', genreId: 'preset:流行'),
        ]);
        batch.insertAll(oldDb.favorites, [
          const v9.FavoritesData(trackId: 'track-1', addedAt: 10),
        ]);
        batch.insertAll(oldDb.playlists, [
          const v9.PlaylistsData(
            id: 'playlist-1',
            name: '通勤',
            createdAt: 1,
            updatedAt: 1,
          ),
        ]);
        batch.insertAll(oldDb.playlistItems, [
          const v9.PlaylistItemsData(
            itemId: 'item-1',
            playlistId: 'playlist-1',
            trackId: 'track-1',
            position: 0,
          ),
        ]);
        batch.insertAll(oldDb.playHistory, [
          const v9.PlayHistoryData(
            id: 1,
            trackId: 'track-1',
            playedAt: 100,
            listenedMs: 40000,
          ),
        ]);
      },
      validateItems: (newDb) async {
        final tables = await newDb
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'table' AND name IN "
              "('genres', 'track_genres', 'track_genre_tags', 'genre_overrides', 'genre_aliases')",
            )
            .get();
        expect(tables, isEmpty);
        final track = (await newDb.select(newDb.tracks).get()).single;
        expect(track.title, '手动标题');
        expect(track.titleSource, 'manual');
        expect(track.albumName, '手动专辑');
        expect(track.lyricsText, '[00:01.00]歌词');
        expect(track.scannedTitle, '夜航');
        expect(
          (await newDb.select(newDb.favorites).get()).single.trackId,
          'track-1',
        );
        expect((await newDb.select(newDb.playlists).get()).single.name, '通勤');
        expect(
          (await newDb.select(newDb.playlistItems).get()).single.trackId,
          'track-1',
        );
        expect(
          (await newDb.select(newDb.playHistory).get()).single.trackId,
          'track-1',
        );
        // Regression (A5): rebuilding tracks must not lose its indexes;
        // the identity index replaces the old UNIQUE lookup.
        final indexes = await newDb
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'index' "
              "AND tbl_name = 'tracks'",
            )
            .get();
        expect(
          indexes.map((row) => row.read<String>('name')),
          containsAll(<String>[
            'idx_tracks_primary_file',
            'idx_tracks_artist',
            'idx_tracks_identity',
          ]),
        );
        // Duplicate content copies may now coexist (identity not unique).
        await newDb
            .into(newDb.tracks)
            .insert(
              v10.TracksCompanion.insert(
                id: 'track-2',
                identityKey: 'content-sha256:one',
                primaryFileId: 'media-store:1',
                title: '副本',
              ),
            );
        expect(await newDb.select(newDb.tracks).get(), hasLength(2));
      },
    );
  });

  // Regression (A1): two copies of the same content. Copy B's file was
  // tag-edited so its current identity equals copy A's track identity;
  // the v8 -> v9 link backfill must follow each file's primary-file
  // claimant, not the shared identity, or B's file cross-links to A.
  test('migration from v8 to v9 backfills duplicate-copy links by primary claimant', () async {
    await verifier.testWithDataIntegrity(
      oldVersion: 8,
      newVersion: 9,
      createOld: v8.DatabaseAtV8.new,
      createNew: v9.DatabaseAtV9.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.sources, [
          const v8.SourcesData(
            id: 'media-store',
            type: 'mediaStore',
            uri: 'content://media',
            displayName: 'Device',
            lastSeenAt: 1,
            status: 'online',
          ),
        ]);
        batch.insertAll(oldDb.audioFiles, [
          const v8.AudioFilesData(
            id: 'media-store:1',
            sourceId: 'media-store',
            externalId: '1',
            uri: 'content://audio/1',
            relativePath: '1.mp3',
            identityKey: 'content-sha256:same',
            availability: 'available',
          ),
          const v8.AudioFilesData(
            id: 'media-store:2',
            sourceId: 'media-store',
            externalId: '2',
            uri: 'content://audio/2',
            relativePath: '2.mp3',
            identityKey: 'content-sha256:same',
            availability: 'available',
          ),
        ]);
        batch.insertAll(oldDb.tracks, [
          const v8.TracksData(
            id: 'track-copy-a',
            identityKey: 'content-sha256:same',
            primaryFileId: 'media-store:1',
            title: '副本甲',
            titleSource: 'embedded',
            artistSource: 'embedded',
            albumSource: 'embedded',
          ),
          // Copy B still carries its pre-edit identity; its file now
          // hashes to copy A's identity.
          const v8.TracksData(
            id: 'track-copy-b',
            identityKey: 'content-sha256:pre-edit',
            primaryFileId: 'media-store:2',
            title: '副本乙',
            titleSource: 'embedded',
            artistSource: 'embedded',
            albumSource: 'embedded',
          ),
        ]);
      },
      validateItems: (newDb) async {
        final tracks = await newDb.select(newDb.tracks).get();
        expect(tracks.map((track) => track.id).toSet(), {
          'track-copy-a',
          'track-copy-b',
        });
        final files = await newDb.select(newDb.audioFiles).get();
        // No cross-linking: each file links to its primary claimant.
        expect(
          files.singleWhere((file) => file.id == 'media-store:1').trackId,
          'track-copy-a',
        );
        expect(
          files.singleWhere((file) => file.id == 'media-store:2').trackId,
          'track-copy-b',
        );
      },
    );
  });

  // Regression (A6): an offline bridge track must not transitively
  // merge two available copies. A (available) chains to bridge B
  // (offline) and B chains to C (available); pairwise each edge looks
  // like a split pair, but the merged group would hold two available
  // primaries, so the second union is skipped and C stays separate.
  test(
    'migration from v8 to v9 does not transitively merge available copies',
    () async {
      await verifier.testWithDataIntegrity(
        oldVersion: 8,
        newVersion: 9,
        createOld: v8.DatabaseAtV8.new,
        createNew: v9.DatabaseAtV9.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) {
          batch.insertAll(oldDb.sources, [
            const v8.SourcesData(
              id: 'media-store',
              type: 'mediaStore',
              uri: 'content://media',
              displayName: 'Device',
              lastSeenAt: 1,
              status: 'online',
            ),
          ]);
          batch.insertAll(oldDb.audioFiles, [
            const v8.AudioFilesData(
              id: 'media-store:1',
              sourceId: 'media-store',
              externalId: '1',
              uri: 'content://audio/1',
              relativePath: '1.mp3',
              identityKey: 'content-sha256:file-one',
              availability: 'available',
            ),
            const v8.AudioFilesData(
              id: 'media-store:2',
              sourceId: 'media-store',
              externalId: '2',
              uri: 'content://audio/2',
              relativePath: '2.mp3',
              identityKey: 'content-sha256:file-two',
              availability: 'offline',
            ),
            const v8.AudioFilesData(
              id: 'media-store:3',
              sourceId: 'media-store',
              externalId: '3',
              uri: 'content://audio/3',
              relativePath: '3.mp3',
              identityKey: 'content-sha256:file-three',
              availability: 'available',
            ),
          ]);
          batch.insertAll(oldDb.tracks, [
            // A's identity is B's primary file identity (A-B edge).
            const v8.TracksData(
              id: 'track-a',
              identityKey: 'content-sha256:file-two',
              primaryFileId: 'media-store:1',
              title: '甲',
              titleSource: 'embedded',
              artistSource: 'embedded',
              albumSource: 'embedded',
            ),
            // Bridge B: identity is C's primary file identity (B-C edge).
            const v8.TracksData(
              id: 'track-b',
              identityKey: 'content-sha256:file-three',
              primaryFileId: 'media-store:2',
              title: '桥',
              titleSource: 'embedded',
              artistSource: 'embedded',
              albumSource: 'embedded',
            ),
            const v8.TracksData(
              id: 'track-c',
              identityKey: 'content-sha256:unrelated',
              primaryFileId: 'media-store:3',
              title: '丙',
              titleSource: 'embedded',
              artistSource: 'embedded',
              albumSource: 'embedded',
            ),
          ]);
        },
        validateItems: (newDb) async {
          final tracks = await newDb.select(newDb.tracks).get();
          // B merged into A (first side reached); C was not pulled in.
          expect(tracks.map((track) => track.id).toSet(), {
            'track-a',
            'track-c',
          });
          final files = await newDb.select(newDb.audioFiles).get();
          expect(
            files.singleWhere((file) => file.id == 'media-store:1').trackId,
            'track-a',
          );
          expect(
            files.singleWhere((file) => file.id == 'media-store:3').trackId,
            'track-c',
          );
        },
      );
    },
  );
}
