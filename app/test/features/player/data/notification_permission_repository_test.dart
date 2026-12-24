import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/player/data/notification_permission_repository.dart';
import 'package:permission_handler/permission_handler.dart';

class FakeNotificationGateway implements NotificationPermissionGateway {
  FakeNotificationGateway(this.sdkInt, this.result, {PermissionStatus? statusResult})
    : statusResult = statusResult ?? result;

  @override
  final int sdkInt;
  final PermissionStatus statusResult;
  final PermissionStatus result;
  var statusCalls = 0;
  var requestCalls = 0;

  @override
  Future<PermissionStatus> status() async {
    statusCalls += 1;
    return requestCalls == 0 ? statusResult : result;
  }

  @override
  Future<PermissionStatus> request() async {
    requestCalls += 1;
    return result;
  }
}

class FakeNotificationRequestStore implements NotificationRequestStore {
  var requested = false;

  @override
  Future<bool> wasRequested() async => requested;

  @override
  Future<void> markRequested() async {
    requested = true;
  }
}

void main() {
  test('API 32 never requests notification permission', () async {
    final gateway = FakeNotificationGateway(32, PermissionStatus.denied);
    final repository = NotificationPermissionRepository(
      gateway: gateway,
      store: FakeNotificationRequestStore(),
    );

    expect(await repository.ensureForPlayback(), isTrue);
    expect(gateway.statusCalls, 0);
    expect(gateway.requestCalls, 0);
  });

  test('API 33 requests only before the first playback', () async {
    final gateway = FakeNotificationGateway(
      33,
      PermissionStatus.granted,
      statusResult: PermissionStatus.denied,
    );
    final repository = NotificationPermissionRepository(
      gateway: gateway,
      store: FakeNotificationRequestStore(),
    );

    expect(await repository.ensureForPlayback(), isTrue);
    expect(await repository.ensureForPlayback(), isTrue);
    expect(gateway.requestCalls, 1);
  });

  test('denial is returned without blocking audio or repeated prompts', () async {
    final gateway = FakeNotificationGateway(35, PermissionStatus.denied);
    final repository = NotificationPermissionRepository(
      gateway: gateway,
      store: FakeNotificationRequestStore(),
    );

    expect(await repository.ensureForPlayback(), isFalse);
    expect(await repository.ensureForPlayback(), isFalse);
    expect(gateway.requestCalls, 1);
  });

  test('concurrent first playback calls share one permission request', () async {
    final gateway = FakeNotificationGateway(
      33,
      PermissionStatus.granted,
      statusResult: PermissionStatus.denied,
    );
    final repository = NotificationPermissionRepository(
      gateway: gateway,
      store: FakeNotificationRequestStore(),
    );

    final results = await Future.wait([
      repository.ensureForPlayback(),
      repository.ensureForPlayback(),
    ]);

    expect(results, [true, true]);
    expect(gateway.requestCalls, 1);
  });
}
