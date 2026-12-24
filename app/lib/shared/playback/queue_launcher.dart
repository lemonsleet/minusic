import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';

/// Starts playback from a list page. The list itself is the queue source, so
/// 上一首/下一首 follow what the user was looking at (REQ-004).
///
/// Failures stay inline: the player page keeps the previous track, so this only
/// surfaces a warning when the engine reports one.
Future<void> launchPlayback(
  WidgetRef ref, {
  required String trackId,
  required TrackListParams params,
  String reason = 'list',
}) async {
  final engine = ref.read(playbackEngineProvider).value;
  if (engine == null) {
    return;
  }
  final request = 'launch-$reason-${DateTime.now().microsecondsSinceEpoch}';
  final snapshot = await engine.play(request, trackId, params.toQuery(limit: 100000));
  if (snapshot.error != null) {
    ref.read(undoControllerProvider.notifier).pushMessage(snapshot.error!, tone: UndoTone.warning);
  }
}

/// Plays an explicit ordered list (playlist detail, search results): the list
/// itself becomes the queue source, in its displayed order.
Future<void> launchPlaybackFromTracks(
  WidgetRef ref, {
  required List<Track> tracks,
  required String trackId,
  List<String>? entryIds,
  String? selectedEntryId,
  String reason = 'tracks',
}) async {
  final engine = ref.read(playbackEngineProvider).value;
  if (engine == null) return;
  final request = 'launch-$reason-${DateTime.now().microsecondsSinceEpoch}';
  final snapshot = await engine.playTracks(
    request,
    tracks,
    trackId,
    entryIds: entryIds,
    selectedEntryId: selectedEntryId,
  );
  if (snapshot.error != null) {
    ref.read(undoControllerProvider.notifier).pushMessage(snapshot.error!, tone: UndoTone.warning);
  }
}
