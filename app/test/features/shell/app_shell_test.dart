import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:drift/native.dart';
// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/app.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/library_repository.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/onboarding/data/permission_repository.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_engine.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/ui/player_disc_flight.dart';
import 'package:minusic/features/player/ui/player_page.dart';
import 'package:minusic/features/player/ui/vinyl_disc.dart';
import 'package:minusic/features/library/ui/track_edit_page.dart';
import 'package:minusic/shared/widgets/floating_nav_bar.dart';

import '../library/fixtures.dart';

class FakePermissionRepository implements AudioPermissionRepository {
  @override
  Future<PermissionSnapshot> status() async =>
      const PermissionSnapshot(AudioPermissionStatus.granted);

  @override
  Future<PermissionSnapshot> request() async =>
      const PermissionSnapshot(AudioPermissionStatus.granted);

  @override
  Future<bool> openSystemSettings() async => true;
}

class FakeLibraryRepository extends LibraryRepository {
  FakeLibraryRepository(this.tracks);

  final List<Track> tracks;

  @override
  Stream<List<Track>> watchTracks(TrackQuery query) => Stream.value(tracks);

  @override
  Future<List<Track>> loadTracks(TrackQuery query) async => tracks;

  @override
  Future<Track?> findTrackById(String trackId) async =>
      tracks.where((track) => track.id == trackId).firstOrNull;

  @override
  Stream<ScanProgress> scanAll(String requestId) => const Stream.empty();

  @override
  Stream<ScanProgress> importSaf(String requestId, List<String> uris) => const Stream.empty();

  @override
  Stream<ScanProgress> retryFailures(String requestId, List<String> uris) => const Stream.empty();

  @override
  Future<List<String>> pickAudioFiles() async => const [];

  @override
  Future<String?> pickAudioDirectory() async => null;

  @override
  Future<void> cancelScan(String requestId) async {}

  @override
  Future<void> setSourceAvailability(String sourceId, String status) async {}

  @override
  Future<bool> hasTracks() async => tracks.isNotEmpty;

  @override
  Stream<String> watchChanges() => const Stream.empty();
}

class FakeFavoriteRepository implements FavoriteRepository {
  final _controllers = <String, StreamController<bool>>{};
  final values = <String, bool>{};

  @override
  Stream<bool> watchFavorite(String trackId) {
    final controller = _controllers.putIfAbsent(
      trackId,
      () => StreamController<bool>.broadcast(sync: true),
    );
    controller.add(values[trackId] ?? false);
    return controller.stream;
  }

  final addedAtMap = <String, DateTime>{};

  @override
  Future<bool> setFavorite(String trackId, bool favorite, {DateTime? addedAt}) async {
    values[trackId] = favorite;
    if (favorite) addedAtMap[trackId] = addedAt ?? DateTime.now();
    _controllers[trackId]?.add(favorite);
    return favorite;
  }

  @override
  Future<DateTime?> favoriteAddedAt(String trackId) async => addedAtMap[trackId];

  @override
  Future<bool> toggleFavorite(String trackId) => setFavorite(trackId, !(values[trackId] ?? false));

  @override
  Stream<Set<String>> watchFavoriteIds() =>
      Stream.value(values.entries.where((entry) => entry.value).map((entry) => entry.key).toSet());

  @override
  Stream<List<FavoriteEntry>> watchFavoriteTracks({int limit = 500}) => Stream.value(const []);

  @override
  Future<int> count() async => values.values.where((value) => value).length;

  Future<void> dispose() async {
    for (final controller in _controllers.values) {
      await controller.close();
    }
  }
}

class FakePlaylistRepository implements PlaylistRepository {
  final playlists = <PlaylistSummary>[];
  final added = <(String, String)>[];
  final _items = <String, List<PlaylistItemView>>{};

  @override
  Stream<List<PlaylistSummary>> watchPlaylists() => Stream.value(List.of(playlists));

  @override
  Future<String> createPlaylist(String name) async {
    final id = 'playlist-${playlists.length + 1}';
    playlists.add(
      PlaylistSummary(
        id: id,
        name: name,
        itemCount: 0,
        updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
      ),
    );
    return id;
  }

  @override
  Future<String> addTrack(String playlistId, String trackId) async {
    added.add((playlistId, trackId));
    final index = playlists.indexWhere((item) => item.id == playlistId);
    if (index >= 0) {
      final old = playlists[index];
      playlists[index] = PlaylistSummary(
        id: old.id,
        name: old.name,
        itemCount: old.itemCount + 1,
        updatedAt: old.updatedAt,
        lastUsedAt: old.lastUsedAt,
      );
    }
    return 'item-${added.length}';
  }

  @override
  Stream<List<PlaylistItemView>> watchItems(String playlistId) =>
      Stream.value(_items[playlistId] ?? const []);

