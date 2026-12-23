import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

class SettingsEntries extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  IntColumn get schemaVersion => integer().withDefault(const Constant(1))();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DriftDatabase(tables: [SettingsEntries])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTest(super.executor);

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'minusic',
      native: const DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory),
    );
  }

  @override
  int get schemaVersion => 1;

  Future<void> saveSetting(String key, String value) {
    return into(
      settingsEntries,
    ).insertOnConflictUpdate(SettingsEntriesCompanion.insert(key: key, value: value));
  }

  Future<String?> readSetting(String key) async {
    final row = await (select(
      settingsEntries,
    )..where((setting) => setting.key.equals(key))).getSingleOrNull();
    return row?.value;
  }
}
