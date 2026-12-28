import 'dart:collection';
import 'dart:math';

import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/domain/playback_models.dart';

/// Orders "all music" for a cold start without changing the active playback
/// mode. Shuffle rotates a random track to the front so the queue engine's
/// in-place shuffle still covers every remaining track; sequence, list-loop
/// and single-loop keep the library's stable order.
List<Track> orderAllMusicForMode(List<Track> tracks, PlaybackMode mode, {Random? random}) {
  if (tracks.isEmpty) return const <Track>[];
  // O(1) view instead of copying a potentially huge library on the UI
  // isolate during the disc-flight animation.
  if (mode != PlaybackMode.shuffle) return UnmodifiableListView<Track>(tracks);
  final pick = (random ?? Random()).nextInt(tracks.length);
  return <Track>[
    tracks[pick],
    for (var i = 0; i < tracks.length; i++)
      if (i != pick) tracks[i],
  ];
}
