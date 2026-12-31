// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/ui/controls.dart';
import 'package:minusic/ui/haptics.dart';
import 'package:minusic/ui/surfaces.dart';

import 'helpers.dart';

Future<void> _flushHaptics() async {
  await Future<void>.delayed(const Duration(milliseconds: 1));
  await Future<void>.delayed(Duration.zero);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<Object?> haptics;
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    haptics = <Object?>[];
    AppHaptics.resetForTest();
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments);
      return null;
    });
  });

  tearDown(() async {
    AppHaptics.resetForTest();
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
  });

  group('AppHaptics', () {
    for (final entry in {
      HapticLevel.soft: 'lightImpact',
      HapticLevel.standard: 'mediumImpact',
      HapticLevel.crisp: 'heavyImpact',
    }.entries) {
      test('maps main action for ${entry.key}', () async {
        AppHaptics.level = entry.key;
        AppHaptics.mediumImpact();
        await _flushHaptics();
        expect(haptics.single, 'HapticFeedbackType.${entry.value}');
      });
    }
    test('synchronous burst keeps only the latest trigger', () async {
      AppHaptics.selectionClick();
      AppHaptics.lightImpact();
      AppHaptics.mediumImpact();
      await _flushHaptics();
      expect(haptics, ['HapticFeedbackType.mediumImpact']);
    });

    test('short-window repeat is throttled and later calls recover', () async {
      AppHaptics.selectionClick();
      await _flushHaptics();
      expect(haptics, ['HapticFeedbackType.selectionClick']);

      AppHaptics.mediumImpact();
      await _flushHaptics();
      expect(haptics, ['HapticFeedbackType.selectionClick']);

      await Future<void>.delayed(const Duration(milliseconds: 45));
      AppHaptics.lightImpact();
      await _flushHaptics();
      expect(haptics, ['HapticFeedbackType.selectionClick', 'HapticFeedbackType.lightImpact']);
    });

    test('heavy destructive feedback fires at most once per flow', () async {
      AppHaptics.heavyImpactOnce();
      AppHaptics.heavyImpactOnce();
      await _flushHaptics();
      expect(haptics, ['HapticFeedbackType.heavyImpact']);

      AppHaptics.endFlow();
      await Future<void>.delayed(const Duration(milliseconds: 45));
      AppHaptics.heavyImpactOnce();
      await _flushHaptics();
      expect(haptics, ['HapticFeedbackType.heavyImpact', 'HapticFeedbackType.heavyImpact']);
    });

    testWidgets('UiSegmentedCapsule emits selection click for a new segment', (tester) async {
      String value = 'a';
      await tester.pumpWidget(
        wrapWithTheme(
          StatefulBuilder(
            builder: (context, setState) => UiSegmentedCapsule<String>(
              value: value,
              segments: const [
                UiSegment(value: 'a', label: 'A'),
                UiSegment(value: 'b', label: 'B'),
              ],
              onChanged: (next) => setState(() => value = next),
            ),
          ),
        ),
      );
      await tester.tap(find.text('B'));
      await tester.pump();
      expect(value, 'b');
      expect(haptics, ['HapticFeedbackType.selectionClick']);
    });

    testWidgets('UiSlider emits selection click only when a step snaps', (tester) async {
      var changed = 0.0;
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 200,
            child: UiSlider(value: 0, min: 0, max: 4, step: 1, onChanged: (next) => changed = next),
          ),
        ),
      );
      final rect = tester.getRect(find.byType(UiSlider));
      await tester.tapAt(Offset(rect.left + rect.width * 0.2, rect.center.dy));
      await tester.pump();
      expect(changed, 1);
      expect(haptics, ['HapticFeedbackType.selectionClick']);
    });

    testWidgets('UiListRow long press emits medium impact', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(UiListRow(title: const Text('Row'), onLongPress: () {})),
      );
      await tester.longPress(find.text('Row'));
      await tester.pump();
      expect(haptics, ['HapticFeedbackType.mediumImpact']);
    });
  });
}
