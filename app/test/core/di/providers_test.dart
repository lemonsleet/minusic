import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/startup/startup_controller.dart';
import 'package:minusic/features/onboarding/data/permission_repository.dart';

class TrackingGoRouter extends Fake implements GoRouter {
  bool disposed = false;

  @override
  void dispose() {
    disposed = true;
  }
}

class FakeStartupController extends StartupController {
  FakeStartupController(this.initial);

  final StartupState initial;

  @override
  StartupState build() => initial;

  void emit(StartupState next) => state = next;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('appRouterProvider disposes its router with the container', () {
    final router = TrackingGoRouter();
    final db = AppDatabase.forTest(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        appRouterFactoryProvider.overrideWithValue(
          ({required ref, required refreshListenable}) => router,
        ),
      ],
    );

    expect(container.read(appRouterProvider), same(router));
    container.dispose();
    addTearDown(db.close);
    expect(router.disposed, isTrue);
  });

  test('router refreshListenable ignores scan-state rebuilds with unchanged guard flags', () async {
    final router = TrackingGoRouter();
    final db = AppDatabase.forTest(NativeDatabase.memory());
    addTearDown(db.close);
    Listenable? capturedRefresh;
    final initialPermission = const PermissionSnapshot(AudioPermissionStatus.granted);
    final fakeStartup = FakeStartupController(
      StartupState(permission: initialPermission, hasPersistedTracks: true),
    );
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        startupControllerProvider.overrideWith(() => fakeStartup),
        appRouterFactoryProvider.overrideWithValue(({required ref, required refreshListenable}) {
          capturedRefresh = refreshListenable;
          return router;
        }),
      ],
    );
    addTearDown(container.dispose);

    container.read(appRouterProvider);
    var notifications = 0;
    capturedRefresh!.addListener(() => notifications += 1);

    // Simulate per-batch scan progress rebuilding StartupState with identical flags.
    fakeStartup.emit(StartupState(permission: initialPermission, hasPersistedTracks: true));
    await Future<void>.delayed(Duration.zero);
    expect(notifications, 0);
  });
}
