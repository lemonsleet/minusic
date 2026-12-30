import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/router/app_router.dart';
import 'package:minusic/core/startup/startup_controller.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/onboarding/ui/permission_controller.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

typedef AppRouterFactory = GoRouter Function({
  required Ref ref,
  required Listenable refreshListenable,
});

final appRouterFactoryProvider = Provider<AppRouterFactory>((ref) {
  return createAppRouter;
});

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(startupControllerProvider, (previous, next) {
    // Only notify GoRouter when guard-relevant flags actually change. During
    // library scans StartupState objects are rebuilt per insert batch with
    // identical showLibrary/isResolving; refreshing routes at scan rate was
    // resetting the in-flight branch Navigator pages and dropping mini-disc pushes.
    if (previous?.showLibrary != next.showLibrary || previous?.isResolving != next.isResolving) {
      refresh.value += 1;
    }
  });
  ref.listen(permissionControllerProvider, (previous, next) {
    ref.read(startupControllerProvider.notifier).onPermissionChanged(previous, next);
  });
  ref.listen(libraryControllerProvider, (previous, next) {
    ref.read(startupControllerProvider.notifier).onLibraryChanged(previous, next);
  });
  ref.listen(libraryChangesProvider, (previous, next) {
    ref.read(startupControllerProvider.notifier).onLibraryChange(previous, next);
  });
  final router = ref.read(appRouterFactoryProvider)(ref: ref, refreshListenable: refresh);
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
