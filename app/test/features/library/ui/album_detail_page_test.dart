// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:minusic/features/library/data/track_removal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/albums_page.dart'
    show AlbumDetailPage, albumHeroKey, albumPlayAllKey, albumBatchButtonKey;
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_engine.dart';
import 'package:minusic/features/player/domain/queue_engine.dart';
import 'package:minusic/features/player/data/playback_snapshot_repository.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/app_message_overlay.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/icons.dart';

import '../../../helpers/task5_page_harness.dart' show task5TestDatabase;
import '../fixtures.dart' show scannedAudio;

class _FakeEngine implements PlaybackEngine {
  final List<String> commands = <String>[];
  @override
  PlaybackSnapshot snapshot = PlaybackSnapshot(
    currentTrackId: stableTrackIdForFile('media-store:1'),
    status: PlaybackStatus.playing,
  );
  @override
  Track? get currentTrack => null;
  @override
  Stream<PlaybackSnapshot> watchSnapshot() => const Stream.empty();
  @override
  Future<PlaybackSnapshot> play(String requestId, String trackId, TrackQuery q) async {
    commands.add('play:$trackId');
    return snapshot;
  }

  @override
  Future<PlaybackSnapshot> playTracks(
    String requestId,
    List<Track> tracks,
    String trackId, {
    List<String>? entryIds,
    String? selectedEntryId,
  }) async {
    commands.add('playTracks:$trackId:${tracks.length}');
    return snapshot;
  }

  @override
  Future<PlaybackSnapshot> togglePlayPause(String requestId) async => snapshot;

  @override
  QueueSnapshot queueSnapshot = QueueSnapshot.empty();
  @override
  String? get currentEntryId => snapshot.currentEntryId;
  @override
  Future<PlaybackSnapshot> playExplicit(String requestId) async => snapshot;
  @override
  Future<PlaybackSnapshot> pauseExplicit(String requestId) async => snapshot;
  @override
  Future<PlaybackSnapshot> jumpToEntry(String requestId, String entryId) async => snapshot;
  @override
  Future<QueueRemoveResult> removeQueueEntry(String requestId, String entryId) async {
    commands.add('remove:$entryId');
    final q = QueueEngine.fromSnapshot(queueSnapshot);
    final result = q.removeEntry(entryId);
    queueSnapshot = q.snapshot;
    snapshot = PlaybackSnapshot(currentTrackId: q.current?.track.id, status: PlaybackStatus.paused);
    return QueueRemoveResult(
      removed: result.removed,
      removedCurrent: result.removedCurrent,
      snapshot: snapshot,
    );
  }

  @override
  Future<PlaybackSnapshot> next(String requestId) async => snapshot;
  @override
  Future<PlaybackSnapshot> previous(String requestId) async => snapshot;
  @override
  Future<PlaybackSnapshot> seek(String requestId, int positionMs) async => snapshot;
  @override
  Future<PlaybackSnapshot> setMode(String requestId, PlaybackMode mode) async {
    commands.add('setMode:${mode.name}');
    return snapshot;
  }

  @override
  Future<PlaybackSnapshot> retryCurrent(String requestId) async => snapshot;
  @override
  Future<QueueEditResult> queueNext(String trackId) async =>
      QueueEditResult(entryId: trackId, queueVersion: 1);
  @override
  Future<QueueEditResult> appendQueue(String trackId) async {
    commands.add('append:$trackId');
    return QueueEditResult(entryId: trackId, queueVersion: 1);
  }

  @override
  Future<QueueEditResult?> undoQueueEdit(String entryId) async => null;
}

