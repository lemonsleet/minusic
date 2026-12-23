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

  test('opens schema version 1 and persists a setting', () async {
    expect(database.schemaVersion, 1);

    await database.saveSetting('locale', 'zh');
    expect(await database.readSetting('locale'), 'zh');
  });
}