  @override
  Stream<int> watchItemCount(String playlistId) => Stream.value(_items[playlistId]?.length ?? 0);

  @override
  Future<int> count() async => playlists.length;

  @override
  Future<void> renamePlaylist(String playlistId, String name) async {}

  @override
  Future<void> deletePlaylist(String playlistId) async {
    playlists.removeWhere((item) => item.id == playlistId);
    _items.remove(playlistId);
  }

  @override
  Future<RemovedPlaylistItem> removeItem(String itemId) async {
    for (final entry in _items.entries) {
      final index = entry.value.indexWhere((item) => item.itemId == itemId);
      if (index >= 0) {
        final item = entry.value.removeAt(index);
        return RemovedPlaylistItem(
          itemId: item.itemId,
          playlistId: item.playlistId,
          trackId: item.trackId,
          position: item.position,
        );
      }
    }
    throw StateError('not_found');
  }

  @override
  Future<void> restoreItem(RemovedPlaylistItem removed) async {}

  @override
  Future<void> moveItem(String itemId, int targetPosition) async {}

  @override
  Future<void> moveItemBefore(String itemId, String? beforeItemId) async {}
}

class FakePlaybackEngine implements PlaybackEngine {
  FakePlaybackEngine(this.snapshot, {this.currentTrack});

  @override
  Future<PlaybackSnapshot> play(String requestId, String trackId, TrackQuery sourceQuery) async {
    commands.add('play:$trackId');
    playedStartIds.add(trackId);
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
    playedStartIds.add(trackId);
    playedTrackLists.add(List<Track>.unmodifiable(tracks));
    return snapshot;
  }

  final _events = StreamController<PlaybackSnapshot>.broadcast(sync: true);
  final List<String> commands = [];
  final List<String> playedStartIds = [];
  final List<List<Track>> playedTrackLists = [];
  @override
  PlaybackSnapshot snapshot;
  @override
  Track? currentTrack;

  @override
  Stream<PlaybackSnapshot> watchSnapshot() => _events.stream;

  void emit(PlaybackSnapshot next) {
    snapshot = next;
    _events.add(next);
  }

  @override
  Future<PlaybackSnapshot> togglePlayPause(String requestId) async {
    commands.add('toggle:$requestId');
    final playing = snapshot.status != PlaybackStatus.playing;
    emit(
      snapshot.copyWith(
        requestId: requestId,
        status: playing ? PlaybackStatus.playing : PlaybackStatus.paused,
      ),
    );
    return snapshot;
  }

  @override
  Future<QueueEditResult> queueNext(String trackId) async {
    commands.add('queueNext:$trackId');
    return const QueueEditResult(entryId: 'manual:1', queueVersion: 1);
  }

  @override
  Future<QueueEditResult> appendQueue(String trackId) async {
    commands.add('append:$trackId');
    return const QueueEditResult(entryId: 'manual:2', queueVersion: 1);
  }

  @override
  Future<QueueEditResult?> undoQueueEdit(String entryId) async {
    commands.add('undoQueue:$entryId');
    return const QueueEditResult(entryId: 'manual:1', queueVersion: 2);
  }

  @override
  Future<PlaybackSnapshot> next(String requestId) async {
    commands.add('next:$requestId');
    return snapshot;
  }

  @override
  Future<PlaybackSnapshot> previous(String requestId) async {
    commands.add('previous:$requestId');
    return snapshot;
  }

  @override
  Future<PlaybackSnapshot> seek(String requestId, int positionMs) async {
    commands.add('seek:$requestId:$positionMs');
    emit(snapshot.copyWith(requestId: requestId, positionMs: positionMs));
    return snapshot;
  }

  @override
  Future<PlaybackSnapshot> setMode(String requestId, PlaybackMode mode) async {
    commands.add('mode:$requestId:${mode.name}');
    emit(snapshot.copyWith(requestId: requestId, mode: mode));
    return snapshot;
  }

  @override
  Future<PlaybackSnapshot> retryCurrent(String requestId) async {
    commands.add('retry:$requestId');
    emit(snapshot.copyWith(requestId: requestId, status: PlaybackStatus.paused, error: null));
    return snapshot;
  }

  Future<void> dispose() => _events.close();
}

Track testTrack({String id = 'track-1', String title = '测试歌曲'}) {
  return Track(
    id: id,
    title: title,
    artistName: '测试歌手',
    uri: 'content://audio/$id',
    availability: 'available',
    durationMs: 297000,
    genres: const ['流行'],
  );
}

