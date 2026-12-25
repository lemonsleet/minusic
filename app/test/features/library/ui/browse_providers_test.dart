import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/features/library/data/library_repository.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_controller.dart';

import '../data/library_repository_test.dart' show FakeGateway;

void main() {
  late AppDatabase database;
  late ProviderContainer container;

  setUp(() {
    database = AppDatabase.forTest(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        libraryRepositoryProvider.overrideWithValue(
          DriftLibraryRepository(database: database, gateway: FakeGateway(const [])),
        ),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await database.close();
  });

  test('paged track family is disposed after its last listener leaves', () async {
    const params = TrackListParams(search: '夜');
    final subscription = container.listen(
      pagedTracksProvider(params),
      (_, _) {},
      fireImmediately: true,
    );
    await pumpEventQueue();
    expect(container.read(pagedTracksProvider(params).exists), isTrue);

    subscription.close();
    await pumpEventQueue();

    expect(container.read(pagedTracksProvider(params).exists), isFalse);
  });

  test('artist search family is disposed after its last listener leaves', () async {
    final subscription = container.listen(artistsProvider('夜'), (_, _) {}, fireImmediately: true);
    await pumpEventQueue();
    expect(container.read(artistsProvider('夜').exists), isTrue);

    subscription.close();
    await pumpEventQueue();

    expect(container.read(artistsProvider('夜').exists), isFalse);
  });

  test('track detail family releases an unused track subscription', () async {
    final subscription = container.listen(
      trackDetailProvider('track-1'),
      (_, _) {},
      fireImmediately: true,
    );
    await pumpEventQueue();
    subscription.close();
    await pumpEventQueue();

    expect(container.read(trackDetailProvider('track-1').exists), isFalse);
  });
}
