import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/library/data/library_channel_gateway.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/library_repository.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'real MediaStore and SAF import deduplicate the same audio',
    (tester) async {
      var permission = await Permission.audio.status;
      if (!permission.isGranted && !permission.isLimited) {
        permission = await Permission.audio.request();
      }
      expect(permission.isGranted || permission.isLimited, isTrue, reason: '请先向 minusic 授予音频权限');
      final database = AppDatabase();
      addTearDown(database.close);
      final repository = DriftLibraryRepository(
        database: database,
        gateway: MethodChannelLibraryGateway(),
      );

      final scan = await repository
          .scanAll('integration-full-${DateTime.now().microsecondsSinceEpoch}')
          .last;
      expect(scan.isComplete, isTrue);
      expect(scan.insertedCount, greaterThan(0));
      final before = await repository.watchTracks(const TrackQuery()).first;
      expect(before, isNotEmpty);

      const safUri = String.fromEnvironment('SAF_TEST_URI');
      final uris = safUri.isEmpty ? await repository.pickAudioFiles() : [safUri];
      expect(uris, isNotEmpty);
      final imported = await repository
          .importSaf('integration-saf-${DateTime.now().microsecondsSinceEpoch}', uris)
          .last;
      expect(imported.isComplete, isTrue);
      expect(
        imported.failures,
        isEmpty,
        reason: imported.failures.map((failure) => '${failure.uri}: ${failure.reason}').join('\n'),
      );
      final after = await repository.watchTracks(const TrackQuery()).first;

      expect(after.length, before.length);
      expect(await database.libraryDao.countSources(), greaterThan(1));
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );
}
