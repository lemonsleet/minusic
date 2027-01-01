import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/collections/data/history_repository.dart';
import 'package:minusic/features/player/data/just_audio_playback_gateway.dart';
import 'package:minusic/features/player/data/library_playback_track_resolver.dart';
import 'package:minusic/features/player/data/notification_permission_repository.dart';
import 'package:minusic/features/player/data/playback_bootstrap.dart';
import 'package:minusic/features/player/data/playback_snapshot_repository.dart';
import 'package:minusic/features/player/domain/play_history_tracker.dart';
import 'package:minusic/features/player/domain/playback_audio_gateway.dart';
import 'package:minusic/features/player/domain/playback_controller.dart';
import 'package:minusic/features/player/domain/playback_engine.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';

final playbackTrackResolverProvider = Provider<PlaybackTrackResolver>(
  (ref) => LibraryPlaybackTrackResolver(ref.watch(libraryRepositoryProvider)),
);

final playbackAudioGatewayProvider = FutureProvider<PlaybackAudioGateway>((ref) async {
  final gateway = await JustAudioPlaybackGateway.create();
  ref.onDispose(gateway.dispose);
  void applySettings(AppSettings? settings) {
    if (settings == null) return;
    gateway.updateTransition(
      mode: switch (settings.transition) {
        TransitionChoice.off => SongTransition.off,
        TransitionChoice.crossfade => SongTransition.crossfade,
        _ => SongTransition.gapless,
      },
      seconds: settings.transitionSeconds,
    );
    gateway.updateCrossfade(enabled: settings.crossfadeEnabled, seconds: settings.crossfadeSeconds);
  }

  applySettings(ref.read(appSettingsProvider).value);
  ref.listen(appSettingsProvider, (_, next) => applySettings(next.value));
  return gateway;
});

final notificationPermissionRepositoryProvider = FutureProvider<PlaybackNotificationPermission>((
  ref,
) async {
  final gateway = await PermissionHandlerNotificationGateway.create();
  return NotificationPermissionRepository(
    gateway: gateway,
    store: DriftNotificationRequestStore(ref.watch(appDatabaseProvider)),
  );
});

final playbackSnapshotRepositoryProvider = Provider<PlaybackSnapshotRepository>(
  (ref) => DriftPlaybackSnapshotRepository(ref.watch(appDatabaseProvider)),
);

final failedTracksProvider = Provider<ValueNotifier<Set<String>>>((ref) {
  final notifier = ValueNotifier<Set<String>>(const {});
  ref.onDispose(notifier.dispose);
  return notifier;
});

final playbackEngineProvider = FutureProvider<PlaybackEngine>((ref) async {
  final snapshots = ref.watch(playbackSnapshotRepositoryProvider);
  final failed = ref.watch(failedTracksProvider);
  final store = snapshots is DriftPlaybackSnapshotRepository ? snapshots : null;
  final ids = await store?.readFailed() ?? <String>{};
  if (!ref.mounted) throw StateError('disposed');
  failed.value = ids;
  final controller = PlaybackController(
    failedTracks: ids,
    onFailedTracksChanged: (ids) {
      if (!ref.mounted) return;
      failed.value = ids;
      unawaited(
        store?.saveFailed(ids).catchError((Object error) {
          debugPrint('Could not persist failed tracks: $error');
        }),
      );
    },
    trackResolver: ref.watch(playbackTrackResolverProvider),
    audioGateway: await ref.watch(playbackAudioGatewayProvider.future),
    snapshotRepository: snapshots,
    notificationPermission: await ref.watch(notificationPermissionRepositoryProvider.future),
    mediaControlBridge: playbackMediaControlBridge,
    history: PlayHistoryTracker(
      record: (trackId, listenedMs) =>
          ref.read(historyRepositoryProvider).recordPlay(trackId, listenedMs),
    ),
  );
  ref.onDispose(controller.dispose);
  void applySettings(AppSettings? settings) {
    if (settings == null) return;
    controller.skipErrors = settings.skipErrors;
  }

  applySettings(ref.read(appSettingsProvider).value);
  ref.listen(appSettingsProvider, (_, next) => applySettings(next.value));
  // One-shot: await first settings emission (value may still be null at
  // restore time, which used to silently skip autoplay). Timeout/error
  // falls back to no autoplay rather than hanging engine startup.
  final firstSettings = Completer<AppSettings?>();
  final sub = ref.listen(appSettingsProvider, (_, next) {
    if (!firstSettings.isCompleted && next.value != null) {
      firstSettings.complete(next.value);
    }
  }, fireImmediately: true);
  await controller.restore();
  AppSettings? settings;
  try {
    settings = await firstSettings.future.timeout(const Duration(seconds: 2));
  } catch (_) {
    settings = ref.read(appSettingsProvider).value;
  } finally {
    sub.close();
  }
  if (settings?.autoPlayOnLaunch == true && controller.currentTrack != null) {
    if (controller.isFailed(controller.currentTrack!.id)) {
      await controller.next('autoplay-skip', naturalEnd: true);
    } else {
      await controller.togglePlayPause('autoplay-on-launch');
    }
  }
  return controller;
});

final playbackSnapshotProvider = StreamProvider<PlaybackSnapshot>((ref) async* {
  final engine = await ref.watch(playbackEngineProvider.future);
  yield engine.snapshot;
  yield* engine.watchSnapshot();
});
