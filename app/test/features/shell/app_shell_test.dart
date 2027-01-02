import 'package:minusic/features/player/ui/lock_player.dart';
import 'package:flutter/services.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';
import 'package:minusic/features/settings/ui/settings_page.dart';
import 'package:minusic/features/player/data/media_mute.dart';

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui show Image;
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
import 'package:minusic/features/library/ui/cover_palette.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/features/onboarding/data/permission_repository.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_engine.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:holographic_ring/holographic_ring.dart';
import 'package:minusic/features/player/ui/player_ripple.dart';
import 'package:minusic/features/player/ui/ripple_settings.dart';
import 'package:minusic/features/player/ui/player_disc_flight.dart';
import 'package:minusic/features/player/ui/player_page.dart';
import 'package:minusic/features/player/ui/vinyl_disc.dart';
import 'package:minusic/features/library/ui/track_edit_page.dart';
import 'package:minusic/features/library/ui/track_info_page.dart';
import 'package:minusic/shared/widgets/floating_nav_bar.dart';
import 'package:minusic/shared/widgets/track_tile.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/buttons.dart';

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
  @override
  Future<void> addTracks(String playlistId, List<String> trackIds) async {
    for (final id in trackIds) {
      await addTrack(playlistId, id);
    }
  }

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

  final queueEntries = <QueueEntry>[];
  var failJump = false;
  @override
  QueueSnapshot get queueSnapshot => QueueSnapshot(
    source: List.of(queueEntries),
    originalSource: List.of(queueEntries),
    manual: const [],
    current: queueEntries.where((e) => e.entryId == snapshot.currentEntryId).firstOrNull,
    sourceCursor: queueEntries.indexWhere((e) => e.entryId == snapshot.currentEntryId),
    manualSerial: 0,
    mode: snapshot.mode,
    version: snapshot.queueVersion,
  );
  @override
  String? get currentEntryId => snapshot.currentEntryId;
  @override
  Future<PlaybackSnapshot> playExplicit(String requestId) async {
    commands.add('playExplicit');
    if (snapshot.status != PlaybackStatus.playing) {
      emit(snapshot.copyWith(status: PlaybackStatus.playing));
    }
    return snapshot;
  }

  @override
  Future<PlaybackSnapshot> pauseExplicit(String requestId) async {
    commands.add('pauseExplicit');
    if (snapshot.status == PlaybackStatus.playing) {
      emit(snapshot.copyWith(status: PlaybackStatus.paused));
    }
    return snapshot;
  }

  @override
  Future<PlaybackSnapshot> jumpToEntry(String requestId, String entryId) async {
    commands.add('jump:$entryId');
    if (failJump) return snapshot;
    final entry = queueEntries.firstWhere((e) => e.entryId == entryId);
    currentTrack = entry.track;
    emit(
      snapshot.copyWith(
        currentTrackId: entry.track.id,
        currentEntryId: entryId,
        status: PlaybackStatus.playing,
      ),
    );
    return snapshot;
  }

  @override
  Future<QueueRemoveResult> removeQueueEntry(String requestId, String entryId) async {
    commands.add('remove:$entryId');
    final index = queueEntries.indexWhere((e) => e.entryId == entryId);
    if (index < 0) {
      return QueueRemoveResult(removed: false, removedCurrent: false, snapshot: snapshot);
    }
    final removedCurrent = snapshot.currentEntryId == entryId;
    queueEntries.removeAt(index);
    if (removedCurrent && queueEntries.isNotEmpty) {
      final successor = queueEntries[index.clamp(0, queueEntries.length - 1)];
      currentTrack = successor.track;
      emit(
        snapshot.copyWith(
          currentTrackId: successor.track.id,
          currentEntryId: successor.entryId,
          status: snapshot.status,
        ),
      );
    } else {
      emit(snapshot.copyWith(queueVersion: snapshot.queueVersion + 1));
    }
    return QueueRemoveResult(removed: true, removedCurrent: removedCurrent, snapshot: snapshot);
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

Track testTrack({String id = 'track-1', String title = '测试歌曲', String? artworkRef}) {
  return Track(
    id: id,
    title: title,
    artistName: '测试歌手',
    uri: 'content://audio/$id',
    artworkRef: artworkRef,
    availability: 'available',
    durationMs: 297000,
  );
}

Future<ProviderContainer> pumpShell(
  WidgetTester tester, {
  required FakePlaybackEngine engine,
  FakeFavoriteRepository? favorites,
  FakePlaylistRepository? playlists,
  List<Track>? tracks,
  AppSettings? settings,
  bool reducedMotion = false,
  bool legacyVinyl = false,
  Map<String, ui.Image>? covers,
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
      if (settings != null) appSettingsProvider.overrideWith((ref) => Stream.value(settings)),
      if (legacyVinyl) legacyVinylProvider.overrideWithValue(true),
      if (covers != null) ...[
        playerCoverProvider.overrideWith((ref, path) async => covers[path]),
        playerPaletteProvider.overrideWith((ref, path) async => defaultAlbumPalette),
      ],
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

Future<void> platformEvent(
  WidgetTester tester,
  MethodChannel channel,
  String method, [
  Object? value,
]) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    channel.name,
    channel.codec.encodeMethodCall(MethodCall(method, value)),
    (_) {},
  );
  await settle(tester);
}

void main() {
  testWidgets('status bar restores the page style after leaving immersive routes', (tester) async {
    await pumpShell(tester, engine: FakePlaybackEngine(const PlaybackSnapshot()));
    await goTo(tester, '/library/settings');

    final settingsRegion = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find
          .ancestor(
            of: find.byType(SettingsPage),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          )
          .first,
    );
    expect(settingsRegion.value.statusBarIconBrightness, Brightness.dark);

    await goTo(tester, '/library/player');
    expect(find.byType(PlayerPage), findsOneWidget);
    await goTo(tester, '/library/settings');

    final restoredRegion = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find
          .ancestor(
            of: find.byType(SettingsPage),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          )
          .first,
    );
    expect(restoredRegion.value.statusBarIconBrightness, Brightness.dark);
  });

  testWidgets('lock surface limits controls and restores previous route', (tester) async {
    final engine = FakePlaybackEngine(
      const PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.playing),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine, settings: const AppSettings(lockScreenPlayer: true));
    expect(find.byKey(playerNextKey), findsNothing);
    await platformEvent(tester, lockPlayerChannel, 'locked', 1);
    expect(find.byKey(playerNextKey), findsOneWidget);
    for (final key in [playerQueueKey, playerMoreKey, playerFavoriteKey, playerBackKey]) {
      expect(find.byKey(key), findsNothing);
    }
    await tester.tap(find.byKey(playerNextKey));
    await settle(tester);
    expect(engine.commands.where((c) => c.startsWith('next:')), hasLength(1));
    await platformEvent(tester, lockPlayerChannel, 'unlocked');
    expect(find.byKey(playerNextKey), findsNothing);
    expect(find.byKey(navCenterKey), findsOneWidget);
  });
  testWidgets('media mute pauses exactly once when enabled', (tester) async {
    final engine = FakePlaybackEngine(
      const PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.playing),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine, settings: const AppSettings(pauseWhenMuted: true));
    await platformEvent(tester, mediaMuteChannel, 'muted');
    await platformEvent(tester, mediaMuteChannel, 'muted');
    expect(engine.commands.where((c) => c == 'pauseExplicit'), hasLength(1));
    expect(engine.snapshot.status, PlaybackStatus.paused);
  });

  testWidgets(
    'library home matches design: All Music title, full-width pinned search, no sort/icons',
    (tester) async {
      await pumpShell(tester, engine: FakePlaybackEngine(const PlaybackSnapshot()));

      expect(find.text('Minusic'), findsOneWidget);
      expect(find.text('所有音乐'), findsNothing);
      expect(find.byKey(librarySettingsKey), findsNothing);
      // No track-count row or duration seconds in library list rows.
      expect(find.textContaining('共 '), findsNothing);
      expect(find.byKey(libraryArtistsKey), findsNothing);
      expect(find.byIcon(Icons.category_outlined), findsNothing);
      expect(find.byType(FilterChip), findsNothing);
      // Sort row and header icon-only search/artist buttons removed.
      expect(find.byKey(librarySortKey), findsNothing);
      expect(find.text('按标题'), findsNothing);
      // Full-width 52dp search entry box exists in pinned header.
      expect(find.byKey(librarySearchKey), findsOneWidget);
      final searchRect = tester.getRect(find.byKey(librarySearchKey));
      expect(searchRect.height, 52);
      expect(searchRect.width, greaterThan(250));
    },
  );

  testWidgets('tabbar matches 204x58 plain capsule, -17dp disc and icon-only slots', (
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
    // No full-width radial halo above the disc: the capsule's own downward
    // NavShellPainter shadow is the only drop shadow behind the tab bar.
    expect(find.byKey(const Key('nav-gradient')), findsNothing);
    final shellPaint =
        tester.widget<CustomPaint>(find.byKey(navShellKey)).painter! as NavShellPainter;
    expect(shellPaint.shadowOffset, const Offset(0, 8));
    expect(shellPaint.shadowColor, const Color(0x1F243A36));
    expect(shellPaint.shadowSigma, 10);
    expect(libraryShell.width, 204);
    expect(libraryShell.height, 58);
    expect(libraryCenter.width, 56);
    expect(libraryCenter.height, 56);
    expect(libraryCenter.top, libraryShell.top - 17);
    expect(libraryCenter.center.dx, libraryShell.center.dx);

    final left = tester.getRect(find.byKey(navLeftKey));
    final right = tester.getRect(find.byKey(navRightKey));
    expect(left.left - libraryShell.left, 0);
    expect(left.top - libraryShell.top, 0);
    expect(left.width, 72);
    expect(left.height, 58);
    expect(libraryShell.right - right.right, 0);
    expect(right.top - libraryShell.top, 0);
    final activeBg = tester.getRect(find.byKey(navActiveBgKey));
    expect(activeBg.size, const Size(66, 52));
    expect(activeBg.left - libraryShell.left, 3);
    expect(activeBg.top - libraryShell.top, 3);
    final bgDecoration =
        tester.widget<DecoratedBox>(find.byKey(navActiveBgKey)).decoration as BoxDecoration;
    expect(
      bgDecoration.color,
      Color.lerp(const Color(0xFAFFFFFF), AppColors.light.accent, 0.13),
      reason: 'light derived bg exact value',
    );
    expect(tester.getSemantics(find.byKey(navLeftKey)).label, '音乐');
    expect(tester.getSemantics(find.byKey(navRightKey)).label, '我的');

    await goTo(tester, '/mine');
    expect(tester.getRect(find.byKey(navCenterKey)), libraryCenter);
    expect(tester.getRect(find.byKey(navShellKey)), libraryShell);
    final mineBg = tester.getRect(find.byKey(navActiveBgKey));
    expect(mineBg.size, const Size(66, 52));
    expect(libraryShell.right - mineBg.right, 3);
  });

  testWidgets('paused mini disc stays paused and moves into a single solid play button', (
    tester,
  ) async {
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.paused),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine);
    final before = tester.getRect(find.byKey(navCenterKey));

    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);

    expect(find.byType(PlayerPage), findsOneWidget);
    expect(tester.getCenter(find.byKey(navCenterKey)), before.center - const Offset(0, 48));
    expect(find.byType(FloatingNavBar), findsNothing);
    expect(find.bySemanticsLabel('音乐'), findsNothing);
    expect(find.bySemanticsLabel('我的'), findsNothing);
    expect(engine.commands, isEmpty);
    expect(engine.snapshot.status, PlaybackStatus.paused);

    // Player mode has no mini vinyl: only a solid accent play/pause button.
    expect(find.byKey(navPlayerButtonKey), findsOneWidget);
    expect(find.byKey(navDiscSurfaceKey), findsNothing);
    expect(find.byKey(navDiscProgressKey), findsNothing);
    expect(find.byKey(navDiscCoverKey), findsNothing);
    final button = tester.widget<AnimatedContainer>(find.byKey(navPlayerButtonKey));
    expect((button.decoration as BoxDecoration).color, AppColors.light.accent);
    expect(tester.getSize(find.byKey(navPlayerButtonKey)), const Size(68, 68));
    expect(tester.getSemantics(find.byKey(navCenterKey)).label, '播放测试歌曲');
  });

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

  testWidgets('only the play button toggles playback and the ripple fades both ways', (
    tester,
  ) async {
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.playing),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine);
    await tester.tap(find.byKey(navCenterKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byKey(navDiscFlightKey), findsOneWidget);
    await settle(tester);
    HolographicRing ring() => tester.widget<HolographicRing>(find.byType(HolographicRing));
    expect(find.byType(VinylDisc), findsNothing);
    expect(ring().style, HolographicRingStyle.waterRipple);
    expect(ring().rhythmMode, HolographicRhythmMode.beatWave);
    expect(ring().rhythm, isNotNull);
    expect(ring().isAnimating, isTrue);
    expect(ring().onTap, isNull);
    expect(ring().waterRipple.tapRipple, isTrue);
    expect(find.byKey(holographicRingPaintKey).hitTestable(), findsOneWidget);
    final stage = find.byType(PlayerRipple);
    final cover = find.byKey(const ValueKey('cover-track-1'));
    await tester.tapAt(tester.getCenter(stage));
    await settle(tester);
    expect(engine.commands, isEmpty);
    expect(ring().isAnimating, isTrue);

    double opacity() => tester
        .widget<Opacity>(find.descendant(of: stage, matching: find.byType(Opacity)).first)
        .opacity;
    for (final playing in [false, true]) {
      await tester.tap(find.byKey(playerPlayKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(opacity(), inExclusiveRange(0, 1));
      await tester.pump(const Duration(milliseconds: 400));
      expect(opacity(), closeTo(.5, .02));
      await tester.pump(const Duration(milliseconds: 450));
      expect(opacity(), inExclusiveRange(0, 1));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(HolographicRing), playing ? findsOneWidget : findsNothing);
      if (playing) expect(opacity(), 1);
      await settle(tester);
      expect(find.byType(HolographicRing), playing ? findsOneWidget : findsNothing);
      expect(cover, findsOneWidget);
      await tester.tapAt(tester.getCenter(stage));
      await settle(tester);
      expect(engine.snapshot.status, playing ? PlaybackStatus.playing : PlaybackStatus.paused);
    }
    expect(engine.commands.where((c) => c.startsWith('toggle:')), hasLength(2));
  });

  testWidgets('ripple fits the width and centers between header and slider', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpShell(
      tester,
      engine: FakePlaybackEngine(
        PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.playing),
        currentTrack: testTrack(),
      ),
    );
    await goTo(tester, '/library/player');
    for (final size in [const Size(320, 800), const Size(430, 932), const Size(390, 630)]) {
      tester.view.physicalSize = size;
      await settle(tester);
      final ring = tester.getRect(find.byKey(holographicRingKey));
      final top = tester.getBottomLeft(find.byKey(playerBackKey)).dy;
      final bottom = tester.getTopLeft(find.byType(Slider)).dy;
      expect(ring.center.dy, closeTo((top + bottom) / 2, 1));
      expect(ring.center.dx, closeTo(size.width / 2, .1));
      expect(ring.bottom, lessThanOrEqualTo(tester.getTopLeft(find.byKey(playerTitleKey)).dy - 9));
      expect(ring.left, greaterThanOrEqualTo(10));
      if (size.height >= 800) expect(ring.width, closeTo(size.width - 20, .1));
    }
  });

  testWidgets('swiping the paused cover slides both tracks in the gesture direction', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final one = testTrack(artworkRef: 'track-1');
    final two = testTrack(id: 'track-2', artworkRef: 'track-2');
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(currentTrackId: one.id, currentEntryId: 'a', status: PlaybackStatus.paused),
      currentTrack: one,
    );
    engine.queueEntries.addAll([
      QueueEntry(entryId: 'a', track: one),
      QueueEntry(entryId: 'b', track: two),
    ]);
    final covers = {
      'track-1': (await tester.runAsync(() => createTestImage(width: 20, height: 30)))!,
      'track-2': (await tester.runAsync(() => createTestImage(width: 40, height: 20)))!,
    };
    addTearDown(() {
      for (final image in covers.values) {
        image.dispose();
      }
    });
    await pumpShell(tester, engine: engine, covers: covers, tracks: [engine.currentTrack!]);
    await goTo(tester, '/library/player');
    final center = tester.getCenter(find.byKey(const ValueKey('cover-track-1')));
    final first = find.byKey(const ValueKey('cover-track-1'));
    for (final cancel in [false, true]) {
      final gesture = await tester.startGesture(center);
      await gesture.moveBy(Offset(cancel ? -140 : -45, 0));
      await tester.pump();
      expect(tester.getCenter(first).dx, lessThan(center.dx));
      if (cancel) {
        await gesture.cancel();
      } else {
        await gesture.up();
      }
      await settle(tester);
      expect(engine.commands, isEmpty);
      expect(tester.getCenter(first), center);
    }
    for (final dx in [-120.0, 120.0]) {
      final before = engine.currentTrack!.id;
      final after = dx < 0 ? 'track-2' : 'track-1';
      final oldCover = find.byKey(ValueKey('cover-$before'));
      final newCover = find.byKey(ValueKey('cover-$after'));
      final count = engine.commands.length;
      final gesture = await tester.startGesture(center);
      await gesture.moveBy(Offset(dx, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.getCenter(oldCover).dx, closeTo(center.dx + dx, .1));
      expect(tester.getCenter(newCover).dx, closeTo(center.dx + dx - dx.sign * 390, .1));
      await gesture.moveBy(Offset(-dx / 4, 0));
      await tester.pump();
      expect(tester.getCenter(oldCover).dx, closeTo(center.dx + dx * .75, .1));
      expect(engine.commands, hasLength(count));
      await gesture.up();
      expect(engine.commands.last, startsWith(dx < 0 ? 'next:' : 'previous:'));
      engine.currentTrack = dx < 0 ? two : one;
      engine.emit(
        engine.snapshot.copyWith(
          currentTrackId: after,
          currentEntryId: dx < 0 ? 'b' : 'a',
          status: PlaybackStatus.loading,
        ),
      );
      await tester.pump();
      expect(tester.getCenter(oldCover).dx, closeTo(center.dx + dx * .75, .1));
      await tester.pump(const Duration(milliseconds: 320));
      ui.Image? imageOf(Finder cover) => tester
          .widget<RawImage>(find.descendant(of: cover, matching: find.byType(RawImage)))
          .image;
      expect(imageOf(oldCover), same(covers[before]));
      expect(imageOf(newCover), same(covers[after]));
      expect((tester.getCenter(oldCover).dx - center.dx) * dx.sign, greaterThan(0));
      expect((tester.getCenter(newCover).dx - center.dx) * dx.sign, lessThan(0));
      expect(find.byType(HolographicRing), findsNothing);
      engine.emit(engine.snapshot.copyWith(status: PlaybackStatus.paused));
      await settle(tester);
      expect(oldCover, findsNothing);
      expect(tester.getCenter(newCover), center);
    }
    expect(engine.commands, hasLength(2));
  });

  testWidgets('playing ripple stays fixed and continuous while covers follow swipes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final one = testTrack(artworkRef: 'track-1');
    final two = testTrack(id: 'track-2', title: '第二首', artworkRef: 'track-2');
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(currentTrackId: one.id, currentEntryId: 'a', status: PlaybackStatus.playing),
      currentTrack: one,
    );
    engine.queueEntries.addAll([
      QueueEntry(entryId: 'a', track: one),
      QueueEntry(entryId: 'b', track: two),
    ]);
    final covers = {
      'track-1': (await tester.runAsync(() => createTestImage(width: 20, height: 30)))!,
      'track-2': (await tester.runAsync(() => createTestImage(width: 40, height: 20)))!,
    };
    addTearDown(() {
      for (final image in covers.values) {
        image.dispose();
      }
    });
    await pumpShell(tester, engine: engine, covers: covers, tracks: [one, two]);
    await goTo(tester, '/library/player');
    final ringFinder = find.byType(HolographicRing);
    final ringElement = ringFinder.evaluate().single;
    final ringState = tester.state(ringFinder);
    final ringRect = tester.getRect(ringFinder);
    final center = tester.getCenter(find.byKey(const ValueKey('cover-track-1')));

    void expectFixedRunningRing() {
      expect(ringFinder, findsOneWidget);
      expect(ringFinder.evaluate().single, same(ringElement));
      expect(tester.state(ringFinder), same(ringState));
      expect(tester.getRect(ringFinder), ringRect);
      expect(tester.widget<HolographicRing>(ringFinder).isAnimating, isTrue);
    }

    for (final cancel in [false, true]) {
      final gesture = await tester.startGesture(center);
      await gesture.moveBy(Offset(cancel ? -140 : -45, 0));
      await tester.pump();
      expect(
        tester.getCenter(find.byKey(const ValueKey('cover-track-1'))).dx,
        closeTo(center.dx + (cancel ? -140 : -45), .1),
      );
      expect(
        tester.getCenter(find.byKey(const ValueKey('cover-track-2'))).dx,
        closeTo(center.dx + 390 + (cancel ? -140 : -45), .1),
      );
      expectFixedRunningRing();
      if (cancel) {
        await gesture.cancel();
      } else {
        await gesture.up();
      }
      await tester.pump(const Duration(milliseconds: 160));
      expectFixedRunningRing();
      await settle(tester);
      expect(engine.commands, isEmpty);
      expect(tester.getCenter(find.byKey(const ValueKey('cover-track-1'))), center);
      expectFixedRunningRing();
    }

    final gesture = await tester.startGesture(center);
    await gesture.moveBy(const Offset(-120, 0));
    await tester.pump();
    expect(
      tester.getCenter(find.byKey(const ValueKey('cover-track-1'))).dx,
      closeTo(center.dx - 120, .1),
    );
    expect(
      tester.getCenter(find.byKey(const ValueKey('cover-track-2'))).dx,
      closeTo(center.dx + 270, .1),
    );
    expectFixedRunningRing();
    await gesture.up();
    engine.currentTrack = two;
    engine.emit(
      engine.snapshot.copyWith(
        currentTrackId: two.id,
        currentEntryId: 'b',
        status: PlaybackStatus.loading,
      ),
    );
    await tester.pump();
    expectFixedRunningRing();
    expect(tester.widget<Text>(find.byKey(playerTitleKey)).data, '第二首');
    await tester.pump(const Duration(milliseconds: 320));
    expectFixedRunningRing();
    expect(tester.widget<HolographicRing>(ringFinder).backgroundImage, same(covers['track-2']));
    engine.emit(engine.snapshot.copyWith(status: PlaybackStatus.playing));
    await tester.pump();
    expectFixedRunningRing();
    await settle(tester);
    expect(tester.getCenter(find.byKey(const ValueKey('cover-track-2'))), center);
    expectFixedRunningRing();
  });

  testWidgets('ripple sliders preview, persist across reload and reset', (tester) async {
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.playing),
      currentTrack: testTrack(),
    );
    final container = await pumpShell(tester, engine: engine);
    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);
    final button = find.byKey(const Key('player-ripple-settings'));
    final bounds = tester.getRect(button);
    expect(bounds.left, lessThan(24));
    expect(bounds.top, greaterThan(tester.getBottomLeft(find.byKey(playerControlRowKey)).dy));
    expect(bounds.bottom, lessThanOrEqualTo(tester.getBottomLeft(find.byType(PlayerPage)).dy));
    await tester.tap(button);
    await settle(tester);
    final slider = find.byKey(const ValueKey('ripple-edge'));
    double edge() =>
        tester.widget<HolographicRing>(find.byType(HolographicRing)).waterRipple.edgeRange;
    final rect = tester.getRect(slider);
    final gesture = await tester.startGesture(rect.centerLeft + const Offset(5, 0));
    await gesture.moveBy(const Offset(28, 0));
    await tester.pump();
    await gesture.moveTo(rect.centerRight - const Offset(4, 0));
    await tester.pump();
    final preview = edge();
    expect(preview, greaterThan(.5));
    await gesture.up();
    await settle(tester);
    container.invalidate(rippleSettingsProvider);
    await settle(tester);
    expect(edge(), preview);
    await tester.tap(find.text('恢复默认'));
    await settle(tester);
    expect(edge(), .25);
    expect(await container.read(appDatabaseProvider).readSetting(RippleSettings.storageKey), '{}');
  });

  testWidgets('reduced motion keeps ripple static and playable without a cover', (tester) async {
    await pumpShell(
      tester,
      engine: FakePlaybackEngine(
        PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.playing),
        currentTrack: testTrack(),
      ),
      reducedMotion: true,
    );
    await goTo(tester, '/library/player');
    final ring = tester.widget<HolographicRing>(find.byType(HolographicRing));
    expect(ring.isAnimating, isFalse);
    expect(ring.rhythm, isNull);
    expect(ring.backgroundImage, isNull);
    expect(ring.onTap, isNull);
    expect(
      find.descendant(of: find.byType(HolographicRing), matching: find.byType(GestureDetector)),
      findsNothing,
    );
    await tester.tap(find.byKey(playerPlayKey));
    await tester.pump();
    expect(find.byType(HolographicRing), findsNothing);
    expect(find.byKey(const ValueKey('cover-track-1')), findsOneWidget);
  });

  testWidgets('tapping a playing mini disc morphs into the player button and back', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.playing),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, legacyVinyl: true, engine: engine);
    final source = tester.getRect(find.byKey(navCenterKey));
    final library = find.byKey(librarySearchKey);
    final before = tester.getRect(library);
    final bar = tester.getRect(find.byKey(navShellKey));

    await tester.tap(find.byKey(navCenterKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump(const Duration(milliseconds: 80));

    expect(find.byKey(navDiscFlightKey), findsOneWidget);
    expect(tester.getRect(library), before);
    final enteringTitle = tester.getTopLeft(find.byKey(playerTitleKey));
    final initial = tester.getRect(find.byKey(navDiscFlightKey));
    expect(initial.width, inExclusiveRange(source.width, 68));
    expect(initial.center.dy, lessThan(source.center.dy));
    expect(tester.getRect(find.byKey(navShellKey)), bar);
    // Shell must paint underneath the rising player sheet, never on top of it.
    final entranceStack = tester.widget<Stack>(
      find.descendant(of: find.byType(PlayerEntrance), matching: find.byType(Stack)).first,
    );
    final shellIndex = entranceStack.children.indexWhere(
      (w) => find
          .descendant(of: find.byWidget(w), matching: find.byKey(navShellKey))
          .evaluate()
          .isNotEmpty,
    );
    final contentIndex = entranceStack.children.indexWhere(
      (w) => find
          .descendant(of: find.byWidget(w), matching: find.byKey(playerTitleKey))
          .evaluate()
          .isNotEmpty,
    );
    expect(shellIndex, greaterThanOrEqualTo(0));
    expect(contentIndex, greaterThan(shellIndex));
    final flightIndex = entranceStack.children.indexWhere(
      (w) => find
          .descendant(of: find.byWidget(w), matching: find.byKey(navDiscFlightKey))
          .evaluate()
          .isNotEmpty,
    );
    expect(flightIndex, greaterThan(contentIndex));
    final flightPaint = tester.widget<CustomPaint>(
      find
          .descendant(
            of: find.byKey(navDiscFlightKey),
            matching: find.byWidgetPredicate(
              (w) => w is CustomPaint && w.painter is NavProgressRingPainter,
            ),
          )
          .first,
    );
    expect(flightPaint.painter, isA<NavProgressRingPainter>());
    expect(flightPaint.foregroundPainter, isNull);

    await tester.pump(const Duration(milliseconds: 74));
    final early = tester.getRect(find.byKey(navDiscFlightKey));
    expect(tester.getRect(find.byKey(navShellKey)), bar);
    expect(early.width, greaterThan(initial.width));
    expect(find.byKey(navPlayerButtonKey), findsOneWidget);
    expect(find.byKey(navDiscSurfaceKey), findsNothing);
    expect(engine.commands, isEmpty);

    // 16+80+80+74 = 250ms; contact boundary is 0.625 * 480 = 300ms.
    await tester.pump(const Duration(milliseconds: 50));
    final contact = tester.getRect(find.byKey(navDiscFlightKey));
    expect(tester.getRect(find.byKey(navShellKey)), bar);
    await tester.pump(const Duration(milliseconds: 74));
    final mid = tester.getRect(find.byKey(navDiscFlightKey));
    final pushed = tester.getRect(find.byKey(navShellKey));
    expect(tester.getTopLeft(find.byKey(navShellKey)).dy, inExclusiveRange(bar.top, 844));
    expect(early.center.dy, lessThan(source.center.dy));
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.getTopLeft(find.byKey(navShellKey)).dy, greaterThanOrEqualTo(844));
    expect(mid.width, greaterThan(early.width));
    expect(mid.center.dy, lessThan(early.center.dy));

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.byKey(navDiscFlightKey), findsNothing);
    expect(find.byType(PlayerPage), findsOneWidget);
    final landedTitle = tester.getTopLeft(find.byKey(playerTitleKey));
    expect(enteringTitle.dy, greaterThan(landedTitle.dy));
    expect(tester.getRect(library), before);
    final bigDisc = tester.getRect(find.byKey(vinylDiscKey));
    expect(mid.width, lessThan(bigDisc.width));
    final target = tester.getRect(find.byKey(navPlayerButtonKey));
    expect(target.width, 68);
    expect(target.center.dy, source.center.dy - 48);
    expect(contact, target);
    expect(mid, target);
    expect(find.byKey(navPlayerButtonKey), findsOneWidget);
    expect(find.byKey(navDiscSurfaceKey), findsNothing);
    await tester.tap(find.byKey(playerBackKey));
    await tester.pump();
    // Reverse from 480ms: 106ms back lands on the forward 374ms pose.
    await tester.pump(const Duration(milliseconds: 106));
    expect(tester.getRect(find.byKey(navDiscFlightKey)), target);
    expect(tester.getRect(find.byKey(navShellKey)).top, closeTo(pushed.top, 1));
    // 180ms back = raw 0.625: shell push is released back to bar.
    await tester.pump(const Duration(milliseconds: 74));
    expect(tester.getRect(find.byKey(navShellKey)), bar);
    expect(tester.getTopLeft(find.byKey(playerTitleKey)).dy, greaterThan(landedTitle.dy));
    expect(tester.getRect(library), before);
    // 230ms back = forward 250ms (early) pose.
    await tester.pump(const Duration(milliseconds: 50));
    final returning = tester.getRect(find.byKey(navDiscFlightKey));
    expect(returning.width, closeTo(early.width, .1));
    expect(returning.width, inExclusiveRange(56, 68));
    expect(returning.center.dy, inExclusiveRange(target.center.dy, source.center.dy));
    // Every remaining reverse frame must draw either the flight disc or the
    // real mini disc — never a blank frame where the mini disc flickers.
    var guard = 0;
    while (find.byKey(navDiscFlightKey).evaluate().isNotEmpty && guard < 120) {
      final flightVisible = find.byKey(navDiscFlightKey).evaluate().isNotEmpty;
      final realVisible = find.byKey(navCenterKey).evaluate().isNotEmpty;
      expect(flightVisible || realVisible, isTrue);
      await tester.pump(const Duration(milliseconds: 8));
      guard++;
    }
    expect(find.byKey(navCenterKey), findsOneWidget);
    expect(tester.getRect(find.byKey(navCenterKey)), source);

    // Interrupt the push while the shell is moving.
    await tester.tap(find.byKey(navCenterKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 374));
    final interrupted = tester.getRect(find.byKey(navShellKey));
    expect(interrupted.top, closeTo(pushed.top, 1));
    Navigator.of(tester.element(find.byType(PlayerPage))).pop();
    await tester.pump();
    expect(tester.getRect(find.byKey(navShellKey)), interrupted);
    await tester.pump(const Duration(milliseconds: 75));
    expect(tester.getRect(find.byKey(navShellKey)), bar);
    await tester.pump(const Duration(milliseconds: 49));
    expect(tester.getRect(find.byKey(navDiscFlightKey)).width, closeTo(early.width, .1));
    await settle(tester);
    expect(tester.getRect(find.byKey(navCenterKey)), source);

    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);
    final pull = await tester.startGesture(tester.getCenter(find.byKey(playerTitleKey)));
    await pull.moveBy(const Offset(0, 80));
    await pull.moveBy(const Offset(0, 80));
    await tester.pump();
    expect(tester.getRect(library), before);
    expect(ModalRoute.of(tester.element(find.byType(PlayerPage)))!.opaque, isFalse);
    final released = tester.getTopLeft(find.byKey(playerTitleKey));
    await pull.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 106));
    expect(tester.getTopLeft(find.byKey(playerTitleKey)).dy, greaterThan(released.dy));
    expect(tester.getRect(find.byKey(navShellKey)).top, closeTo(pushed.top, 1));
    await tester.pump(const Duration(milliseconds: 170));
    expect(tester.getRect(find.byKey(navDiscFlightKey)).width, inExclusiveRange(56, 68));
    await settle(tester);
    expect(tester.getRect(find.byKey(navCenterKey)), source);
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
    await pumpShell(tester, legacyVinyl: true, engine: engine, reducedMotion: true);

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
    final controlsBelowProgress =
        tester.getRect(find.byKey(playerPlayKey)).top -
        tester.getRect(find.byKey(playerTimeRowKey)).bottom;
    expect(controlsBelowProgress, inInclusiveRange(14, 40));
    expect(find.byKey(playerPreviousKey), findsOneWidget);
    expect(find.byKey(playerNextKey), findsOneWidget);
    expect(find.byKey(playerQueueKey), findsOneWidget);
    expect(find.byKey(playerSourceKey), findsOneWidget);
    expect(find.text('播放自'), findsOneWidget);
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
    expect(find.byTooltip('关闭'), findsNothing);
    expect(
      find.byWidgetPredicate((w) => w is MinusicIcon && w.icon == MinusicIcons.close),
      findsNothing,
    );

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

    expect(find.byType(FloatingNavBar), findsOneWidget);
    expect(tester.widget<AnimatedOpacity>(find.byKey(navTabbarLayerKey)).opacity, 0);
    expect(find.bySemanticsLabel('音乐'), findsNothing);
    expect(find.bySemanticsLabel('我的'), findsNothing);
    expect(find.byKey(navCenterKey), findsOneWidget);
    expect(tester.widget<AnimatedOpacity>(find.byKey(navDiscCoverKey)).opacity, 1);
    expect(
      (tester.widget<AnimatedContainer>(find.byKey(navDiscSurfaceKey)).decoration as BoxDecoration)
          .color,
      AppColors.light.vinyl,
    );

    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);
    expect(find.byType(PlayerPage), findsOneWidget);
    expect(engine.commands, isEmpty);
  });

  testWidgets('playback errors use a single bottom toast with retry and device loss stays inline', (
    tester,
  ) async {
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(
        currentTrackId: 'track-1',
        status: PlaybackStatus.error,
        error: 'decode_failed',
        notice: 'manual_track_unplayable_stopped',
        noticeSerial: 1,
      ),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine);
    await goTo(tester, '/library/player');

    // Trigger a fresh notice while the listener is mounted.
    engine.emit(
      engine.snapshot.copyWith(
        status: PlaybackStatus.error,
        error: 'decode_failed',
        notice: 'manual_track_unplayable_stopped',
        noticeSerial: 2,
      ),
    );
    await settle(tester);

    expect(find.text('音频暂时无法播放'), findsOneWidget);
    expect(find.byKey(playerFeedbackKey), findsNothing);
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
      legacyVinyl: true,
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

    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -300));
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
    // Five-key control row on the player page (finalized design).
    expect(find.bySemanticsLabel('上一首'), findsOneWidget);
    expect(find.bySemanticsLabel('下一首'), findsOneWidget);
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

    expect(find.text('Minusic'), findsWidgets);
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
    expect(find.text('音频暂时无法播放'), findsNothing);
    await tester.ensureVisible(find.byKey(playerTimeRowKey));
    await settle(tester);
    expect(find.byKey(playerTimeRowKey), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty library opens the empty player without starting playback', (tester) async {
    final engine = FakePlaybackEngine(const PlaybackSnapshot());
    await pumpShell(tester, tracks: const [], engine: engine);
    expect(tester.getSemantics(find.byKey(navCenterKey)).label, '尚未选择歌曲，点按打开正在播放');
    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);
    expect(find.text('播放自'), findsOneWidget);
    expect(find.text('尚未选择歌曲，点按打开正在播放'), findsOneWidget);
    expect(engine.commands, isEmpty);
  });

  testWidgets('cold mini disc opens the player and the main button starts all music', (
    tester,
  ) async {
    final tracks = [
      testTrack(id: 'track-1', title: '第一首'),
      testTrack(id: 'track-2', title: '第二首'),
      testTrack(id: 'track-3', title: '第三首'),
    ];
    final engine = FakePlaybackEngine(const PlaybackSnapshot());
    await pumpShell(tester, engine: engine, tracks: tracks);

    expect(tester.getSemantics(find.byKey(navCenterKey)).label, '尚未选择歌曲，点按打开正在播放');
    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);

    expect(engine.playedStartIds, isEmpty);
    await tester.tap(find.byKey(navPlayerButtonKey));
    await settle(tester);
    expect(engine.playedStartIds, ['track-1']);
    expect(engine.commands.where((c) => c.startsWith('play:')), hasLength(1));
    expect(find.byType(PlayerPage), findsOneWidget);
  });

  testWidgets('player opened in shuffle mode starts all music (a track from library)', (
    tester,
  ) async {
    final tracks = [for (var i = 0; i < 6; i++) testTrack(id: 'track-$i', title: '歌曲 $i')];
    final engine = FakePlaybackEngine(const PlaybackSnapshot(mode: PlaybackMode.shuffle));
    await pumpShell(tester, engine: engine, tracks: tracks);

    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);

    expect(engine.playedStartIds, isEmpty);
    await tester.tap(find.byKey(navPlayerButtonKey));
    await settle(tester);
    expect(engine.playedStartIds, hasLength(1));
    expect(tracks.map((t) => t.id), contains(engine.playedStartIds.single));
    expect(find.byType(PlayerPage), findsOneWidget);
  });

  testWidgets('detail disc opens player before starting all music', (tester) async {
    final tracks = [for (var i = 0; i < 3; i++) testTrack(id: 'track-$i', title: '歌曲 $i')];
    final engine = FakePlaybackEngine(const PlaybackSnapshot());
    await pumpShell(tester, engine: engine, tracks: tracks);
    await goTo(tester, '/library/tracks/track-0');

    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);

    expect(engine.playedStartIds, isEmpty);
    await tester.tap(find.byKey(navPlayerButtonKey));
    await settle(tester);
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

  testWidgets('paused current track stays paused when mini disc tapped on detail page', (
    tester,
  ) async {
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.paused),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine);
    await goTo(tester, '/library/tracks/track-1');

    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);

    expect(find.byType(PlayerPage), findsOneWidget);
    expect(engine.commands, isEmpty);
    expect(engine.snapshot.status, PlaybackStatus.paused);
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

  testWidgets('double tapping the cold disc only pushes one player route', (tester) async {
    final tracks = [for (var i = 0; i < 3; i++) testTrack(id: 'track-$i', title: '歌曲 $i')];
    final engine = FakePlaybackEngine(const PlaybackSnapshot());
    await pumpShell(tester, engine: engine, tracks: tracks);

    await tester.tap(find.byKey(navCenterKey));
    await tester.pump();
    // While route push is in flight, second tap on the anchor must not push another route.
    if (find.byKey(navCenterKey).evaluate().isNotEmpty) {
      await tester.tap(find.byKey(navCenterKey));
    }
    await settle(tester);

    expect(engine.playedStartIds, isEmpty);
    await tester.tap(find.byKey(navPlayerButtonKey));
    await settle(tester);
    expect(engine.playedStartIds, ['track-0']);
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
    expect(find.text('Minusic'), findsWidgets);
    expect(find.byType(PlayerPage), findsNothing);
  });

  testWidgets(
    'player uses one 68dp play button parallel with 4 borderless keys, meta next to progress',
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

      final discRect = tester.getRect(find.byKey(holographicRingKey));
      final titleRect = tester.getRect(find.byKey(playerTitleKey));
      final artistRect = tester.getRect(find.byKey(playerArtistKey));
      final timeRect = tester.getRect(find.byKey(playerTimeRowKey));
      final playRect = tester.getRect(find.byKey(playerPlayKey));

      expect(discRect.width, greaterThanOrEqualTo(300));
      expect(tester.widget<Text>(find.byKey(playerTitleKey)).style?.fontWeight, FontWeight.w600);
      expect(tester.widget<Text>(find.byKey(playerArtistKey)).data, '测试歌手');
      expect(titleRect.top, greaterThanOrEqualTo(discRect.bottom));
      expect(artistRect.top, greaterThanOrEqualTo(titleRect.bottom));

      // Meta group sits right above progress (no huge Spacer gap between them).
      final sliderTop = tester.getRect(find.byType(Slider)).top;
      expect(artistRect.bottom, lessThan(sliderTop));
      expect(sliderTop - artistRect.bottom, lessThanOrEqualTo(24));

      // Only ONE play button; navCenterKey & navPlayerButtonKey refer to it.
      expect(find.byKey(playerPlayKey), findsOneWidget);
      expect(find.byKey(navPlayerButtonKey), findsOneWidget);
      expect(tester.getRect(find.byKey(navCenterKey)), playRect);
      expect(find.byKey(navDiscSurfaceKey), findsNothing);

      // Four track/mode buttons are parallel (same center Y) with no background,
      // and like button has no background either.
      for (final key in [playerModeKey, playerPreviousKey, playerNextKey, playerQueueKey]) {
        final r = tester.getRect(find.byKey(key));
        expect((r.center.dy - playRect.center.dy).abs(), lessThan(1.0), reason: '$key center Y');
        final mat = tester.widget<Material>(
          find.descendant(of: find.byKey(key), matching: find.byType(Material)).first,
        );
        expect(mat.color, Colors.transparent, reason: '$key background');
      }
      final favMat = tester.widget<Material>(
        find.descendant(of: find.byKey(playerFavoriteKey), matching: find.byType(Material)).first,
      );
      expect(favMat.color, Colors.transparent);
      expect(timeRect.bottom, lessThan(playRect.top));
      expect(playRect.top - timeRect.bottom, lessThanOrEqualTo(24));

      // Back affordance is a downward chevron icon.
      expect(find.byKey(playerBackKey), findsOneWidget);
      final backIcons = tester.widgetList<MinusicIcon>(
        find.descendant(of: find.byKey(playerBackKey), matching: find.byType(Icon)),
      );
      expect(backIcons, isEmpty);
      expect(
        find.descendant(of: find.byKey(playerBackKey), matching: find.byType(MinusicIcon)),
        findsOneWidget,
      );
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
  testWidgets('album named player or settings does not trigger player/settings nav state', (
    tester,
  ) async {
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.paused),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine);

    await goTo(tester, '/library/albums/name/player');
    expect(find.byKey(navPlayerButtonKey), findsNothing);
    expect(find.byKey(navDiscSurfaceKey), findsOneWidget);

    await goTo(tester, '/library/albums/name/settings');
    final opacity = tester.widget<AnimatedOpacity>(
      find.ancestor(of: find.byType(FloatingNavBar), matching: find.byType(AnimatedOpacity)),
    );
    expect(opacity.opacity, 1);
    expect(find.byKey(navDiscSurfaceKey), findsOneWidget);
  });

  testWidgets('all settings pages and subpages hide nav and mini disc', (tester) async {
    final semantics = tester.ensureSemantics();
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.paused),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine);

    const settingsPaths = [
      '/mine/settings',
      '/mine/settings/appearance',
      '/mine/settings/playback',
      '/mine/settings/about',
      '/mine/settings/backup',
      '/mine/settings/restore',
      '/library/settings',
      '/library/settings/appearance',
      '/library/settings/playback',
      '/library/settings/about',
      '/library/settings/backup',
      '/library/settings/restore',
    ];
    for (final path in settingsPaths) {
      await goTo(tester, path);
      final opacity = tester.widget<AnimatedOpacity>(
        find.ancestor(of: find.byType(FloatingNavBar), matching: find.byType(AnimatedOpacity)),
      );
      expect(opacity.opacity, 0, reason: path);
      final ignore = tester.widget<IgnorePointer>(
        find.ancestor(of: find.byType(FloatingNavBar), matching: find.byType(IgnorePointer)).first,
      );
      expect(ignore.ignoring, isTrue, reason: path);
      expect(find.semantics.byLabel(RegExp('当前播放')), findsNothing, reason: path);
      await tester.tapAt(tester.getCenter(find.byKey(navCenterKey)));
      await settle(tester);
      expect(find.byType(PlayerPage), findsNothing, reason: path);
      expect(engine.commands, isEmpty, reason: path);
    }

    // A non-settings path merely containing "settings" keeps the mini disc.
    await goTo(tester, '/mine/albums/name/settings');
    final opacity = tester.widget<AnimatedOpacity>(
      find.ancestor(of: find.byType(FloatingNavBar), matching: find.byType(AnimatedOpacity)),
    );
    expect(opacity.opacity, 1);
    expect(tester.getSemantics(find.byKey(navCenterKey)).label, contains('当前播放'));
    await tester.tap(find.byKey(navCenterKey));
    await settle(tester);
    expect(find.byType(PlayerPage), findsOneWidget);
    expect(engine.commands, isEmpty);
    expect(engine.snapshot.status, PlaybackStatus.paused);
    semantics.dispose();
  });

  testWidgets('tonearm whole-outside drag does not pause a track changed mid-drag', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(
        currentTrackId: 'track-1',
        currentEntryId: 'e1',
        status: PlaybackStatus.playing,
        durationMs: 297000,
      ),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, legacyVinyl: true, engine: engine);
    await goTo(tester, '/library/player');
    final rect = tester.getRect(find.byKey(vinylDiscKey));
    final k = rect.width / 312;
    final gesture = await tester.startGesture(Offset(rect.left + 308 * k, rect.top + 135 * k));
    await gesture.moveBy(const Offset(30, -30));
    await tester.pump(const Duration(milliseconds: 50));
    engine.currentTrack = testTrack(id: 'track-2', title: '第二首');
    engine.emit(engine.snapshot.copyWith(currentTrackId: 'track-2', currentEntryId: 'e2'));
    await tester.pump();
    await gesture.moveBy(const Offset(20, -20));
    await gesture.up();
    await settle(tester);
    expect(engine.commands, isEmpty);
    expect(engine.snapshot.status, PlaybackStatus.playing);
  });

  testWidgets('tonearm drop cuts to next track without seeking (including loading state)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(
        currentTrackId: 'track-1',
        currentEntryId: 'e1',
        status: PlaybackStatus.loading,
        durationMs: 297000,
      ),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, legacyVinyl: true, engine: engine);
    await goTo(tester, '/library/player');
    final rect = tester.getRect(find.byKey(vinylDiscKey));
    final k = rect.width / 312;
    // Pivot in disc-local (157k,58k) from center; base vector (-50k,-128k); angle 0 = outer groove.
    final pivot = Offset(rect.center.dx + 157 * k, rect.center.dy + 58 * k);
    const base = Offset(-50, -128);
    Offset atAngle(double deg) {
      final rad = deg * math.pi / 180;
      final dx = base.dx * k;
      final dy = base.dy * k;
      return pivot +
          Offset(dx * math.cos(rad) - dy * math.sin(rad), dx * math.sin(rad) + dy * math.cos(rad));
    }

    final gesture = await tester.startGesture(atAngle(tonearmRestDegrees));
    await gesture.moveBy(const Offset(-4, 20));
    await gesture.moveTo(atAngle(-7));
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.up();
    await settle(tester);
    expect(engine.commands.where((c) => c.startsWith('next:')), isNotEmpty);
    expect(engine.commands.where((c) => c.startsWith('seek:')), isEmpty);
    expect(engine.commands, isNot(contains('playExplicit')));
  });

  testWidgets(
    'queue sheet highlight follows live entry, failed pick retries, paused remove stays paused',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final engine = FakePlaybackEngine(
        PlaybackSnapshot(
          currentTrackId: 'track-1',
          currentEntryId: 'e1',
          status: PlaybackStatus.paused,
        ),
        currentTrack: testTrack(title: '第一首'),
      );
      engine.queueEntries.addAll([
        QueueEntry(
          entryId: 'e1',
          track: testTrack(title: '第一首'),
        ),
        QueueEntry(
          entryId: 'e2',
          track: testTrack(title: '第一首副本'),
        ),
        QueueEntry(
          entryId: 'e3',
          track: testTrack(id: 'track-2', title: '第二首'),
        ),
      ]);
      await pumpShell(tester, engine: engine);
      await goTo(tester, '/library/player');
      await tester.tap(find.byKey(playerQueueKey));
      await settle(tester);
      expect(find.byKey(playerQueueSheetKey), findsOneWidget);

      List<bool> currents() => tester
          .widgetList<TrackTile>(
            find.descendant(of: find.byKey(playerQueueSheetKey), matching: find.byType(TrackTile)),
          )
          .map((tile) => tile.isCurrent)
          .toList();
      expect(currents(), [true, false, false]);

      // Natural advancement to the duplicate copy moves the highlight.
      engine.emit(engine.snapshot.copyWith(currentEntryId: 'e2', status: PlaybackStatus.playing));
      await settle(tester);
      expect(currents(), [false, true, false]);

      // Failed pick does not highlight and can be retried.
      engine.failJump = true;
      await tester.tap(find.text('第二首'));
      await settle(tester);
      expect(currents(), [false, true, false]);
      engine.failJump = false;
      await tester.tap(find.text('第二首'));
      await settle(tester);
      expect(currents(), [false, false, true]);

      // Remove button is reachable via semantics with a tap action.
      final removeNode = tester.getSemantics(find.bySemanticsLabel(RegExp('移除第二首')));
      expect(removeNode.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);

      // Paused removal of the current entry keeps the successor paused.
      engine.emit(engine.snapshot.copyWith(status: PlaybackStatus.paused));
      await settle(tester);
      await tester.tap(
        find
            .descendant(of: find.byKey(playerQueueSheetKey), matching: find.byType(UiIconButton))
            .last,
      );
      await settle(tester);
      expect(engine.commands, contains('remove:e3'));
      expect(
        find.descendant(of: find.byKey(playerQueueSheetKey), matching: find.text('第二首')),
        findsNothing,
      );
      expect(currents(), [false, true]);
      expect(engine.snapshot.status, PlaybackStatus.paused);
      semantics.dispose();
    },
  );

  testWidgets('tabbar stays at physical bottom when keyboard viewInsets appear', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpShell(tester, engine: FakePlaybackEngine(const PlaybackSnapshot()));
    final before = tester.getRect(find.byKey(navShellKey));

    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pumpAndSettle();

    final during = tester.getRect(find.byKey(navShellKey));
    expect(during.bottom, before.bottom, reason: 'tabbar must not ride up with keyboard');
    expect(during.top, before.top);
  });

  testWidgets('sources page hides mini disc and bottom nav completely', (tester) async {
    final semantics = tester.ensureSemantics();
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.playing),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine);
    await goTo(tester, '/library/sources');

    final opacity = tester.widget<AnimatedOpacity>(
      find.ancestor(of: find.byType(FloatingNavBar), matching: find.byType(AnimatedOpacity)).first,
    );
    expect(opacity.opacity, 0);
    final ignore = tester.widget<IgnorePointer>(
      find.ancestor(of: find.byType(FloatingNavBar), matching: find.byType(IgnorePointer)).first,
    );
    expect(ignore.ignoring, isTrue);
    expect(find.semantics.byLabel(RegExp('当前播放')), findsNothing);
    await tester.tapAt(tester.getCenter(find.byKey(navCenterKey)));
    await settle(tester);
    expect(find.byType(PlayerPage), findsNothing);
    expect(engine.commands, isEmpty);
    semantics.dispose();
  });

  testWidgets('horizontal swipes change songs once and short drags do nothing', (tester) async {
    final engine = FakePlaybackEngine(
      PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.playing),
      currentTrack: testTrack(),
    );
    await pumpShell(tester, engine: engine);
    await goTo(tester, '/library/player');
    final title = find.byKey(playerTitleKey);
    for (final dx in [-120.0, 120.0, 30.0]) {
      await tester.drag(title, Offset(dx, 0));
      await settle(tester);
    }
    expect(engine.commands.where((s) => s.startsWith('next:')), hasLength(1));
    expect(engine.commands.where((s) => s.startsWith('previous:')), hasLength(1));
    expect(find.byType(PlayerPage), findsOneWidget);
  });

  testWidgets('player down arrow closes player and pull-down gesture dismisses or springs back', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpShell(
      tester,
      engine: FakePlaybackEngine(
        PlaybackSnapshot(currentTrackId: 'track-1', status: PlaybackStatus.playing),
        currentTrack: testTrack(),
      ),
    );

    // 1. Down arrow closes.
    await goTo(tester, '/library/player');
    expect(find.byType(PlayerPage), findsOneWidget);
    await tester.tap(find.byKey(playerBackKey));
    await settle(tester);
    expect(find.byType(PlayerPage), findsNothing);

    // 2. Small pull springs back without closing.
    await goTo(tester, '/library/player');
    final startTop = tester.getRect(find.byKey(playerTitleKey)).top;
    var g = await tester.startGesture(tester.getCenter(find.byKey(playerTitleKey)));
    await g.moveBy(const Offset(0, 25));
    await g.moveBy(const Offset(0, 25));
    await tester.pump(const Duration(milliseconds: 50));
    final midOffset = tester.getRect(find.byKey(playerTitleKey)).top - startTop;
    expect(midOffset, greaterThan(20), reason: 'page should follow finger during pull');
    await g.up();
    await settle(tester);
    expect(find.byType(PlayerPage), findsOneWidget);
    expect(tester.getRect(find.byKey(playerTitleKey)).top, closeTo(startTop, 0.5));

    // 3. Large pull dismisses player page.
    g = await tester.startGesture(tester.getCenter(find.byKey(playerTitleKey)));
    await g.moveBy(const Offset(0, 80));
    await g.moveBy(const Offset(0, 80));
    await tester.pump(const Duration(milliseconds: 50));
    await g.up();
    await settle(tester);
    expect(find.byType(PlayerPage), findsNothing);
  });

  testWidgets('mini disc player more menu opens edit and info without crashing', (tester) async {
    final trackId = stableTrackIdForFile('media-store:1');
    final track = testTrack(id: trackId);
    final container = await pumpShell(
      tester,
      tracks: [track],
      engine: FakePlaybackEngine(
        PlaybackSnapshot(
          currentTrackId: trackId,
          status: PlaybackStatus.paused,
          durationMs: 297000,
        ),
        currentTrack: track,
      ),
    );
    await container
        .read(appDatabaseProvider)
        .libraryDao
        .upsertAudio(scannedAudio(identityKey: 'track-1', title: '测试歌曲', artist: '测试歌手'));

    for (final branch in ['/library', '/mine']) {
      await goTo(tester, branch);
      await tester.tap(find.byKey(navCenterKey));
      await settle(tester);
      expect(find.byType(PlayerPage), findsOneWidget);
      expect(find.byKey(navPlayerButtonKey), findsOneWidget);

      // More -> Edit track
      await tester.tap(find.byKey(playerMoreKey));
      await settle(tester);
      await tester.tap(find.text('编辑歌曲'));
      await settle(tester);
      expect(find.byType(TrackEditPage), findsOneWidget);
      expect(find.byType(TrackEditPage).hitTestable(), findsOneWidget);
      expect(find.byKey(navDiscSurfaceKey), findsNothing);

      Navigator.of(tester.element(find.byType(TrackEditPage))).pop();
      await settle(tester);
      expect(find.byType(TrackEditPage), findsNothing);
      expect(find.byType(PlayerPage), findsOneWidget);
      expect(find.byKey(navPlayerButtonKey), findsOneWidget);
      expect(find.byKey(navDiscSurfaceKey), findsNothing);

      // More -> Track info
      await tester.tap(find.byKey(playerMoreKey));
      await settle(tester);
      await tester.tap(find.text('歌曲信息'));
      await settle(tester);
      expect(find.byType(TrackInfoPage), findsOneWidget);
      expect(find.byKey(const Key('track-info-edit')).hitTestable(), findsOneWidget);

      // Edit from song info stays above the local player and returns to it.
      await tester.tap(find.byKey(const Key('track-info-edit')));
      await settle(tester);
      expect(find.byType(TrackEditPage).hitTestable(), findsOneWidget);
      Navigator.of(tester.element(find.byType(TrackEditPage))).pop();
      await settle(tester);
      expect(find.byKey(const Key('track-info-edit')).hitTestable(), findsOneWidget);

      Navigator.of(tester.element(find.byType(TrackInfoPage))).pop();
      await settle(tester);
      expect(find.byType(TrackInfoPage), findsNothing);
      expect(find.byType(PlayerPage), findsOneWidget);
      expect(find.byKey(navPlayerButtonKey), findsOneWidget);
      expect(find.byKey(navDiscSurfaceKey), findsNothing);

      // Dismiss player returns to the originating branch.
      await tester.tap(find.byKey(playerBackKey));
      await settle(tester);
      expect(find.byType(PlayerPage), findsNothing);
      expect(find.byKey(navDiscSurfaceKey), findsOneWidget);
      final router = GoRouter.of(tester.element(find.byKey(navDiscSurfaceKey)));
      expect(router.routerDelegate.currentConfiguration.uri.path, branch);
    }
  });
}
