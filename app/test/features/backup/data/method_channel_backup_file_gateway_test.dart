import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/backup/data/method_channel_backup_file_gateway.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('local_music/library');

  test('createBackupDocument passes filename and contents and returns the uri', () async {
    final gateway = MethodChannelBackupFileGateway(channel: channel);
    Map<Object?, Object?>? captured;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        captured = call.arguments as Map<Object?, Object?>;
        return 'saf://backup.json';
      },
    );
    final uri = await gateway.createDocument('minusic.json', '{"format":1}');
    expect(uri, 'saf://backup.json');
    expect(captured?['fileName'], 'minusic.json');
    expect(captured?['contents'], '{"format":1}');
  });

  test('createBackupDocument returns null when the picker is cancelled', () async {
    final gateway = MethodChannelBackupFileGateway(channel: channel);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => null,
    );
    expect(await gateway.createDocument('minusic.json', '{}'), isNull);
  });

  test('readBackupDocument passes uri and returns text', () async {
    final gateway = MethodChannelBackupFileGateway(channel: channel);
    Map<Object?, Object?>? captured;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        captured = call.arguments as Map<Object?, Object?>;
        return 'document-text';
      },
    );
    expect(await gateway.readDocument('saf://x'), 'document-text');
    expect(captured?['uri'], 'saf://x');
  });

  test('platform errors surface as typed gateway failures', () async {
    final gateway = MethodChannelBackupFileGateway(channel: channel);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        throw PlatformException(code: 'io_error', message: 'disk full');
      },
    );
    await expectLater(
      gateway.createDocument('minusic.json', '{}'),
      throwsA(isA<BackupDocumentFailure>()),
    );
  });
}
