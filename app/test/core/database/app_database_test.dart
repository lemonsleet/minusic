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
}
