import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/onboarding/data/permission_repository.dart';
import 'package:minusic/features/onboarding/ui/permission_controller.dart';

class FakePermissionRepository implements AudioPermissionRepository {
  FakePermissionRepository(this.initialStatus, {this.requestedStatus});

  final AudioPermissionStatus initialStatus;
  final AudioPermissionStatus? requestedStatus;
  var requestCalls = 0;
  var openSettingsCalls = 0;

  @override
  Future<PermissionSnapshot> status() async => PermissionSnapshot(initialStatus);

  @override
  Future<PermissionSnapshot> request() async {
    requestCalls += 1;
    return PermissionSnapshot(requestedStatus ?? initialStatus);
  }

  @override
  Future<bool> openSystemSettings() async {
    openSettingsCalls += 1;
    return true;
  }
}

void main() {
  test('a stale permission result cannot overwrite a newer denied status', () async {
    final repository = SlowPermissionRepository();
    final container = ProviderContainer(
      overrides: [audioPermissionRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final controller = container.read(permissionControllerProvider.notifier);

    final initial = controller.initialize();
    final refreshed = controller.refreshFromSystem();
    repository.statuses[1].complete(const PermissionSnapshot(AudioPermissionStatus.denied));
    await refreshed;
    repository.statuses[0].complete(const PermissionSnapshot(AudioPermissionStatus.granted));
    await initial;

    expect(container.read(permissionControllerProvider).status, AudioPermissionStatus.denied);
  });

  test('undetermined permission requests once and stores the result', () async {
    final repository = FakePermissionRepository(
      AudioPermissionStatus.undetermined,
      requestedStatus: AudioPermissionStatus.granted,
    );
    final container = ProviderContainer(
      overrides: [audioPermissionRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final controller = container.read(permissionControllerProvider.notifier);

    await controller.initialize();
    await controller.initialize();

    expect(repository.requestCalls, 1);
    expect(container.read(permissionControllerProvider).status, AudioPermissionStatus.granted);
  });

  test('granted startup never requests again', () async {
    final repository = FakePermissionRepository(AudioPermissionStatus.granted);
    final container = ProviderContainer(
      overrides: [audioPermissionRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    await container.read(permissionControllerProvider.notifier).initialize();

    expect(repository.requestCalls, 0);
    expect(container.read(permissionControllerProvider).status, AudioPermissionStatus.granted);
  });

  test('denied and permanently denied states do not auto request', () async {
    for (final status in [AudioPermissionStatus.denied, AudioPermissionStatus.deniedPermanent]) {
      final repository = FakePermissionRepository(status);
      final container = ProviderContainer(
        overrides: [audioPermissionRepositoryProvider.overrideWithValue(repository)],
      );

      await container.read(permissionControllerProvider.notifier).initialize();

      expect(repository.requestCalls, 0);
      expect(container.read(permissionControllerProvider).status, status);
      container.dispose();
    }
  });

  test('permanent denial opens system settings through the repository', () async {
    final repository = FakePermissionRepository(AudioPermissionStatus.deniedPermanent);
    final container = ProviderContainer(
      overrides: [audioPermissionRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    await container.read(permissionControllerProvider.notifier).openSettings();

    expect(repository.openSettingsCalls, 1);
  });
}

class SlowPermissionRepository implements AudioPermissionRepository {
  final statuses = <Completer<PermissionSnapshot>>[Completer(), Completer()];
  var calls = 0;

  @override
  Future<PermissionSnapshot> status() => statuses[calls++].future;

  @override
  Future<PermissionSnapshot> request() async =>
      const PermissionSnapshot(AudioPermissionStatus.granted);

  @override
  Future<bool> openSystemSettings() async => true;
}