Future<ProviderContainer> pumpShell(
  WidgetTester tester, {
  required FakePlaybackEngine engine,
  FakeFavoriteRepository? favorites,
  FakePlaylistRepository? playlists,
  List<Track>? tracks,
  bool reducedMotion = false,
}) async {
  final database = AppDatabase.forTest(NativeDatabase.memory());
  addTearDown(database.close);
  final favoriteRepository = favorites ?? FakeFavoriteRepository();
  addTearDown(favoriteRepository.dispose);
  addTearDown(engine.dispose);
  if (reducedMotion) {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(database),
      audioPermissionRepositoryProvider.overrideWithValue(FakePermissionRepository()),
      libraryRepositoryProvider.overrideWithValue(FakeLibraryRepository(tracks ?? [testTrack()])),
      favoriteRepositoryProvider.overrideWithValue(favoriteRepository),
      playlistRepositoryProvider.overrideWithValue(playlists ?? FakePlaylistRepository()),
      playbackEngineProvider.overrideWith((ref) async => engine),
    ],
  );
  addTearDown(container.dispose);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MinusicApp(localeOverride: Locale('zh')),
    ),
  );
  await settle(tester);
  return container;
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> goTo(WidgetTester tester, String path) async {
  final context = tester.element(find.byType(Scaffold).first);
  GoRouter.of(context).go(path);
  await settle(tester);
}

