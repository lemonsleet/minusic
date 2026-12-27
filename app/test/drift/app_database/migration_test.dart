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

  test('migration from v6 to v7 keeps collections and seeds presets', () async {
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
        final genres = await newDb.select(newDb.genres).get();
        expect(genres.where((genre) => genre.isPreset), hasLength(9));
        expect(genres.map((genre) => genre.id), contains('unclassified'));
        expect(await newDb.select(newDb.genreAliases).get(), isNotEmpty);
      },
    );
  });

  test('migration from v7 to v8 preserves tracks and initializes metadata edit columns', () async {
    await verifier.testWithDataIntegrity(
      oldVersion: 7,
      newVersion: 8,
      createOld: v7.DatabaseAtV7.new,
      createNew: v8.DatabaseAtV8.new,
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
}
