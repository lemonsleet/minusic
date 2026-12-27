// ignore_for_file: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/ui/playlist_detail_page.dart';
import 'package:minusic/features/collections/ui/playlists_page.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/overlay/app_dialog.dart';
import 'package:minusic/shared/overlay/app_overlay_host.dart';

import '../../../helpers/fake_playback_engine.dart';

void main() {
  testWidgets('deleting a playlist keeps the completion toast visible after route change', (
    tester,
  ) async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    final playlistId = await db.playlistDao.createPlaylist('待删歌单');
    final fakeEngine = FakePlaybackEngine();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/mine/playlists/$playlistId',
      routes: [
        GoRoute(
          path: '/mine/playlists',
          builder: (context, state) => const Scaffold(body: PlaylistsPage()),
        ),
        GoRoute(
          path: '/mine/playlists/:id',
          builder: (context, state) =>
              Scaffold(body: PlaylistDetailPage(playlistId: state.pathParameters['id']!)),
        ),
      ],
    );
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        playbackEngineProvider.overrideWith((ref) async => fakeEngine),
      ],
    );

    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      router.dispose();
      container.dispose();
      fakeEngine.dispose();
      await db.close();
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => AppOverlayHost(
            routeListenable: router.routerDelegate,
            locationReader: () => router.routeInformationProvider.value.uri.path,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Open overflow menu and choose 删除歌单
    final more = find.byType(PopupMenuButton<String>).first;
    await tester.tap(more);
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除歌单').last);
    await tester.pumpAndSettle();

    final confirm = find.widgetWithText(FilledButton, '删除歌单');
    expect(confirm, findsOneWidget, reason: 'destructive AppDialog confirm should appear');
    await tester.tap(confirm);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 200));

    expect(router.routeInformationProvider.value.uri.path, '/mine/playlists');
    expect(
      find.text('已删除歌单《待删歌单》'),
      findsOneWidget,
      reason: 'route change from deletion must not swallow the new completion toast',
    );
    expect(find.byType(AppDialogShell), findsNothing);
  });
}
