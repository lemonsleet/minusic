import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_engine.dart';

ProviderContainer _container(Object source) {
  if (source is BuildContext) return ProviderScope.containerOf(source);
  if (source is ProviderContainer) return source;
  throw ArgumentError.value(source, 'source', 'Expected BuildContext or ProviderContainer');
}

Future<PlaybackEngine> _engine(ProviderContainer container) {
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
    await engine.play(request, trackId, params.toQuery(limit: 100000));
  } catch (_) {
    // Playback errors surface through the playback snapshot and player UI;
    // there is no toast/undo banner channel anymore.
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
  if (selected?.availability == 'revoked') return;
  final request = 'launch-$reason-${DateTime.now().microsecondsSinceEpoch}';
  try {
    final engine = await _engine(container);
    await engine.playTracks(
      request,
      tracks,
      trackId,
      entryIds: entryIds,
      selectedEntryId: selectedEntryId,
    );
  } catch (_) {
    // See launchPlayback: errors surface via the playback snapshot.
  }
}
