import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/domain/playback_start_order.dart';
import 'package:minusic/features/player/domain/queue_engine.dart';

Track _track(String id) => Track(
  id: id,
  title: '歌曲 $id',
  artistName: '测试歌手',
  uri: 'content://audio/$id',
  availability: 'available',
);

void main() {
  final tracks = [for (var i = 0; i < 6; i++) _track('t$i')];

  test('empty library stays empty in every mode', () {
    for (final mode in PlaybackMode.values) {
      expect(orderAllMusicForMode(const [], mode, random: Random(1)), isEmpty);
    }
  });

  test('sequence, list loop and single loop keep the library order', () {
    for (final mode in [PlaybackMode.sequence, PlaybackMode.list, PlaybackMode.one]) {
      final ordered = orderAllMusicForMode(tracks, mode, random: Random(1));
      expect(ordered.map((track) => track.id).toList(), tracks.map((track) => track.id).toList());
      expect(identical(ordered, tracks), isFalse);
    }
  });

  test('shuffle rotates a random track to the front and keeps every other track', () {
    final expectedPick = Random(7).nextInt(tracks.length);
    final ordered = orderAllMusicForMode(tracks, PlaybackMode.shuffle, random: Random(7));
    expect(ordered.first.id, tracks[expectedPick].id);
    expect(ordered.skip(1).map((track) => track.id).toList(), [
      for (var i = 0; i < tracks.length; i++)
        if (i != expectedPick) tracks[i].id,
    ]);
  });

  test('shuffle queue reaches every track exactly once from the random lead', () {
    final ordered = orderAllMusicForMode(tracks, PlaybackMode.shuffle, random: Random(3));
    final queue = QueueEngine.fromSnapshot(
      QueueSnapshot(
        source: const [],
        originalSource: const [],
        manual: const [],
        current: null,
        sourceCursor: -1,
        manualSerial: 0,
        mode: PlaybackMode.shuffle,
        version: 0,
      ),
      random: Random(11),
    );
    queue.replaceSource(ordered, ordered.first.id);
    final visited = <String>[queue.snapshot.current!.track.id];
    for (var i = 0; i < 20; i++) {
      final next = queue.next();
      if (next == null) break;
      visited.add(next.entry.track.id);
    }
    expect(visited, hasLength(tracks.length));
    expect(visited.toSet(), tracks.map((track) => track.id).toSet());
    expect(queue.snapshot.mode, PlaybackMode.shuffle);
  });
}
