import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/player/domain/play_history_tracker.dart';

void main() {
  test('a play enters history after 30 seconds of listening', () async {
    final recorded = <String, int>{};
    final tracker = PlayHistoryTracker(
      record: (trackId, listenedMs) async => recorded[trackId] = listenedMs,
    );
    tracker.beginTrack(entryId: 'e1', trackId: 'track-1');
    for (var seconds = 1; seconds <= 29; seconds += 1) {
      tracker.onPosition(positionMs: seconds * 1000, playing: true, durationMs: 240000);
    }
    expect(recorded, isEmpty);
    tracker.onPosition(positionMs: 30000, playing: true, durationMs: 240000);
    expect(recorded, {'track-1': 30000});
  });

  test('a short track qualifies at half its duration instead of 30 seconds', () async {
    final recorded = <String>[];
    final tracker = PlayHistoryTracker(record: (trackId, _) async => recorded.add(trackId));
    tracker.beginTrack(entryId: 'e1', trackId: 'short');
    for (var seconds = 1; seconds < 20; seconds += 1) {
      tracker.onPosition(positionMs: seconds * 1000, playing: true, durationMs: 40000);
    }
    expect(recorded, isEmpty);
    tracker.onPosition(positionMs: 20000, playing: true, durationMs: 40000);
    expect(recorded, ['short']);
  });

  test('seeking forward does not count as listening', () async {
    final recorded = <String>[];
    final tracker = PlayHistoryTracker(record: (trackId, _) async => recorded.add(trackId));
    tracker.beginTrack(entryId: 'e1', trackId: 'track-1');
    tracker.onPosition(positionMs: 1000, playing: true, durationMs: 300000);
    tracker.onPosition(positionMs: 120000, playing: true, durationMs: 300000);
    tracker.onPosition(positionMs: 121000, playing: true, durationMs: 300000);
    expect(recorded, isEmpty);
    expect(tracker.accumulatedMs, 2000);
  });

  test('time while paused is not accumulated', () async {
    final tracker = PlayHistoryTracker(record: (trackId, _) async {});
    tracker.beginTrack(entryId: 'e1', trackId: 'track-1');
    tracker.onPosition(positionMs: 0, playing: true, durationMs: 300000);
    for (var seconds = 1; seconds <= 40; seconds += 1) {
      tracker.onPosition(positionMs: seconds * 1000, playing: false, durationMs: 300000);
    }
    expect(tracker.accumulatedMs, 0);
  });

  test('each play of the same track is tracked as its own session', () async {
    final recorded = <int>[];
    final tracker = PlayHistoryTracker(
      record: (trackId, listenedMs) async => recorded.add(listenedMs),
    );
    tracker.beginTrack(entryId: 'e1', trackId: 'track-1');
    for (var seconds = 1; seconds <= 5; seconds += 1) {
      tracker.onPosition(positionMs: seconds * 1000, playing: true, durationMs: 10000);
    }
    expect(recorded, hasLength(1));
    tracker.beginTrack(entryId: 'e2', trackId: 'track-1');
    for (var seconds = 1; seconds <= 30; seconds += 1) {
      tracker.onPosition(positionMs: seconds * 1000, playing: true, durationMs: 10000);
    }
    expect(recorded, hasLength(2));
  });

  test('seeking near the end does not create a false history row', () {
    final recorded = <int>[];
    final tracker = PlayHistoryTracker(record: (_, listenedMs) async => recorded.add(listenedMs));
    final start = DateTime.utc(2026, 1, 1);
    tracker.beginTrack(entryId: 'e1', trackId: 'track-1');
    tracker.onPosition(positionMs: 1000, playing: true, durationMs: 240000, at: start);
    tracker.onPosition(
      positionMs: 239000,
      playing: true,
      durationMs: 240000,
      at: start.add(const Duration(seconds: 1)),
    );

    expect(
      tracker.onCompleted(durationMs: 240000, at: start.add(const Duration(milliseconds: 1100))),
      isFalse,
    );
    expect(recorded, isEmpty);
  });

  test('natural completion counts sparse events by monotonic listening time', () {
    final recorded = <int>[];
    final tracker = PlayHistoryTracker(record: (_, listenedMs) async => recorded.add(listenedMs));
    final start = DateTime.utc(2026, 1, 1);
    tracker.beginTrack(entryId: 'e1', trackId: 'track-1');
    tracker.onPosition(positionMs: 0, playing: true, durationMs: 240000, at: start);

    expect(
      tracker.onCompleted(durationMs: 240000, at: start.add(const Duration(seconds: 31))),
      isTrue,
    );
    expect(recorded, [31000]);
  });
}
