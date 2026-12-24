import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';

void main() {
  test('only the most recent action stays undoable', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(undoControllerProvider.notifier);
    final reverted = <String>[];

    notifier.push(UndoAction(message: 'first', revert: () async => reverted.add('first')));
    notifier.push(UndoAction(message: 'second', revert: () async => reverted.add('second')));

    expect(container.read(undoControllerProvider)!.message, 'second');
    await notifier.undo();
    expect(reverted, ['second']);
    expect(container.read(undoControllerProvider), isNull);
    expect(await notifier.undo(), isFalse);
    expect(reverted, ['second']);
  });

  test('a failed old undo cannot replace a newer action', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(undoControllerProvider.notifier);
    final gate = Completer<void>();
    notifier.push(UndoAction(message: 'first', revert: () => gate.future));
    final undoing = notifier.undo();
    notifier.push(UndoAction(message: 'second'));
    gate.completeError(StateError('write failed'));

    expect(await undoing, isFalse);
    expect(container.read(undoControllerProvider)!.message, 'second');
  });

  test('a failed undo cannot resurrect an action cleared in flight', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(undoControllerProvider.notifier);
    final gate = Completer<void>();
    notifier.push(UndoAction(message: 'first', revert: () => gate.future));
    final undoing = notifier.undo();
    notifier.clear();
    gate.completeError(StateError('write failed'));

    expect(await undoing, isFalse);
    expect(container.read(undoControllerProvider), isNull);
  });

  test('a failed revert keeps the action so the user can retry', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(undoControllerProvider.notifier);
    var attempts = 0;
    notifier.push(
      UndoAction(
        message: 'will fail',
        revert: () async {
          attempts += 1;
          if (attempts == 1) throw StateError('write failed');
        },
      ),
    );

    expect(await notifier.undo(), isFalse);
    expect(container.read(undoControllerProvider), isNotNull);
    expect(await notifier.undo(), isTrue);
    expect(attempts, 2);
  });
}
