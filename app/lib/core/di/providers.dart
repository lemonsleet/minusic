import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/router/app_router.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final appRouterFactoryProvider = Provider<GoRouter Function()>((ref) {
  return createAppRouter;
});

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = ref.read(appRouterFactoryProvider)();
  ref.onDispose(router.dispose);
  return router;
});
