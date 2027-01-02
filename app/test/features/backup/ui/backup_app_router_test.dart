import 'dart:async';

import 'package:drift/native.dart';
// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/app.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/features/backup/data/backup_file_gateway.dart';
import 'package:minusic/features/backup/domain/backup_codec.dart';
import 'package:minusic/features/backup/domain/backup_models.dart';
import 'package:minusic/features/backup/ui/backup_page.dart';
import 'package:minusic/features/backup/ui/backup_providers.dart';
import 'package:minusic/features/backup/ui/restore_page.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/collections/ui/mine_page.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/library_platform_gateway.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/onboarding/data/permission_repository.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_engine.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/settings/ui/settings_page.dart';
import 'package:minusic/shared/widgets/floating_nav_bar.dart';

import '../../library/fixtures.dart';

class _Gateway implements BackupFileGateway {
  final docs = <String, String>{};
  String? pickedUri;
  @override
  Future<String?> pickDocument() async => pickedUri;
  @override
  Future<String> readDocument(String uri) async => docs[uri]!;
  @override
  Future<String?> createDocument(String fileName, String contents) async {
    docs[fileName] = contents;
    return fileName;
  }
}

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

class _SilentLibraryGateway implements LibraryPlatformGateway {
  static const _done = ScanEvent.complete(processedCount: 0, isCancelled: true);
  @override
  Stream<ScanEvent> scanAll(String requestId) => Stream.value(_done);
  @override
  Stream<ScanEvent> importSaf(String requestId, List<String> uris) => Stream.value(_done);
  @override
  Stream<ScanEvent> retryFailures(String requestId, List<String> uris) => Stream.value(_done);
  @override
  Future<List<String>> pickAudioFiles() async => const [];
  @override
  Future<String?> pickAudioDirectory() async => null;
  @override
  Future<void> cancelScan(String requestId) async {}
  @override
  Stream<String> watchChanges() => const Stream<String>.empty();
}

class _IdleEngine implements PlaybackEngine {
  @override
  PlaybackSnapshot snapshot = const PlaybackSnapshot();
  @override
  Track? currentTrack;
  @override
  Stream<PlaybackSnapshot> watchSnapshot() => const Stream<PlaybackSnapshot>.empty();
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
  QueueSnapshot get queueSnapshot => QueueSnapshot.empty();
  @override
  String? get currentEntryId => snapshot.currentEntryId;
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
  Future<PlaybackSnapshot> next(String requestId) async => snapshot;
  @override
  Future<PlaybackSnapshot> previous(String requestId) async => snapshot;
  @override
  Future<PlaybackSnapshot> seek(String requestId, int positionMs) async => snapshot;
  @override
  Future<PlaybackSnapshot> setMode(String requestId, PlaybackMode mode) async => snapshot;
  @override
  Future<PlaybackSnapshot> retryCurrent(String requestId) async => snapshot;
  @override
  Future<QueueEditResult> queueNext(String trackId) async =>
      const QueueEditResult(entryId: 'q1', queueVersion: 1);
  @override
  Future<QueueEditResult> appendQueue(String trackId) async =>
      const QueueEditResult(entryId: 'q2', queueVersion: 1);
  @override
  Future<QueueEditResult?> undoQueueEdit(String entryId) async => null;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(() => pumpEventQueue());
  }
}

String _path(GoRouter router) => router.routerDelegate.currentConfiguration.last.matchedLocation;

Future<({ProviderContainer container, GoRouter router})> _pumpProductionApp(
  WidgetTester tester,
  AppDatabase db,
  _Gateway gateway,
) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      audioPermissionRepositoryProvider.overrideWithValue(_GrantedPermission()),
      libraryPlatformGatewayProvider.overrideWithValue(_SilentLibraryGateway()),
      playbackEngineProvider.overrideWith((ref) async => _IdleEngine()),
      backupFileGatewayProvider.overrideWithValue(gateway),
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
  await _settle(tester);
  return (container: container, router: container.read(appRouterProvider));
}

