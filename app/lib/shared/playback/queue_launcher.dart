import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_engine.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/overlay/overlay_providers.dart';

ProviderContainer _container(Object source) {
  if (source is BuildContext) return ProviderScope.containerOf(source);
  if (source is ProviderContainer) return source;
  throw ArgumentError.value(source, 'source', 'Expected BuildContext or ProviderContainer');
}

void _feedback(ProviderContainer container, String message, {bool important = true}) {
  try {
    if (important) {
      container
          .read(importantAlertProvider.notifier)
          .show(ImportantAlertData(dedupKey: 'playback-launch', title: message));
    } else {
      container.read(messageToastProvider.notifier).show(message);
    }
  } on StateError {
    // The owning ProviderScope was disposed while an async request was in flight.
  }
}

Future<PlaybackEngine> _engine(ProviderContainer container) async {
  final ready = container.read(playbackEngineProvider).value;
  if (ready == null) {
    final l10n = await AppLocalizations.delegate.load(const Locale('zh'));
    _feedback(container, l10n.playbackPreparing, important: false);
  }
  return container.read(playbackEngineProvider.future);
}

/// Starts playback using the same ordered list currently shown on screen.
Future<void> launchPlayback(
  Object source, {
  required String trackId,
  required TrackListParams params,
  List<Track>? tracks,
  String reason = 'list',
}) async {
  if (tracks != null) {
    return launchPlaybackFromTracks(source, tracks: tracks, trackId: trackId, reason: reason);
  }
  final container = _container(source);
  final request = 'launch-$reason-${DateTime.now().microsecondsSinceEpoch}';
  try {
    final engine = await _engine(container);
    final snapshot = await engine.play(request, trackId, params.toQuery(limit: 100000));
    if (snapshot.error != null) {
      _feedback(container, snapshot.error!, important: true);
    }
  } catch (_) {
    final l10n = await AppLocalizations.delegate.load(const Locale('zh'));
    _feedback(container, l10n.playbackFailed);
  }
}

/// Plays an explicit ordered list (library, playlist detail, search results):
/// the visible list becomes the queue in exactly its displayed order.
Future<void> launchPlaybackFromTracks(
  Object source, {
  required List<Track> tracks,
  required String trackId,
  List<String>? entryIds,
  String? selectedEntryId,
  String reason = 'tracks',
}) async {
  final container = _container(source);
  final selected = tracks.where((track) => track.id == trackId).firstOrNull;
  if (selected?.availability == 'revoked') {
    final l10n = await AppLocalizations.delegate.load(const Locale('zh'));
    _feedback(container, l10n.availabilityRevoked);
    return;
  }
  final request = 'launch-$reason-${DateTime.now().microsecondsSinceEpoch}';
  try {
    final engine = await _engine(container);
    final snapshot = await engine.playTracks(
      request,
      tracks,
      trackId,
      entryIds: entryIds,
      selectedEntryId: selectedEntryId,
    );
    if (snapshot.error != null) {
      _feedback(container, snapshot.error!, important: true);
    }
  } catch (_) {
    final l10n = await AppLocalizations.delegate.load(const Locale('zh'));
    _feedback(container, l10n.playbackFailed);
  }
}
