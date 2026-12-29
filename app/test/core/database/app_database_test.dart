import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase.forTest(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('opens schema version 10 and persists a setting', () async {
    expect(database.schemaVersion, 10);
    expect(AppDatabase.currentSchemaVersion, 10);

    await database.saveSetting('locale', 'zh');
    expect(await database.readSetting('locale'), 'zh');
  });

  // Regression (A5): a fresh database carries the same track indexes
  // the v9 -> v10 migration recreates after rebuilding tracks.
  test('fresh database creates track indexes', () async {
    await database.ensureOpen();
    final indexes = await database
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'index' AND tbl_name = 'tracks'")
        .get();
    expect(
      indexes.map((row) => row.read<String>('name')),
      containsAll(<String>['idx_tracks_primary_file', 'idx_tracks_artist', 'idx_tracks_identity']),
    );
  });

  test('opening a newer database refuses with a downgrade exception', () async {
    final dir = await Directory.systemTemp.createTemp('minusic-downgrade-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/minusic.sqlite');

    final current = AppDatabase.forTest(NativeDatabase(file));
    await current.saveSetting('locale', 'zh');
    // Simulate a database written by a future app version.
    await current.customStatement('PRAGMA user_version = 99');
    await current.close();

    final bytesBefore = await file.readAsBytes();
    final downgraded = AppDatabase.forTest(NativeDatabase(file));
    await expectLater(
      downgraded.ensureOpen(),
      throwsA(
        isA<DatabaseDowngradeException>()
            .having((error) => error.databaseVersion, 'databaseVersion', 99)
            .having((error) => error.appVersion, 'appVersion', 10),
      ),
    );
    await downgraded.close();

    // The refusal must not have rewritten or wiped the database file.
    expect(await file.readAsBytes(), bytesBefore);
  });

  // A database that reached v10 before the A5 index recreation has no
  // migration left to run; beforeOpen must heal the missing indexes.
  test('reopening heals missing track indexes idempotently', () async {
    final dir = await Directory.systemTemp.createTemp('minusic-index-heal-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/minusic.sqlite');

    final first = AppDatabase.forTest(NativeDatabase(file));
    await first.ensureOpen();
    await first.customStatement('DROP INDEX idx_tracks_identity');
    await first.customStatement('DROP INDEX idx_tracks_artist');
    await first.close();

    final reopened = AppDatabase.forTest(NativeDatabase(file));
    addTearDown(reopened.close);
    await reopened.ensureOpen();
    final indexes = await reopened
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'index' AND tbl_name = 'tracks'")
        .get();
    expect(
      indexes.map((row) => row.read<String>('name')),
      containsAll(<String>['idx_tracks_primary_file', 'idx_tracks_artist', 'idx_tracks_identity']),
    );
  });
}