void main() {
  testWidgets('library home keeps genre filters behind the genres entry', (tester) async {
    await pumpShell(tester, engine: FakePlaybackEngine(const PlaybackSnapshot()));

    expect(find.text('全部歌曲'), findsOneWidget);
    expect(find.byIcon(Icons.category_outlined), findsOneWidget);
    expect(find.byType(FilterChip), findsNothing);
  });

  testWidgets('tabbar matches prototype shell, half-exposed disc and icon-only slots', (
    tester,
  ) async {
    await pumpShell(
      tester,
      engine: FakePlaybackEngine(
        PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.paused),
        currentTrack: testTrack(),
      ),
    );

    expect(find.text('音乐'), findsNothing);
    expect(find.text('我的'), findsNothing);
    final libraryCenter = tester.getRect(find.byKey(navCenterKey));
    final libraryShell = tester.getRect(find.byKey(navShellKey));
    expect(libraryShell.width, 208);
    expect(libraryShell.height, 62);
    expect(libraryCenter.width, 56);
    expect(libraryCenter.height, 56);
    expect(libraryCenter.top, libraryShell.top - 28);
    expect(libraryCenter.center.dx, libraryShell.center.dx);

    final left = tester.getRect(find.byKey(navLeftKey));
    final right = tester.getRect(find.byKey(navRightKey));
    expect(left.left - libraryShell.left, 8);
    expect(left.top - libraryShell.top, 7);
    expect(left.width, 56);
    expect(left.height, 48);
    expect(libraryShell.right - right.right, 8);
    expect(right.top - libraryShell.top, 7);
    expect(tester.getRect(find.byKey(navLeftCapsuleKey)).size, const Size(44, 34));
    expect(tester.getRect(find.byKey(navRightCapsuleKey)).size, const Size(44, 34));

    BoxDecoration capsule(Key key) =>
        tester.widget<AnimatedContainer>(find.byKey(key)).decoration! as BoxDecoration;
    expect(capsule(navLeftCapsuleKey).color, AppColors.light.accent);
    expect(capsule(navRightCapsuleKey).color, Colors.transparent);
    expect(tester.getSemantics(find.byKey(navLeftKey)).label, '音乐');
    expect(tester.getSemantics(find.byKey(navRightKey)).label, '我的');

    await goTo(tester, '/mine');
    expect(tester.getRect(find.byKey(navCenterKey)), libraryCenter);
    expect(tester.getRect(find.byKey(navShellKey)), libraryShell);
    expect(capsule(navLeftCapsuleKey).color, Colors.transparent);
    expect(capsule(navRightCapsuleKey).color, AppColors.light.accent);
  });

  testWidgets(
    'paused mini disc starts playback, enters player and becomes a solid play/pause button',
    (tester) async {
      final engine = FakePlaybackEngine(
        PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.paused),
        currentTrack: testTrack(),
      );
      await pumpShell(tester, engine: engine);
      final before = tester.getRect(find.byKey(navCenterKey));

      await tester.tap(find.byKey(navCenterKey));
      await settle(tester);

      expect(find.byType(PlayerPage), findsOneWidget);
      expect(tester.getRect(find.byKey(navCenterKey)), before);
      expect(tester.widget<AnimatedOpacity>(find.byKey(navTabbarLayerKey)).opacity, 0);
      expect(find.bySemanticsLabel('音乐'), findsNothing);
      expect(find.bySemanticsLabel('我的'), findsNothing);
      expect(engine.commands.where((command) => command.startsWith('toggle:')), hasLength(1));
      expect(engine.snapshot.status, PlaybackStatus.playing);

      // Player mode has no mini vinyl: only a solid accent play/pause button.
      expect(find.byKey(navPlayerButtonKey), findsOneWidget);
      expect(find.byKey(navDiscSurfaceKey), findsNothing);
      expect(find.byKey(navDiscProgressKey), findsNothing);
      expect(find.byKey(navDiscCoverKey), findsNothing);
      final button = tester.widget<AnimatedContainer>(find.byKey(navPlayerButtonKey));
      expect((button.decoration! as BoxDecoration).color, AppColors.light.accent);
      expect(tester.getSize(find.byKey(navPlayerButtonKey)), const Size(56, 56));
      expect(tester.getSemantics(find.byKey(navCenterKey)).label, '暂停测试歌曲');
    },
  );

  testWidgets('the protruding upper half of the mini disc is tappable', (tester) async {
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.playing),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine);
    final center = tester.getCenter(find.byKey(navCenterKey));

    await tester.tapAt(center + const Offset(0, -20));
    await settle(tester);

    expect(find.byType(PlayerPage), findsOneWidget);
    expect(find.byKey(navPlayerButtonKey), findsOneWidget);
    expect(engine.commands, isEmpty);
  });

  testWidgets('tapping a playing mini disc flies and enlarges it into the player big disc', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.playing),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine);
    final source = tester.getRect(find.byKey(navCenterKey));

    await tester.tap(find.byKey(navCenterKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump(const Duration(milliseconds: 80));

    expect(find.byKey(navDiscFlightKey), findsOneWidget);
    final early = tester.getRect(find.byKey(navDiscFlightKey));
    expect(early.width, greaterThan(source.width));
    expect(find.byKey(navPlayerButtonKey), findsOneWidget);
    expect(find.byKey(navDiscSurfaceKey), findsNothing);
    expect(engine.commands, isEmpty);

    await tester.pump(const Duration(milliseconds: 120));
    final mid = tester.getRect(find.byKey(navDiscFlightKey));
    expect(mid.width, greaterThan(early.width));
    expect(mid.center.dy, lessThan(early.center.dy));

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.byKey(navDiscFlightKey), findsNothing);
    expect(find.byType(PlayerPage), findsOneWidget);
    final bigDisc = tester.getRect(find.byKey(vinylDiscKey));
    expect(mid.width, lessThan(bigDisc.width));
    expect(find.byKey(navPlayerButtonKey), findsOneWidget);
    expect(find.byKey(navDiscSurfaceKey), findsNothing);
  });

  testWidgets('reduced motion skips the disc flight and reveals the big disc immediately', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.playing),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine, reducedMotion: true);

    await tester.tap(find.byKey(navCenterKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.byKey(navDiscFlightKey), findsNothing);
    expect(find.byType(PlayerPage), findsOneWidget);
    expect(find.byKey(vinylDiscKey), findsOneWidget);
    expect(find.byKey(navPlayerButtonKey), findsOneWidget);
  });

  testWidgets('player controls and progress use the approved spacing', (tester) async {
    await pumpShell(
      tester,
      engine: FakePlaybackEngine(
        PlaybackSnapshot(
          currentTrackId: 'track-1',
          status: PlaybackStatus.playing,
          positionMs: 112000,
          durationMs: 297000,
        ),
        currentTrack: testTrack(),
      ),
    );
    await goTo(tester, '/library/player');

    expect(find.text('1:52'), findsOneWidget);
    expect(find.text('4:57'), findsOneWidget);
    final progressToMiniVinyl =
        tester.getRect(find.byKey(navCenterKey)).top -
        tester.getRect(find.byKey(playerTimeRowKey)).bottom;
    expect(progressToMiniVinyl, inInclusiveRange(8, 32));
    expect(find.byKey(const Key('plus-ten')), findsNothing);
    expect(find.byKey(const Key('minus-ten')), findsNothing);
  });

  testWidgets('the single mode button cycles all four approved modes', (tester) async {
    await pumpShell(
      tester,
      engine: FakePlaybackEngine(
        PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.paused),
        currentTrack: testTrack(),
      ),
    );
    await goTo(tester, '/library/player');

    for (final label in ['顺序播放', '随机播放', '列表循环', '单曲循环']) {
      expect(tester.getSemantics(find.byKey(playerModeKey)).label, contains(label));
      await tester.tap(find.byKey(playerModeKey));
      await settle(tester);
    }
    expect(tester.getSemantics(find.byKey(playerModeKey)).label, contains('顺序播放'));
  });

  testWidgets('more menu adds a playlist and exposes track information', (tester) async {
    final playlists = FakePlaylistRepository();
    await pumpShell(
      tester,
      engine: FakePlaybackEngine(
        PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.paused),
        currentTrack: testTrack(),
      ),
      playlists: playlists,
    );
    await goTo(tester, '/library/player');

    await tester.tap(find.byKey(playerMoreKey));
    await settle(tester);
    expect(find.text('加入歌单'), findsOneWidget);
    expect(find.text('歌曲信息'), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);

    await tester.tap(find.text('加入歌单'));
    await settle(tester);
    expect(find.text('还没有歌单，先新建一个'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '通勤');
    await tester.tap(find.text('创建'));
    await settle(tester);

    expect(playlists.added, [('playlist-1', 'track-1')]);
    expect(find.text('已加入歌单《通勤》'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('favorite uses inline feedback and undo restores the previous state', (tester) async {
    final favorites = FakeFavoriteRepository();
    await pumpShell(
      tester,
      engine: FakePlaybackEngine(
        PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.paused),
        currentTrack: testTrack(),
      ),
      favorites: favorites,
    );
    await goTo(tester, '/library/player');

    await tester.tap(find.byKey(playerFavoriteKey));
    await settle(tester);
    expect(favorites.values['track-1'], isTrue);
    expect(find.text('已收藏《测试歌曲》'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    await tester.tap(find.text('撤销'));
    await settle(tester);
    expect(favorites.values['track-1'], isFalse);
    expect(find.text('已撤销上一项操作'), findsOneWidget);
  });

  testWidgets('detail routes show only the floating disc and tapping it opens the player', (
    tester,
  ) async {
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(
        currentTrackId: 'track-1',
        status: PlaybackStatus.playing,
        durationMs: 10000,
        positionMs: 2500,
      ),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine);
    await goTo(tester, '/library/tracks/track-1');

    expect(tester.widget<AnimatedOpacity>(find.byKey(navTabbarLayerKey)).opacity, 0);
    expect(find.bySemanticsLabel('音乐'), findsNothing);
    expect(find.bySemanticsLabel('我的'), findsNothing);
    expect(find.byKey(navCenterKey), findsOneWidget);
    expect(tester.widget<AnimatedOpacity>(find.byKey(navDiscCoverKey)).opacity, 1);
    expect(
      (tester.widget<AnimatedContainer>(find.byKey(navDiscSurfaceKey)).decoration! as BoxDecoration)
          .color,
      AppColors.light.vinyl,
    );

    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);
    expect(find.byType(PlayerPage), findsOneWidget);
    expect(engine.commands, isEmpty);
  });

  testWidgets('playback errors and device loss use inline recovery instead of a toast', (
    tester,
  ) async {
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(
        currentTrackId: 'track-1',
        status: PlaybackStatus.error,
        error: 'decode_failed',
      ),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine);
    await goTo(tester, '/library/player');

    expect(find.text('音频暂时无法播放'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    await tester.tap(find.text('重试'));
    await settle(tester);
    expect(engine.commands.any((command) => command.startsWith('retry:')), isTrue);

    engine.emit(engine.snapshot.copyWith(status: PlaybackStatus.deviceLost, error: 'device_lost'));
    await settle(tester);
    expect(find.text('输出设备已断开，播放已暂停'), findsOneWidget);
    await tester.tap(find.text('继续播放'));
    await settle(tester);
    expect(engine.commands.any((command) => command.startsWith('toggle:')), isTrue);
  });

  testWidgets('reduced motion keeps the vinyl still but preserves controls', (tester) async {
    await pumpShell(
      tester,
      engine: FakePlaybackEngine(
        PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.playing),
        currentTrack: testTrack(),
      ),
      reducedMotion: true,
    );
    await goTo(tester, '/library/player');

    final first = tester.widget<Transform>(find.byKey(vinylDiscRotorKey)).transform;
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<Transform>(find.byKey(vinylDiscRotorKey)).transform, first);
    expect(find.byKey(navCenterKey), findsOneWidget);
    expect(find.byKey(navPlayerButtonKey), findsOneWidget);
  });

  testWidgets('branch state survives navigating to the player and back', (tester) async {
    final tracks = List.generate(20, (index) => testTrack(id: 'track-$index', title: '歌曲 $index'));
    await pumpShell(
      tester,
      tracks: tracks,
      engine: FakePlaybackEngine(
        PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.paused),
        currentTrack: tracks.first,
      ),
    );

    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await settle(tester);
    final state = tester.state<ScrollableState>(find.byType(Scrollable).first);
    expect(state.context.size?.height, greaterThan(0));

    await goTo(tester, '/library/player');
    await goTo(tester, '/library');
    final restored = tester.state<ScrollableState>(find.byType(Scrollable).first);
    expect(restored.position.pixels, greaterThan(0));
  });

  for (final width in [360.0, 390.0, 480.0]) {
    testWidgets('player fits ${width.toInt()}dp at normal text scale', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await pumpShell(
        tester,
        engine: FakePlaybackEngine(
          PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.paused),
          currentTrack: testTrack(),
        ),
      );
      await goTo(tester, '/library/player');
      expect(tester.takeException(), isNull);
      expect(find.byKey(playerTimeRowKey), findsOneWidget);
    });

    testWidgets('player fits ${width.toInt()}dp at 2.0x text scale', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpShell(
        tester,
        engine: FakePlaybackEngine(
          PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.paused),
          currentTrack: testTrack(),
        ),
      );
      await goTo(tester, '/library/player');
      expect(tester.takeException(), isNull);
      expect(find.byKey(playerTimeRowKey), findsOneWidget);
    });
  }

  testWidgets('rapid center taps produce unique latest-intent requests', (tester) async {
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.paused),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine);
    await goTo(tester, '/library/player');

    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byKey(navCenterKey));
      await tester.pump();
    }
    await settle(tester);
    final toggles = engine.commands.where((command) => command.startsWith('toggle:')).toList();
    expect(toggles, hasLength(5));
    expect(toggles.toSet(), hasLength(5));
    expect(engine.snapshot.status, PlaybackStatus.playing);
  });

  testWidgets('navigation semantics describe every action and current state', (tester) async {
    await pumpShell(
      tester,
      engine: FakePlaybackEngine(
        PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.playing),
        currentTrack: testTrack(),
      ),
    );
    expect(tester.getSemantics(find.byKey(navCenterKey)).label, contains('当前播放'));
    expect(tester.getSemantics(find.byKey(navLeftKey)).label, '音乐');
    expect(tester.getSemantics(find.byKey(navRightKey)).label, '我的');
    expect(
      tester.getSemantics(find.byKey(navLeftKey)).getSemanticsData().flagsCollection.isSelected,
      Tristate.isTrue,
    );
    expect(
      tester.getSemantics(find.byKey(navRightKey)).getSemanticsData().flagsCollection.isSelected,
      Tristate.isFalse,
    );

    await goTo(tester, '/library/player');
    expect(find.bySemanticsLabel('音乐'), findsNothing);
    expect(find.bySemanticsLabel('我的'), findsNothing);
    expect(find.bySemanticsLabel('上一首'), findsNothing);
    expect(find.bySemanticsLabel('下一首'), findsNothing);
    expect(tester.getSemantics(find.byKey(navCenterKey)).label, '暂停测试歌曲');
  });

  testWidgets('reversing the player transition mid-flight lands on library', (tester) async {
    await pumpShell(
      tester,
      engine: FakePlaybackEngine(
        PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.paused),
        currentTrack: testTrack(),
      ),
    );
    await tester.tap(find.byKey(navCenterKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    GoRouter.of(tester.element(find.byType(PlayerPage))).pop();
    await settle(tester);

    expect(find.text('全部歌曲'), findsOneWidget);
    expect(find.byKey(navCenterKey), findsOneWidget);
    expect(find.byType(PlayerPage), findsNothing);
  });

  testWidgets('favorite feedback survives later position updates', (tester) async {
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(
        currentTrackId: 'track-1',
        status: PlaybackStatus.playing,
        positionMs: 1000,
        durationMs: 297000,
      ),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine);
    await goTo(tester, '/library/player');

    await tester.tap(find.byKey(playerFavoriteKey));
    await settle(tester);
    expect(find.text('已收藏《测试歌曲》'), findsOneWidget);

    engine.emit(engine.snapshot.copyWith(positionMs: 5000));
    await settle(tester);
    expect(find.text('已收藏《测试歌曲》'), findsOneWidget);
    expect(find.text('撤销'), findsOneWidget);
  });

  testWidgets('360x640 at 2.0x survives feedback and a playback error', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpShell(
      tester,
      engine: FakePlaybackEngine(
        PlaybackSnapshot(
          currentTrackId: 'track-1',
          status: PlaybackStatus.error,
          error: 'decode_failed',
        ),
        currentTrack: testTrack(),
      ),
    );
    await goTo(tester, '/library/player');
    await tester.ensureVisible(find.byKey(playerFavoriteKey));
    await settle(tester);
    await tester.tap(find.byKey(playerFavoriteKey));
    await settle(tester);
    expect(find.text('已收藏《测试歌曲》'), findsOneWidget);
    expect(find.text('音频暂时无法播放'), findsOneWidget);
    await tester.ensureVisible(find.byKey(playerTimeRowKey));
    await settle(tester);
    expect(find.byKey(playerTimeRowKey), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty library opens the empty player without starting playback', (tester) async {
    final engine = FakePlaybackEngine(const PlaybackSnapshot());
    await pumpShell(tester, tracks: const [], engine: engine);
    expect(tester.getSemantics(find.byKey(navCenterKey)).label, '播放全部音乐');
    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);
    expect(find.text('正在播放'), findsOneWidget);
    expect(find.text('尚未选择歌曲，点按打开正在播放'), findsOneWidget);
    expect(engine.commands, isEmpty);
  });

  testWidgets('cold disc starts all music in library order and opens the player', (tester) async {
    final tracks = [
      testTrack(id: 'track-1', title: '第一首'),
      testTrack(id: 'track-2', title: '第二首'),
      testTrack(id: 'track-3', title: '第三首'),
    ];
    final engine = FakePlaybackEngine(const PlaybackSnapshot());
    await pumpShell(tester, engine: engine, tracks: tracks);

    expect(tester.getSemantics(find.byKey(navCenterKey)).label, '播放全部音乐');
    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);

    expect(engine.playedStartIds, ['track-1']);
    expect(engine.playedTrackLists.single.map((track) => track.id).toList(), [
      'track-1',
      'track-2',
      'track-3',
    ]);
    expect(find.byType(PlayerPage), findsOneWidget);
  });

  testWidgets('cold disc in shuffle mode leads with a random track and keeps every track', (
    tester,
  ) async {
    final tracks = [for (var i = 0; i < 6; i++) testTrack(id: 'track-$i', title: '歌曲 $i')];
    final engine = FakePlaybackEngine(const PlaybackSnapshot(mode: PlaybackMode.shuffle));
    await pumpShell(tester, engine: engine, tracks: tracks);

    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);

    final queued = engine.playedTrackLists.single;
    expect(queued, hasLength(tracks.length));
    expect(queued.map((track) => track.id).toSet(), tracks.map((track) => track.id).toSet());
    expect(engine.playedStartIds.single, queued.first.id);
    expect(find.byType(PlayerPage), findsOneWidget);
  });

  testWidgets('cold disc on a detail page starts all music and opens the player', (tester) async {
    final tracks = [for (var i = 0; i < 3; i++) testTrack(id: 'track-$i', title: '歌曲 $i')];
    final engine = FakePlaybackEngine(const PlaybackSnapshot());
    await pumpShell(tester, engine: engine, tracks: tracks);
    await goTo(tester, '/library/tracks/track-0');

    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);

    expect(engine.playedTrackLists.single, hasLength(3));
    expect(engine.playedStartIds, ['track-0']);
    expect(find.byType(PlayerPage), findsOneWidget);
  });

  testWidgets('playing session opens the player from library, mine and detail without pausing', (
    tester,
  ) async {
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.playing),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine);

    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);
    expect(find.byType(PlayerPage), findsOneWidget);
    expect(engine.commands, isEmpty);

    GoRouter.of(tester.element(find.byType(PlayerPage))).pop();
    await settle(tester);
    await goTo(tester, '/mine');
    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);
    expect(find.byType(PlayerPage), findsOneWidget);
    expect(engine.commands, isEmpty);

    GoRouter.of(tester.element(find.byType(PlayerPage))).pop();
    await settle(tester);
    await goTo(tester, '/library/tracks/track-1');
    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);
    expect(find.byType(PlayerPage), findsOneWidget);
    expect(engine.commands, isEmpty);
  });

  testWidgets('paused current track resumes playing while the player opens', (tester) async {
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.paused),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine);
    await goTo(tester, '/library/tracks/track-1');

    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);

    expect(find.byType(PlayerPage), findsOneWidget);
    expect(engine.commands.where((command) => command.startsWith('toggle:')), hasLength(1));
    expect(engine.snapshot.status, PlaybackStatus.playing);
    expect(tester.getSemantics(find.byKey(navCenterKey)).label, '暂停测试歌曲');
  });

  testWidgets('disc on the player page toggles play and pause', (tester) async {
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.playing),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine);
    await goTo(tester, '/library/player');

    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);

    expect(engine.commands.where((command) => command.startsWith('toggle:')), hasLength(1));
    expect(engine.snapshot.status, PlaybackStatus.paused);
    expect(find.byType(PlayerPage), findsOneWidget);
    expect(find.byKey(navPlayerButtonKey), findsOneWidget);
    expect(tester.getSemantics(find.byKey(navCenterKey)).label, '播放测试歌曲');
  });

  testWidgets('double tapping the cold disc starts playback only once', (tester) async {
    final tracks = [for (var i = 0; i < 3; i++) testTrack(id: 'track-$i', title: '歌曲 $i')];
    final engine = FakePlaybackEngine(const PlaybackSnapshot());
    await pumpShell(tester, engine: engine, tracks: tracks);

    await tester.tap(find.byKey(navCenterKey));
    await tester.pump();
    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);

    expect(engine.playedTrackLists, hasLength(1));
    expect(find.byType(PlayerPage), findsOneWidget);
  });

  testWidgets('center semantics expose a tap action', (tester) async {
    await pumpShell(
      tester,
      engine: FakePlaybackEngine(
        PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.paused),
        currentTrack: testTrack(),
      ),
    );
    final data = tester.getSemantics(find.byKey(navCenterKey)).getSemanticsData();
    expect(data.hasAction(SemanticsAction.tap), isTrue);
  });

  testWidgets('vinyl spins only while playing and freezes at its angle when paused', (
    tester,
  ) async {
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.playing),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine);
    Matrix4 rotation() => tester.widget<Transform>(find.byKey(vinylRotationKey)).transform;

    final playingAt = rotation();
    await tester.pump(const Duration(milliseconds: 500));
    expect(rotation(), isNot(equals(playingAt)));

    engine.emit(engine.snapshot.copyWith(status: PlaybackStatus.paused));
    await settle(tester);
    final pausedAt = rotation();
    await tester.pump(const Duration(milliseconds: 500));
    expect(rotation(), pausedAt);

    engine.emit(engine.snapshot.copyWith(status: PlaybackStatus.playing));
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 500));
    expect(rotation(), isNot(equals(pausedAt)));
  });

  testWidgets('slider preview updates the visible and semantic time', (tester) async {
    await pumpShell(
      tester,
      engine: FakePlaybackEngine(
        PlaybackSnapshot(
          currentTrackId: 'track-1',
          status: PlaybackStatus.paused,
          positionMs: 1000,
          durationMs: 297000,
        ),
        currentTrack: testTrack(),
      ),
    );
    await goTo(tester, '/library/player');
    final slider = tester.widget<Slider>(find.byType(Slider));
    slider.onChanged!(120000);
    await tester.pump();
    expect(find.text('2:00'), findsOneWidget);
    expect(find.bySemanticsLabel('播放进度，2:00，共4:57'), findsOneWidget);
  });

  testWidgets('double tapping the root center only pushes one player route', (tester) async {
    await pumpShell(
      tester,
      engine: FakePlaybackEngine(
        PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.paused),
        currentTrack: testTrack(),
      ),
    );
    await tester.tap(find.byKey(navCenterKey));
    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);
    expect(find.byType(PlayerPage), findsOneWidget);

    GoRouter.of(tester.element(find.byType(PlayerPage))).pop();
    await settle(tester);
    expect(find.text('全部歌曲'), findsOneWidget);
    expect(find.byType(PlayerPage), findsNothing);
  });

  testWidgets(
    'player redesign enlarges vinyl, uses regular two-line metadata and docks progress near mini vinyl',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpShell(
        tester,
        engine: FakePlaybackEngine(
          PlaybackSnapshot(
            currentTrackId: 'track-1',
            status: PlaybackStatus.playing,
            durationMs: 297000,
          ),
          currentTrack: testTrack(title: '月光航线'),
        ),
      );
      await goTo(tester, '/library/player');

      final discRect = tester.getRect(find.byKey(vinylDiscKey));
      final titleFinder = find.byKey(playerTitleKey);
      final artistFinder = find.byKey(playerArtistKey);
      final titleRect = tester.getRect(titleFinder);
      final artistRect = tester.getRect(artistFinder);
      final timeRect = tester.getRect(find.byKey(playerTimeRowKey));
      final miniVinylRect = tester.getRect(find.byKey(navCenterKey));
      final titleText = tester.widget<Text>(titleFinder);

      expect(discRect.width, greaterThanOrEqualTo(300));
      expect(titleText.style?.fontWeight, FontWeight.w400);
      expect(tester.widget<Text>(artistFinder).data, '测试歌手');
      expect(titleRect.top, greaterThanOrEqualTo(discRect.bottom));
      expect(artistRect.top, greaterThanOrEqualTo(titleRect.bottom));
      expect(artistRect.bottom, lessThan(timeRect.top));
      expect(timeRect.bottom, lessThan(miniVinylRect.top));
      expect(miniVinylRect.top - timeRect.bottom, inInclusiveRange(8, 32));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('player and track menus include song edit and route to the edit page', (
    tester,
  ) async {
    final container = await pumpShell(
      tester,
      engine: FakePlaybackEngine(
        PlaybackSnapshot(
          currentTrackId: 'track-1',
          status: PlaybackStatus.paused,
          durationMs: 297000,
        ),
        currentTrack: testTrack(),
      ),
    );
    await container
        .read(appDatabaseProvider)
        .libraryDao
        .upsertAudio(scannedAudio(identityKey: 'track-1', title: '测试歌曲', artist: '测试歌手'));

    await goTo(tester, '/library/player');
    await tester.tap(find.byKey(playerMoreKey));
    await settle(tester);
    expect(find.text('编辑歌曲'), findsOneWidget);
    await tester.tap(find.text('编辑歌曲'));
    await settle(tester);
    expect(find.byType(TrackEditPage), findsOneWidget);

    GoRouter.of(tester.element(find.byType(TrackEditPage))).pop();
    await settle(tester);
    await goTo(tester, '/library');
    await tester.tap(find.byTooltip('更多歌曲操作').first);
    await settle(tester);
    expect(find.text('编辑歌曲'), findsOneWidget);
  });
}