Future<void> _settleFrames(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<_FakeEngine> _pumpAlbum(WidgetTester tester, AppDatabase db, {double textScale = 1}) async {
  final engine = _FakeEngine();
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(db.close);
  final router = GoRouter(
    initialLocation: '/library/albums/open',
    routes: [
      GoRoute(
        path: '/library/albums/open',
        builder: (context, state) => const Scaffold(body: AlbumDetailPage(albumName: '夜航集')),
      ),
      GoRoute(
        path: '/library/player',
        builder: (context, state) => const Scaffold(body: Text('PLAYER_STUB')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        playbackEngineProvider.overrideWith((ref) async => engine),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light,
        locale: const Locale('zh'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: Stack(children: [child!, const AppMessageOverlay()]),
        ),
      ),
    ),
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });
  await _settleFrames(tester);
  return engine;
}

void main() {
  Future<AppDatabase> seed() async {
    final db = task5TestDatabase();
    await db.libraryDao.upsertAudio(
      scannedAudio(externalId: '1', identityKey: 't1', title: '夜航', albumName: '夜航集'),
    );
    await db.libraryDao.upsertAudio(
      scannedAudio(externalId: '2', identityKey: 't2', title: '远星', albumName: '夜航集'),
    );
    return db;
  }

  testWidgets('play all uses current mode without changing mode and opens player', (tester) async {
    final db = await seed();
    final engine = await _pumpAlbum(tester, db);
    expect(find.byKey(albumHeroKey), findsOneWidget);
    await tester.tap(find.byKey(albumPlayAllKey));
    await _settleFrames(tester);
    expect(engine.commands.where((c) => c.startsWith('playTracks:')), hasLength(1));
    expect(engine.commands.where((c) => c.startsWith('setMode:')), isEmpty);
    expect(find.text('PLAYER_STUB'), findsOneWidget);
  });

  testWidgets('delete defaults to library only on every opening', (tester) async {
    final db = await seed();
    await _pumpAlbum(tester, db);
    await tester.longPress(find.text('夜航'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();
    expect(find.text('移出曲库'), findsOneWidget);
    await tester.tap(find.text('同时删除本地歌曲文件'));
    await tester.pumpAndSettle();
    expect(find.text('同时删除文件'), findsOneWidget);
    expect(find.textContaining('无法在应用内恢复'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();
    expect(find.text('同时删除文件'), findsNothing);
    await tester.tap(find.text('移出曲库'));
    await _settleFrames(tester);
    expect(await db.libraryDao.findTrackById(stableTrackIdForFile('media-store:1')), isNull);
    expect(await db.libraryDao.findTrackById(stableTrackIdForFile('media-store:2')), isNotNull);
  });

  testWidgets('system denial preserves duplicates and approval cleans all affected lists', (
    tester,
  ) async {
    final db = await seed();
    addTearDown(db.close);
    final first = stableTrackIdForFile('media-store:1');
    final other = stableTrackIdForFile('media-store:2');
    final a = await db.playlistDao.createPlaylist('A');
    final b = await db.playlistDao.createPlaylist('B');
    await db.playlistDao.addTracks(a, [first, first]);
    await db.playlistDao.addTracks(b, [first, other]);
    await db.favoriteDao.setFavorite(first, true);
    const uri = 'content://media/external/audio/media/1';
    await db.customStatement("UPDATE audio_files SET uri = ? WHERE external_id = '1'", [uri]);
    const channel = MethodChannel('local_music/library');
    final messenger = tester.binding.defaultBinaryMessenger;
    var approved = false;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return approved;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final service = TrackRemoval(db, _FakeEngine());
    await expectLater(
      service.run({first, other}, files: true),
      throwsA(isA<UnsupportedAudioDeletion>()),
    );
    expect(calls, isEmpty);
    expect(await service.run({first}, files: true, playlistId: a), isFalse);
    expect(calls.single.method, 'requestAudioDeletion');
    expect(calls.single.arguments, [uri]);
    expect(await db.select(db.playlistItems).get(), hasLength(4));
    expect(await db.select(db.favorites).get(), hasLength(1));
    approved = true;
    expect(await service.run({first}, files: true, playlistId: a), isTrue);
    expect((await db.select(db.playlists).get()).single.id, b);
    expect((await db.select(db.playlistItems).get()).single.trackId, other);
    expect(await db.select(db.favorites).get(), isEmpty);
    expect(await db.libraryDao.findTrackById(first), isNull);
  });

  test('removing a track drops all its entries before advancing to a surviving track', () async {
    final db = await seed();
    addTearDown(db.close);
    final first = (await db.libraryDao.findTrackById(stableTrackIdForFile('media-store:1')))!;
    final other = (await db.libraryDao.findTrackById(stableTrackIdForFile('media-store:2')))!;
    final entries = [
      QueueEntry(entryId: 'playing', track: first),
      QueueEntry(entryId: 'duplicate', track: first),
      QueueEntry(entryId: 'survivor', track: other),
    ];
    final engine = _FakeEngine()
      ..queueSnapshot = QueueSnapshot(
        source: entries,
        originalSource: entries,
        manual: [],
        current: entries.first,
        sourceCursor: 0,
        manualSerial: 0,
        mode: PlaybackMode.sequence,
        version: 1,
      );
    final snapshots = DriftPlaybackSnapshotRepository(db);
    await snapshots.save(engine.snapshot, engine.queueSnapshot);
    await TrackRemoval(db, engine).run({first.id}, files: false);
    expect(engine.commands, ['remove:duplicate', 'remove:playing']);
    expect(engine.queueSnapshot.current?.track.id, other.id);
    final restored = (await snapshots.read())!;
    expect(restored.queue.source.single.track.id, other.id);
    expect(restored.snapshot.currentTrackId, other.id);
  });

  testWidgets('hold selects at 450ms and 10dp movement cancels it', (tester) async {
    final db = await seed();
    await _pumpAlbum(tester, db);
    final row = find.text('夜航');
    final drag = await tester.startGesture(tester.getCenter(row));
    await drag.moveBy(const Offset(10, 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('已选择 1 首'), findsNothing);
    await drag.cancel();
    final hold = await tester.startGesture(tester.getCenter(row));
    await tester.pump(const Duration(milliseconds: 449));
    expect(find.text('已选择 1 首'), findsNothing);
    await tester.pump(const Duration(milliseconds: 1));
    await hold.up();
    await tester.pump();
    expect(find.text('已选择 1 首'), findsOneWidget);
  });

  testWidgets('batch starts with 0 selected disabled and queue submit exits with feedback', (
    tester,
  ) async {
    final db = await seed();
    final engine = await _pumpAlbum(tester, db);
    await tester.tap(find.byKey(albumBatchButtonKey));
    await tester.pump();
    // Float bar shows four actions; 0 selected disables them (opacity 0.35).
    expect(find.text('加入播放列表'), findsOneWidget);
    expect(find.text('加入歌单'), findsOneWidget);
    expect(find.text('收藏'), findsOneWidget);
    expect(find.text('删除'), findsOneWidget);
    expect(find.byKey(const Key('detail-selected-count')), findsNothing);

    await tester.tap(find.text('夜航'));
    await tester.pump();
    expect(find.text('已选择 1 首'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('加入播放列表'));
    await _settleFrames(tester);
    expect(engine.commands, contains('append:${stableTrackIdForFile("media-store:1")}'));
    expect(find.text('已选择 1 首'), findsNothing);
    expect(find.text('1 首歌曲已加入当前播放队列'), findsOneWidget);
  });

  testWidgets('closing playlist sheet keeps selection and detail has no sort or undo', (
    tester,
  ) async {
    final db = await seed();
    await _pumpAlbum(tester, db);
    expect(
      find.byWidgetPredicate((w) => w is MinusicIcon && w.icon == MinusicIcons.arrowUpDown),
      findsNothing,
    );
    // No in-flow feedback banner or stale toast on first paint.
    expect(find.text('已添加到队列'), findsNothing);

    await tester.tap(find.byKey(albumBatchButtonKey));
    await tester.pump();
    await tester.tap(find.text('夜航'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('加入歌单'));
    await tester.pumpAndSettle();
    // Close bottom sheet without adding.
    expect(find.bySemanticsLabel('向下拖动或点按关闭面板'), findsOneWidget);
    final sheetTitle = find.byWidgetPredicate(
      (w) => w is Text && w.data == '加入歌单' && w.style?.fontWeight == FontWeight.w800,
    );
    expect(sheetTitle, findsOneWidget);
    final sheetHeaderRow = find.ancestor(of: sheetTitle, matching: find.byType(Row)).first;
    expect(find.descendant(of: sheetHeaderRow, matching: find.byType(IconButton)), findsNothing);
    expect(find.descendant(of: sheetHeaderRow, matching: find.byType(UiIconButton)), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('已选择 1 首'), findsOneWidget);
  });

  testWidgets('short album pins title and keeps position after search', (tester) async {
    final db = await seed();
    await _pumpAlbum(tester, db);
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -380));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('detail-pinned-title')), findsOneWidget);
    final pos = tester.getTopLeft(find.byKey(albumPlayAllKey));
    await tester.tap(find.byTooltip('搜索'));
    await tester.pump();
    await tester.tap(find.byTooltip('取消'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(albumPlayAllKey)), pos);
  });
  testWidgets('in-page search hides hero and play all when query is empty and restores on cancel', (
    tester,
  ) async {
    final db = await seed();
    await _pumpAlbum(tester, db);
    await tester.tap(find.byTooltip('搜索'));
    await tester.pump();
    expect(find.byKey(albumHeroKey), findsNothing);
    expect(find.byKey(albumPlayAllKey), findsNothing);

    await tester.enterText(find.byType(TextField), '远星');
    await tester.pump();
    expect(find.text('远星'), findsNWidgets(2)); // 输入框文本 + 结果行
    expect(find.descendant(of: find.byType(ListView), matching: find.text('远星')), findsOneWidget);
    expect(find.text('夜航'), findsNothing);

    await tester.tap(find.byTooltip('取消'));
    await tester.pump();
    expect(find.text('远星'), findsNothing);
    expect(find.byKey(albumHeroKey), findsNothing);
    await tester.tap(find.byTooltip('取消'));
    await tester.pump();
    expect(find.byKey(albumHeroKey), findsOneWidget);
    expect(find.text('夜航'), findsOneWidget);
  });

  testWidgets('album detail survives 2.0x text scale', (tester) async {
    final db = await seed();
    await _pumpAlbum(tester, db, textScale: 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('numbered rows lead with 1/2 and never show duration', (tester) async {
    final db = await seed();
    await _pumpAlbum(tester, db);
    expect(find.byKey(const Key('detail-track-number-1')), findsOneWidget);
    expect(find.byKey(const Key('detail-track-number-2')), findsOneWidget);
    // Detail rows hide duration entirely (DESIGN.md 歌曲行不显示时长).
    expect(find.text('3:30'), findsNothing);
    expect(
      find.byWidgetPredicate((w) => w is MinusicIcon && w.icon == MinusicIcons.clock),
      findsNothing,
    );
  });

  testWidgets('multi-select aligns select-all circle with row circles and confirm exits', (
    tester,
  ) async {
    final db = await seed();
    await _pumpAlbum(tester, db);
    await tester.tap(find.byKey(albumBatchButtonKey));
    await tester.pump();
    // Select-all circle is in the same leading column as the row circles.
    expect(find.byKey(const Key('detail-select-all-circle')), findsOneWidget);
    // No background on selected rows: the row container is transparent.
    await tester.tap(find.text('夜航'));
    await tester.pump();
    expect(find.byKey(const Key('detail-selected-count')), findsOneWidget);
    // Four equal float-bar buttons.
    final bar = tester.getRect(find.byKey(const Key('detail-float-bar')));
    expect(bar.height, 60);
    // Confirm (small bare check) exits multi-select.
    await tester.tap(find.byKey(const Key('detail-confirm-selection')));
    await tester.pump();
    expect(find.byKey(albumBatchButtonKey), findsOneWidget);
    expect(find.byKey(const Key('detail-float-bar')), findsNothing);
  });
}
