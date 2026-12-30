// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/ui/icons.dart';

void main() {
  group('MinusicIcons', () {
    test('core icon set covers all design-required glyphs', () {
      const required = [
        'play',
        'pause',
        'skipBack',
        'skipForward',
        'list',
        'repeat',
        'repeat1',
        'shuffle',
        'heart',
        'search',
        'settings',
        'disc',
        'back',
        'plus',
        'check',
        'close',
        'more',
        'edit',
        'trash',
      ];
      for (final name in required) {
        final icon = MinusicIcons.byName(name);
        expect(icon.name, name, reason: 'missing icon: $name');
        expect(icon.path, isNotEmpty, reason: '$name has empty path');
      }
    });

    test('all icon paths parse without errors', () {
      for (final icon in MinusicIcons.all) {
        final path = SvgPathParser.parse(icon.path);
        expect(path, isNotNull, reason: '${icon.name} failed to parse');
      }
    });

    test('byName returns music fallback for unknown names', () {
      expect(MinusicIcons.byName('nonexistent').name, 'music');
    });

    test('filled variants have filled=true', () {
      expect(MinusicIcons.playFilled.filled, isTrue);
      expect(MinusicIcons.heartFilled.filled, isTrue);
      expect(MinusicIcons.play.filled, isFalse);
      expect(MinusicIcons.heart.filled, isFalse);
    });
  });

  group('MinusicIcon widget', () {
    testWidgets('renders CustomPaint with correct size', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(child: MinusicIcon(MinusicIcons.play, size: 24, color: Colors.red)),
          ),
        ),
      );

      final customPaint = tester.widget<CustomPaint>(
        find.descendant(of: find.byType(MinusicIcon), matching: find.byType(CustomPaint)),
      );
      expect(customPaint.size, const Size.square(24));
    });

    testWidgets('excludes semantics by default (decorative)', (tester) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: MinusicIcon(MinusicIcons.heart))));

      // Default: decorative icon is wrapped in ExcludeSemantics.
      expect(
        find.descendant(of: find.byType(MinusicIcon), matching: find.byType(ExcludeSemantics)),
        findsOneWidget,
      );
    });

    testWidgets('provides Semantics when semanticLabel is set', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: MinusicIcon(MinusicIcons.heart, semanticLabel: '收藏')),
        ),
      );

      expect(
        find.byWidgetPredicate((w) => w is Semantics && w.properties.label == '收藏'),
        findsOneWidget,
      );
    });
  });
}
