import 'package:drift/native.dart';
// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/app.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/library_repository.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/onboarding/data/permission_repository.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_engine.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/ui/player_page.dart';
import 'package:minusic/shared/widgets/floating_nav_bar.dart';

class _GrantedPermission implements AudioPermissionRepository {
  @override
  Future<PermissionSnapshot> status() async =>
      const PermissionSnapshot(AudioPermissionStatus.granted);
  @override
  Future<PermissionSnapshot> request() async =>
      const PermissionSnapshot(AudioPermissionStatus.granted);
  @override
  Future<bool> openSystemSettings() async => true;
}

class _EmptyLibrary extends LibraryRepository {
  @override
  Future<Track?> findTrackById(String trackId) async => null;
  @override
  Stream<List<Track>> watchTracks(TrackQuery query) => Stream.value(const []);
  @override
  Future<List<Track>> loadTracks(TrackQuery query) async => const [];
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
  Future<bool> hasTracks() async => false;
  @override
  Stream<String> watchChanges() => const Stream.empty();
}

class _IdleEngine implements PlaybackEngine {
  @override
  PlaybackSnapshot snapshot = const PlaybackSnapshot();
  @override
  Track? currentTrack;
  @override
  Stream<PlaybackSnapshot> watchSnapshot() => const Stream.empty();
  @override
  QueueSnapshot get queueSnapshot => QueueSnapshot.empty();
  @override
  String? get currentEntryId => null;
  @override
  Future<PlaybackSnapshot> play(String requestId, String trackId, TrackQuery sourceQuery) async =>
      snapshot;
  @override
  Future<PlaybackSnapshot> playTracks(
    String requestId,
    List<Track> tracks,
    String trackId, {
    List<String>? entryIds,
    String? selectedEntryId,
  }) async => snapshot;
  @override
  Future<PlaybackSnapshot> togglePlayPause(String requestId) async => snapshot;
  @override
  Future<PlaybackSnapshot> playExplicit(String requestId) async => snapshot;
  @override
  Future<PlaybackSnapshot> pauseExplicit(String requestId) async => snapshot;
  @override
  Future<PlaybackSnapshot> jumpToEntry(String requestId, String entryId) async => snapshot;
  @override
  Future<QueueRemoveResult> removeQueueEntry(String requestId, String entryId) async =>
      QueueRemoveResult(removed: false, removedCurrent: false, snapshot: snapshot);
  @override
  Future<QueueEditResult> queueNext(String trackId) async =>
      const QueueEditResult(entryId: 'q1', queueVersion: 1);
  @override
  Future<QueueEditResult> appendQueue(String trackId) async =>
      const QueueEditResult(entryId: 'q2', queueVersion: 1);
  @override
  Future<QueueEditResult?> undoQueueEdit(String entryId) async => null;
  @override
  Future<PlaybackSnapshot> next(String requestId) async => snapshot;
  @override
  Future<PlaybackSnapshot> previous(String requestId) async => snapshot;
  @override
  Future<PlaybackSnapshot> seek(String requestId, int positionMs) async => snapshot;
  @override
  Future<PlaybackSnapshot> setMode(String requestId, PlaybackMode mode) async => snapshot;
  @override
  Future<PlaybackSnapshot> retryCurrent(String requestId) async => snapshot;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('all /settings and /settings/* routes hide nav and mini disc, non-settings do not', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = AppDatabase.forTest(NativeDatabase.memory());
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        audioPermissionRepositoryProvider.overrideWithValue(_GrantedPermission()),
        libraryRepositoryProvider.overrideWithValue(_EmptyLibrary()),
        playbackEngineProvider.overrideWith((ref) async => _IdleEngine()),
      ],
    );
    addTearDown(container.dispose);
    final semantics = tester.ensureSemantics();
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
    await _settle(tester);

    final routes = [
      '/library/settings',
      '/mine/settings',
      '/mine/settings/appearance',
      '/mine/settings/playback',
      '/mine/settings/about',
      '/mine/settings/backup',
      '/mine/settings/restore',
      '/library/settings/appearance',
      '/library/settings/playback',
      '/library/settings/about',
      '/library/settings/backup',
      '/library/settings/restore',
    ];

    for (final path in routes) {
      GoRouter.of(tester.element(find.byType(Scaffold).first)).go(path);
      await _settle(tester);
      final navOpacity = tester.widget<AnimatedOpacity>(
        find.ancestor(of: find.byType(FloatingNavBar), matching: find.byType(AnimatedOpacity)),
      );
      expect(navOpacity.opacity, 0, reason: path);
      final ignore = tester.widget<IgnorePointer>(
        find.ancestor(of: find.byType(FloatingNavBar), matching: find.byType(IgnorePointer)).first,
      );
      expect(ignore.ignoring, isTrue, reason: path);
      expect(find.semantics.byLabel(RegExp('点按打开正在播放')), findsNothing, reason: path);
    }

    // Non-settings nested route with "settings" in its name still shows mini disc.
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/library/albums/name/settings');
    await _settle(tester);
    final navOpacity = tester.widget<AnimatedOpacity>(
      find.ancestor(of: find.byType(FloatingNavBar), matching: find.byType(AnimatedOpacity)),
    );
    expect(navOpacity.opacity, 1);
    await tester.tap(find.byKey(navCenterKey));
    await _settle(tester);
    expect(find.byType(PlayerPage), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
