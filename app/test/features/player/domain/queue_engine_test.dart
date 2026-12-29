import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/domain/queue_engine.dart';

Track track(String id) => Track(
  id: id,
  title: 'Track $id',
  artistName: 'Artist',
  uri: 'content://audio/$id',
  availability: 'available',
  durationMs: 10000,
);

void main() {
  group('QueueEngine modes', () {
    test('sequence stops at the end and list wraps', () {
      final engine = QueueEngine()..replaceSource([track('a'), track('b')], 'a');

      expect(engine.next()!.entry.track.id, 'b');
      expect(engine.next(), isNull);

      engine.setMode(PlaybackMode.list);
      expect(engine.next()!.entry.track.id, 'a');
    });

    test('single repeat only applies to natural completion', () {
      final engine = QueueEngine()
        ..replaceSource([track('a'), track('b')], 'a')
        ..setMode(PlaybackMode.one);

      expect(engine.next()!.entry.track.id, 'b');
      engine.previous(0);
      expect(engine.next(naturalEnd: true)!.restart, isTrue);
      expect(engine.current!.track.id, 'a');
    });

    test('shuffle preserves current and uses a different source order', () {
      final engine = QueueEngine(random: Random(2))
        ..replaceSource([track('a'), track('b'), track('c')], 'b')
        ..setMode(PlaybackMode.shuffle);

      expect(engine.current!.track.id, 'b');
      expect(engine.snapshot.source.take(2).map((entry) => entry.track.id), ['a', 'b']);
      expect(engine.snapshot.originalSource.map((entry) => entry.track.id), ['a', 'b', 'c']);
    });
  });

  group('QueueEngine manual segment', () {
    test('play next wins over source and append follows remaining manual items', () {
      final engine = QueueEngine()..replaceSource([track('a'), track('b')], 'a');

      final appended = engine.appendQueue(track('x'));
      final next = engine.playNext(track('y'));

      expect(next.entryId, isNot(appended.entryId));
      expect(engine.next()!.entry.track.id, 'y');
      expect(engine.next()!.entry.track.id, 'x');
      expect(engine.next()!.entry.track.id, 'b');
      expect(engine.snapshot.version, greaterThan(1));
    });

    test('changing source preserves pending manual entries', () {
      final engine = QueueEngine()
        ..replaceSource([track('a')], 'a')
        ..appendQueue(track('x'))
        ..replaceSource([track('b'), track('c')], 'b');

      expect(engine.current!.track.id, 'b');
      expect(engine.next()!.entry.track.id, 'x');
      expect(engine.next()!.entry.track.id, 'c');
    });
  });

  test('previous restarts after three seconds and otherwise moves back', () {
    final engine = QueueEngine()..replaceSource([track('a'), track('b')], 'a');
    engine.next();

    expect(engine.previous(3001)!.restart, isTrue);
    expect(engine.current!.track.id, 'b');
    expect(engine.previous(3000)!.entry.track.id, 'a');
  });

  test('queue snapshot round trip retains duplicate manual entry identities', () {
    final engine = QueueEngine()
      ..replaceSource([track('a')], 'a')
      ..appendQueue(track('x'))
      ..appendQueue(track('x'));
    final restored = QueueEngine.fromSnapshot(engine.snapshot);

    expect(restored.snapshot.manual.length, 2);
    expect(restored.snapshot.manual[0].entryId, isNot(restored.snapshot.manual[1].entryId));
    expect(restored.snapshot.toJson(), engine.snapshot.toJson());
  });

  test('restored source current retains previous navigation semantics', () {
    final engine = QueueEngine()..replaceSource([track('a'), track('b')], 'a');
    engine.next();
    final restored = QueueEngine.fromSnapshot(QueueSnapshot.decode(engine.snapshot.encode()));

    expect(restored.previous(0)!.entry.track.id, 'a');
  });

  test('duplicate source tracks keep independent playlist entry identities', () {
    final engine = QueueEngine()
      ..replaceSource(
        [track('a'), track('a'), track('b')],
        'a',
        entryIds: ['item-1', 'item-2', 'item-3'],
        selectedEntryId: 'item-2',
      );

    expect(engine.current!.entryId, 'item-2');
    expect(engine.snapshot.source.map((entry) => entry.entryId).toSet(), hasLength(3));
    expect(engine.next()!.entry.entryId, 'item-3');
  });

  test('shuffle only reorders the unplayed source tail', () {
    final engine = QueueEngine(random: Random(3))
      ..replaceSource([track('a'), track('b'), track('c'), track('d')], 'a');
    engine.next();
    engine.setMode(PlaybackMode.shuffle);

    expect(engine.current!.track.id, 'b');
    expect(engine.snapshot.source.take(2).map((entry) => entry.track.id), ['a', 'b']);
    expect(engine.snapshot.source.skip(2).map((entry) => entry.track.id), containsAll(['c', 'd']));
  });
  test('leaving shuffle with a manual current remaps the source cursor', () {
    // Seed 1 shuffles [a,b,c,d,e] (current a) to [a,d,c,e,b].
    final engine = QueueEngine(random: Random(1))
      ..replaceSource([track('a'), track('b'), track('c'), track('d'), track('e')], 'a')
      ..setMode(PlaybackMode.shuffle);
    expect(engine.next()!.entry.track.id, 'd');
    engine.appendQueue(track('x'));
    expect(engine.next()!.entry.track.id, 'x');

    engine.setMode(PlaybackMode.sequence);

    // Playback resumes after d in the original order, not after whatever
    // happens to sit at the shuffled cursor index.
    expect(engine.next()!.entry.track.id, 'e');
  });

  test('removeManual only undoes the most recent manual edit', () {
    final engine = QueueEngine()..replaceSource([track('a')], 'a');
    final first = engine.appendQueue(track('x'));
    final second = engine.appendQueue(track('y'));

    expect(engine.removeManual(first.entryId), isNull);
    expect(engine.snapshot.manual, hasLength(2));
    expect(engine.removeManual(second.entryId), isNotNull);
    expect(engine.removeManual(second.entryId), isNull);
    expect(engine.snapshot.manual.single.track.id, 'x');
    // The scoped-undo marker survives a snapshot round trip.
    final restored = QueueEngine.fromSnapshot(QueueSnapshot.decode(engine.snapshot.encode()));
    expect(restored.removeManual(first.entryId), isNull);
  });

  // Regression (review P1-3): rebasing a loading candidate from the live
  // queue must not resurrect a manual entry the candidate already
  // consumed as its current track.
  test('rebasePendingFrom does not resurrect the consumed manual entry', () {
    final live = QueueEngine()..replaceSource([track('a'), track('b')], 'a');
    final manual = live.appendQueue(track('x'));
    live.appendQueue(track('y'));
    final latest = live.snapshot;

    // Candidate consumed x during loading (current = x, manual = [y]
    // locally), then rebases pending edits from the live snapshot whose
    // manual list still contains x.
    final candidate = QueueEngine.fromSnapshot(latest);
    expect(candidate.next()!.entry.track.id, 'x');
    candidate.rebasePendingFrom(latest);

    expect(
      candidate.snapshot.manual.map((entry) => entry.entryId),
      isNot(contains(manual.entryId)),
    );
    expect(candidate.next()!.entry.track.id, 'y');
    expect(candidate.next()!.entry.track.id, 'b');
  });
}
