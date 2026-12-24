import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/di/providers.dart';

class TrackingGoRouter extends Fake implements GoRouter {
  bool disposed = false;

  @override
  void dispose() {
    disposed = true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('appRouterProvider disposes its router with the container', () {
    final router = TrackingGoRouter();
    final container = ProviderContainer(
      overrides: [
        appRouterFactoryProvider.overrideWithValue(
          ({required ref, required refreshListenable}) => router,
        ),
      ],
    );

    expect(container.read(appRouterProvider), same(router));
    container.dispose();
    expect(router.disposed, isTrue);
  });
}
