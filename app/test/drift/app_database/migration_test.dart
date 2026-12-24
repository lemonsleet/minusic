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

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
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
}
