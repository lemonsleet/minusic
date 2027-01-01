import 'package:minusic/features/collections/ui/add_songs_page.dart';
import 'package:drift/native.dart';
// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/app_message_overlay.dart';

AppDatabase task5TestDatabase() => AppDatabase.forTest(NativeDatabase.memory());

Future<GoRouter> pumpTask5Page(
  WidgetTester tester, {
  required AppDatabase database,
  required String path,
  required Widget page,
  double width = 390,
  double textScale = 1,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: path,
    routes: [
      GoRoute(
        path: path,
        builder: (context, state) => Scaffold(body: page),
        routes: [
          GoRoute(
            path: 'add-songs',
            builder: (context, state) => Scaffold(
              body: AddSongsPage(
                playlistId: path.split('/').last,
                playlistName: state.extra as String?,
              ),
            ),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  final container = ProviderContainer(overrides: [appDatabaseProvider.overrideWithValue(database)]);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    await tester.pump();
  });
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: AppTheme.light,
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        locale: const Locale('zh'),
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: Stack(children: [child!, const AppMessageOverlay()]),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  return router;
}
