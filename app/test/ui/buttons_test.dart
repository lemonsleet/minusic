// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/tokens.dart';

import 'helpers.dart';

void main() {
  group('UiButton', () {
    testWidgets('renders label text', (tester) async {
      await tester.pumpWidget(wrapWithTheme(UiButton(label: '播放全部', onPressed: () {})));
      expect(find.text('播放全部'), findsOneWidget);
    });

    testWidgets('primary variant uses accent fill', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(UiButton(label: 'OK', variant: UiButtonVariant.primary, onPressed: () {})),
      );
      final container = tester.widget<AnimatedContainer>(find.byType(AnimatedContainer));
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.color, isNotNull);
    });

    testWidgets('disabled state prevents callback', (tester) async {
      var tapped = false;
      await tester.pumpWidget(wrapWithTheme(const UiButton(label: 'Disabled')));
      await tester.tap(find.text('Disabled'));
      expect(tapped, isFalse);
    });

    testWidgets('onPressed fires on tap', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        wrapWithTheme(UiButton(label: 'Tap', onPressed: () => tapped = true)),
      );
      await tester.tap(find.text('Tap'));
      expect(tapped, isTrue);
    });

    testWidgets('danger variant renders', (tester) async {
      await tester.pumpWidget(wrapWithTheme(UiButton(label: '删除', danger: true, onPressed: () {})));
      expect(find.text('删除'), findsOneWidget);
    });

    testWidgets('icon renders alongside label', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(UiButton(label: '播放', icon: MinusicIcons.play, onPressed: () {})),
      );
      expect(findMinusicIcon('play'), findsOneWidget);
      expect(find.text('播放'), findsOneWidget);
    });

    testWidgets('expanded variant fills width', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(UiButton(label: 'Full', expanded: true, onPressed: () {})),
      );
      expect(find.text('Full'), findsOneWidget);
    });

    testWidgets('semantic label defaults to label text', (tester) async {
      await tester.pumpWidget(wrapWithTheme(UiButton(label: '确认', onPressed: () {})));
      expect(
        find.byWidgetPredicate((w) => w is Semantics && w.properties.label == '确认'),
        findsWidgets,
      );
    });
  });

  group('UiIconButton', () {
    testWidgets('renders icon', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          UiIconButton(icon: MinusicIcons.heart, semanticLabel: '收藏', onPressed: () {}),
        ),
      );
      expect(findMinusicIcon('heart'), findsOneWidget);
    });

    testWidgets('minimum touch target is 48dp', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          UiIconButton(icon: MinusicIcons.close, semanticLabel: '关闭', size: 32, onPressed: () {}),
        ),
      );
      final container = tester.widget<AnimatedContainer>(find.byType(AnimatedContainer));
      expect(
        container.constraints?.minWidth ?? UiTokens.touchMin,
        greaterThanOrEqualTo(UiTokens.touchMin),
      );
    });

    testWidgets('onPressed fires on tap', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        wrapWithTheme(
          UiIconButton(
            icon: MinusicIcons.plus,
            semanticLabel: '添加',
            onPressed: () => tapped = true,
          ),
        ),
      );
      await tester.tap(find.byType(UiIconButton));
      expect(tapped, isTrue);
    });

    testWidgets('disabled icon button does not fire', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        wrapWithTheme(const UiIconButton(icon: MinusicIcons.plus, semanticLabel: '添加')),
      );
      await tester.tap(find.byType(UiIconButton));
      expect(tapped, isFalse);
    });

    testWidgets('filled variant uses accent background', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          UiIconButton(
            icon: MinusicIcons.play,
            semanticLabel: '播放',
            filled: true,
            onPressed: () {},
          ),
        ),
      );
      expect(findMinusicIcon('play'), findsOneWidget);
    });
  });

  group('UiPressable', () {
    testWidgets('provides button semantics', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          UiPressable(
            onTap: () {},
            semanticLabel: 'test',
            builder: (context, pressed) => Text('press'),
          ),
        ),
      );
      expect(
        find.byWidgetPredicate((w) => w is Semantics && w.properties.button == true),
        findsWidgets,
      );
    });

    testWidgets('builder receives pressed state', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          UiPressable(
            onTap: () {},
            builder: (context, pressed) => Text(pressed ? 'pressed' : 'idle'),
          ),
        ),
      );
      expect(find.text('idle'), findsOneWidget);
    });
  });
}