void main() {
  late AppDatabase db;
  late _Gateway gateway;

  setUp(() async {
    db = AppDatabase.forTest(NativeDatabase.memory());
    gateway = _Gateway();
    await db.libraryDao.upsertAudio(scannedAudio());
  });
  tearDown(() async => db.close());

  Future<void> seedBackupThenClearFavorites() async {
    await db.favoriteDao.setFavorite('track-fab096379bd8eb3636966d5649a975de', true);
    final payload = BackupPayload(
      createdAt: DateTime.utc(2026, 12, 24, 12),
      favorites: const [
        FavoriteBackup(trackId: 'track-fab096379bd8eb3636966d5649a975de', addedAtMs: 100),
      ],
      playlists: const [],
      playlistItems: const [],
      history: const [],
      settings: const [SettingBackup(key: 'appearance', value: 'light')],
    );
    gateway.docs['good.json'] = BackupCodec.encode(payload);
    await db.favoriteDao.setFavorite('track-fab096379bd8eb3636966d5649a975de', false);
  }

  Future<void> pickAndConfirm(WidgetTester tester) async {
    await db.libraryDao.setSourceAvailability('media-store', 'revoked');
    gateway.pickedUri = 'good.json';
    await tester.tap(find.text('选择备份文件'));
    await _settle(tester);
    expect(find.text('恢复预览'), findsOneWidget);
    await tester.tap(find.text('先备份当前数据并继续'));
    await _settle(tester);
    await tester.tap(find.text('备份并恢复'));
    await _settle(tester);
  }

  testWidgets(
    'production createAppRouter: Mine gear -> settings -> backup -> restore -> settings -> mine',
    (tester) async {
      await seedBackupThenClearFavorites();
      final (:container, :router) = await _pumpProductionApp(tester, db, gateway);
      expect(_path(router), '/library');
      expect(find.byType(LibraryPage), findsOneWidget);

      await tester.tap(find.byKey(navRightKey));
      await _settle(tester);
      expect(_path(router), '/mine');
      expect(find.byType(MinePage), findsOneWidget);

      await tester.tap(find.byTooltip('设置'));
      await _settle(tester);
      expect(_path(router), '/mine/settings');
      expect(find.byType(SettingsPage), findsOneWidget);

      await tester.tap(find.text('本地备份与恢复'));
      await _settle(tester);
      expect(_path(router), '/mine/settings/backup');
      expect(find.byType(BackupPage), findsOneWidget);

      await tester.tap(find.text('恢复备份'));
      await _settle(tester);
      expect(_path(router), '/mine/settings/restore');
      expect(find.byType(RestorePage), findsOneWidget);

      await pickAndConfirm(tester);

      expect(tester.takeException(), isNull);
      expect(_path(router), '/mine/settings');
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(find.byType(RestorePage), findsNothing);
      expect(find.byType(BackupPage), findsNothing);
      expect(find.textContaining('.safety.json'), findsOneWidget);
      expect(find.textContaining('设备音频'), findsOneWidget);
      expect(await db.favoriteDao.isFavorite('track-fab096379bd8eb3636966d5649a975de'), isTrue);
      expect(await container.read(favoriteCountProvider.future), 1);

      await tester.tap(find.byType(UiIconButton).first);
      await _settle(tester);
      expect(_path(router), '/mine');
      expect(find.byType(MinePage), findsOneWidget);
      expect(find.byType(RestorePage), findsNothing);
      expect(find.textContaining('已恢复，原数据已安全备份'), findsNothing);
    },
  );

  testWidgets(
    'production createAppRouter: library branch restore returns to library settings and keeps shell',
    (tester) async {
      await seedBackupThenClearFavorites();
      final (:container, :router) = await _pumpProductionApp(tester, db, gateway);
      router.go('/library/settings');
      await _settle(tester);
      expect(_path(router), '/library/settings');

      await tester.tap(find.text('本地备份与恢复'));
      await _settle(tester);
      expect(_path(router), '/library/settings/backup');
      await tester.tap(find.text('恢复备份'));
      await _settle(tester);
      expect(_path(router), '/library/settings/restore');

      await pickAndConfirm(tester);

      expect(tester.takeException(), isNull);
      expect(_path(router), '/library/settings');
      expect(find.byType(SettingsPage), findsOneWidget);
      // Settings hides the nav with a 140ms opacity transition: present in
      // tree but fully transparent, non-tappable and semantics-excluded.
      final navOpacity = tester.widget<AnimatedOpacity>(
        find.ancestor(of: find.byKey(navCenterKey), matching: find.byType(AnimatedOpacity)).first,
      );
      expect(navOpacity.opacity, 0);
      expect(await db.favoriteDao.isFavorite('track-fab096379bd8eb3636966d5649a975de'), isTrue);
      expect(await container.read(favoriteCountProvider.future), 1);

      // Leaving to /library (no bottom bar on /settings) or system back must also
      // consume the banner so a later visit never shows stale success (review N2).
      router.go('/library');
      await _settle(tester);
      expect(_path(router), '/library');
      router.go('/mine');
      await _settle(tester);
      await tester.tap(find.byTooltip('设置'));
      await _settle(tester);
      expect(_path(router), '/mine/settings');
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(find.textContaining('已恢复，原数据已安全备份'), findsNothing);
      expect(container.read(lastRestoreResultProvider), isNull);
    },
  );
}
