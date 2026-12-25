import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/settings/data/app_version_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('system_permissions');
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    );
  });

  test('MethodChannelAppVersionRepository returns name+code from platform', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        expect(call.method, 'getAppVersion');
        return <String, Object?>{'versionName': '0.3.0', 'versionCode': 11};
      },
    );
    final repo = MethodChannelAppVersionRepository();
    expect(await repo.readVersionLabel(), '0.3.0+11');
  });

  test(
    'MethodChannelAppVersionRepository falls back on PlatformException or bad payload',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async {
          throw PlatformException(code: 'unavailable');
        },
      );
      final repo = MethodChannelAppVersionRepository();
      expect(await repo.readVersionLabel(), isNull);

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async {
          return <String, Object?>{'versionName': '', 'versionCode': null};
        },
      );
      expect(await repo.readVersionLabel(), isNull);

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async {
          return <String, Object?>{'versionName': 123, 'versionCode': '11'};
        },
      );
      expect(await repo.readVersionLabel(), isNull);
    },
  );
}
