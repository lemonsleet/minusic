// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/data/track_editor_repository.dart';
import 'package:minusic/features/library/ui/track_edit_page.dart';
import 'package:minusic/features/library/ui/track_info_page.dart';
import 'package:minusic/l10n/app_localizations.dart';

import '../../../helpers/task5_page_harness.dart';
import '../../library/fixtures.dart';

void main() {
  testWidgets('adding lyrics from details preserves scanned metadata', (tester) async {
    final db = task5TestDatabase();
    addTearDown(db.close);
    await db.libraryDao.upsertAudio(scannedAudio());
    final before = await db.select(db.tracks).getSingle();
    await pumpTask5Page(
      tester,
      database: db,
      path: '/library/tracks/${before.id}',
      page: TrackInfoPage(trackId: before.id),
    );
    await tester.ensureVisible(find.text('添加歌词'));
    await tester.tap(find.text('添加歌词'));
    await tester.pumpAndSettle();
    expect(find.byType(TrackEditPage), findsNothing);
    await tester.enterText(find.byType(TextField), '新歌词');
    await tester.tap(find.byKey(const Key('track-edit-lyric-done')));
    await tester.pumpAndSettle();
    final after = await db.select(db.tracks).getSingle();
    expect(after.titleSource, before.titleSource);
    expect(after.artistSource, before.artistSource);
    expect(after.lyricsText, '新歌词');
    expect(find.byType(TrackInfoPage), findsOneWidget);
  });

  testWidgets('redesigned detail page exposes edit entry, lyrics preview and dark-safe layout', (
    tester,
  ) async {
    final db = task5TestDatabase();
    await db.libraryDao.upsertAudio(scannedAudio());
    await DriftTrackEditorRepository(db).saveTrackEdits(
      trackId: 'track-fab096379bd8eb3636966d5649a975de',
      title: '夜航',
      artistName: '林一',
      albumName: '测试专辑',
      lyricsText: '[00:01.00]窗外的灯\n[00:04.00]一路向前',
      lyricsSource: 'paste',
    );
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/library/tracks/track-fab096379bd8eb3636966d5649a975de',
      routes: [
        GoRoute(
          path: '/library/tracks/:trackId',
          builder: (_, state) => TrackInfoPage(trackId: state.pathParameters['trackId']!),
          routes: [
            GoRoute(
              path: 'edit',
              builder: (_, state) => TrackEditPage(trackId: state.pathParameters['trackId']!),
            ),
          ],
        ),
      ],
    );
    final container = ProviderContainer(overrides: [appDatabaseProvider.overrideWithValue(db)]);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      container.dispose();
      router.dispose();
      await db.close();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.build(brightness: Brightness.dark),
          routerConfig: router,
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('track-info-edit')), findsOneWidget);
    expect(find.text('夜航'), findsOneWidget);
    expect(find.text('加入歌单'), findsOneWidget);
    expect(find.text('1.0 KB'), findsOneWidget);
    expect(find.byKey(const Key('track-info-lyrics-card')), findsOneWidget);
    expect(find.textContaining('窗外的灯'), findsOneWidget);
    expect(find.text('查看来源与重连'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('track-info-edit')));
    await tester.pumpAndSettle();
    expect(find.byType(TrackEditPage), findsOneWidget);
  });
}
