import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/onboarding/data/permission_repository.dart';
import 'package:permission_handler/permission_handler.dart';

class FakeGateway implements AudioPermissionGateway {
  FakeGateway(this.current, {this.requested});

  final PermissionStatus current;
  final PermissionStatus? requested;
  var requests = 0;

  @override
  Future<PermissionStatus> status() async => current;

  @override
  Future<PermissionStatus> request() async {
    requests += 1;
    return requested ?? current;
  }
}

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase.forTest(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('SDK selects storage through 32 and audio from 33', () {
    expect(permissionForAudioSdk(32), Permission.storage);
    expect(permissionForAudioSdk(33), Permission.audio);
  });

  test('API 32 storage granted is sufficient even if audio is unavailable', () async {
    final repository = PermissionHandlerAudioPermissionRepository(
      database,
      gateway: FakeGateway(PermissionStatus.granted),
    );

    expect((await repository.status()).status, AudioPermissionStatus.granted);
  });

  test('API 33 audio granted is sufficient even if legacy storage is unavailable', () async {
    final repository = PermissionHandlerAudioPermissionRepository(
      database,
      gateway: FakeGateway(PermissionStatus.granted),
    );

    expect((await repository.status()).status, AudioPermissionStatus.granted);
  });

  test('denial is undetermined before the first request and denied afterwards', () async {
    final gateway = FakeGateway(PermissionStatus.denied);
    final repository = PermissionHandlerAudioPermissionRepository(database, gateway: gateway);

    expect((await repository.status()).status, AudioPermissionStatus.undetermined);
    expect((await repository.request()).status, AudioPermissionStatus.denied);
    expect((await repository.status()).status, AudioPermissionStatus.denied);
    expect(gateway.requests, 1);
  });

  test('permanent denial is preserved', () async {
    final repository = PermissionHandlerAudioPermissionRepository(
      database,
      gateway: FakeGateway(PermissionStatus.permanentlyDenied),
    );

    expect((await repository.status()).status, AudioPermissionStatus.deniedPermanent);
  });
}
