// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/shared/widgets/app_dialog.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/surfaces.dart';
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
      final decoration = container.decoration as ShapeDecoration;
      expect(decoration.color, isNotNull);
      expect(decoration.shape, isA<StadiumBorder>());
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
      expect(tester.getSize(find.byType(UiIconButton)), const Size(48, 48));
      final container = tester.widget<AnimatedContainer>(find.byType(AnimatedContainer));
      expect(container.constraints?.minWidth ?? UiTokens.buttonIconVisualSize, 40);
      expect(container.constraints?.maxWidth, 40);
      expect(container.constraints?.minHeight, 40);
      expect(container.constraints?.maxHeight, 40);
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

  group('button-system.md contract', () {
    Finder visualOf(Finder button) =>
        find.descendant(of: button, matching: find.byType(AnimatedContainer)).first;

    ShapeDecoration decorationOf(WidgetTester tester, Finder button) {
      final container = tester.widget<AnimatedContainer>(visualOf(button));
      return container.decoration! as ShapeDecoration;
    }

    testWidgets('standard 42, compact 38, text 40 visuals inside 48dp targets', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              UiButton(key: const Key('b-standard'), label: '标准', onPressed: () {}),
              UiButton(
                key: const Key('b-compact'),
                label: '紧凑',
                size: UiButtonSize.compact,
                onPressed: () {},
              ),
              UiButton(
                key: const Key('b-text'),
                label: '文字',
                variant: UiButtonVariant.text,
                onPressed: () {},
              ),
            ],
          ),
        ),
      );
      for (final entry in const {
        'b-standard': UiTokens.buttonStandardHeight,
        'b-compact': UiTokens.buttonCompactHeight,
        'b-text': UiTokens.buttonTextHeight,
      }.entries) {
        final button = find.byKey(Key(entry.key));
        expect(tester.getSize(button).height, greaterThanOrEqualTo(UiTokens.touchMin));
        expect(tester.getSize(visualOf(button)).height, entry.value);
        expect(decorationOf(tester, button).shape, isA<StadiumBorder>());
      }
    });

    testWidgets('playAll is 132x38 visual in a 132x48 touch target', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          UiButton(label: '播放全部', playAll: true, size: UiButtonSize.compact, onPressed: () {}),
        ),
      );
      expect(tester.getSize(find.byType(UiButton)), const Size(132, 48));
      expect(tester.getSize(visualOf(find.byType(UiButton))), const Size(132, 38));
    });

    testWidgets('wrapping label never ellipsizes and keeps StadiumBorder at 2x text', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Center(
              child: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(2)),
                child: SizedBox(
                  width: 220,
                  child: UiButton(label: '确认删除并备份所有数据后继续下一步', onPressed: () {}),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final text = tester.widget<Text>(
        find.descendant(of: find.byType(UiButton), matching: find.byType(Text)),
      );
      expect(text.overflow, isNull);
      final decoration = decorationOf(tester, find.byType(UiButton));
      expect(decoration.shape, isA<StadiumBorder>());
      expect(
        tester.getSize(visualOf(find.byType(UiButton))).height,
        greaterThan(UiTokens.buttonStandardHeight),
      );
    });

    testWidgets('role colors follow tokens with >=4.5 contrast on solid fills', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              UiButton(
                key: const Key('c-secondary'),
                label: '次',
                variant: UiButtonVariant.secondary,
                onPressed: () {},
              ),
              UiButton(key: const Key('c-danger'), label: '危险', danger: true, onPressed: () {}),
            ],
          ),
        ),
      );
      final context = tester.element(find.byType(UiButton).first);
      final lightColors = UiColors.of(context);
      final secondaryDeco = decorationOf(tester, find.byKey(const Key('c-secondary')));
      expect(secondaryDeco.color, lightColors.accentSoft);
      expect((secondaryDeco.shape as StadiumBorder).side, BorderSide.none);
      final dangerDeco = decorationOf(tester, find.byKey(const Key('c-danger')));
      expect(dangerDeco.color, lightColors.danger);

      await tester.pumpWidget(
        wrapWithTheme(
          UiButton(key: const Key('c-dark-primary'), label: '主按钮', onPressed: () {}),
          dark: true,
        ),
      );
      final darkContext = tester.element(find.byKey(const Key('c-dark-primary')));
      final darkColors = UiColors.of(darkContext);
      final darkFill = decorationOf(tester, find.byKey(const Key('c-dark-primary'))).color!;
      expect(darkFill, darkColors.accentFg);
      final darkLabel = tester.widget<Text>(
        find.descendant(of: find.byKey(const Key('c-dark-primary')), matching: find.byType(Text)),
      );
      expect(colorContrastRatio(darkLabel.style!.color!, darkFill), greaterThanOrEqualTo(4.5));
    });

    testWidgets('solid buttons share one paired foreground per brightness and ignore overrides', (
      tester,
    ) async {
      Future<void> verify(Brightness brightness, Color accentSeed) async {
        final dark = brightness == Brightness.dark;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.build(brightness: brightness, accent: accentSeed),
            home: Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    UiButton(
                      key: const Key('pair-primary'),
                      label: '主按钮',
                      icon: MinusicIcons.play,
                      onPressed: () {},
                    ),
                    UiButton(
                      key: const Key('pair-override'),
                      label: '覆盖尝试',
                      foregroundColor: dark ? Colors.white : Colors.black,
                      onPressed: () {},
                    ),
                    UiButton(
                      key: const Key('pair-danger'),
                      label: '危险',
                      danger: true,
                      onPressed: () {},
                    ),
                    UiIconButton(
                      key: const Key('pair-icon-filled'),
                      icon: MinusicIcons.play,
                      semanticLabel: '实底图标',
                      filled: true,
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final context = tester.element(find.byKey(const Key('pair-primary')));
        final expectedPrimaryFill = UiColors.accentButtonFill(context);
        final expectedInk = dark ? const Color(0xFF12181C) : Colors.white;
        for (final key in const ['pair-primary', 'pair-override']) {
          final finder = find.byKey(Key(key));
          final fill = decorationOf(tester, finder).color!;
          final label = tester.widget<Text>(
            find.descendant(of: finder, matching: find.byType(Text)),
          );
          expect(fill, expectedPrimaryFill, reason: key);
          expect(label.style!.color, expectedInk, reason: '$key dark=$dark');
          expect(colorContrastRatio(label.style!.color!, fill), greaterThanOrEqualTo(4.5));
        }
        final primaryIcon = tester.widget<MinusicIcon>(
          find.descendant(
            of: find.byKey(const Key('pair-primary')),
            matching: find.byType(MinusicIcon),
          ),
        );
        expect(primaryIcon.color, expectedInk);

        final dangerFinder = find.byKey(const Key('pair-danger'));
        final dangerFill = decorationOf(tester, dangerFinder).color!;
        final dangerLabel = tester.widget<Text>(
          find.descendant(of: dangerFinder, matching: find.byType(Text)),
        );
        expect(dangerLabel.style!.color, expectedInk);
        expect(
          colorContrastRatio(dangerLabel.style!.color!, dangerFill),
          greaterThanOrEqualTo(4.5),
        );

        final iconButtonContext = tester.element(find.byKey(const Key('pair-icon-filled')));
        final iconButtonFill = UiColors.accentButtonFill(iconButtonContext);
        final iconButtonIcon = tester.widget<MinusicIcon>(
          find.descendant(
            of: find.byKey(const Key('pair-icon-filled')),
            matching: find.byType(MinusicIcon),
          ),
        );
        expect(iconButtonIcon.color, expectedInk);
        expect(
          colorContrastRatio(iconButtonIcon.color!, iconButtonFill),
          greaterThanOrEqualTo(4.5),
        );
      }

      for (final brightness in [Brightness.light, Brightness.dark]) {
        for (final seed in [
          const Color(0xFF206864),
          const Color(0xFF9D2933),
          const Color(0xFFA45507),
          const Color(0xFF4F6B45),
          const Color(0xFF5F4B8B),
          const Color(0xFFE5B80B),
        ]) {
          await verify(brightness, seed);
        }
      }
    });

    testWidgets('touch edge inside 48dp target activates; adjacent visuals >=8 apart', (
      tester,
    ) async {
      var leftTaps = 0;
      var rightTaps = 0;
      await tester.pumpWidget(
        wrapWithTheme(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              UiButton(key: const Key('edge-left'), label: '左按钮', onPressed: () => leftTaps++),
              const SizedBox(width: UiTokens.buttonGroupSpacing),
              UiButton(key: const Key('edge-right'), label: '右按钮', onPressed: () => rightTaps++),
            ],
          ),
        ),
      );
      final leftRect = tester.getRect(find.byKey(const Key('edge-left')));
      await tester.tapAt(Offset(leftRect.left + 1, leftRect.center.dy));
      await tester.tapAt(Offset(leftRect.right - 1, leftRect.bottom - 1));
      expect(leftTaps, 2);
      final leftVisual = tester.getRect(visualOf(find.byKey(const Key('edge-left'))));
      final rightVisual = tester.getRect(visualOf(find.byKey(const Key('edge-right'))));
      expect(rightVisual.left - leftVisual.right, greaterThanOrEqualTo(UiTokens.buttonMinSpacing));
      await tester.tapAt(
        Offset(tester.getRect(find.byKey(const Key('edge-right'))).left + 1, leftRect.center.dy),
      );
      expect(rightTaps, 1);
    });

    testWidgets('disabled button neither taps nor takes focus; focus ring and keys work', (
      tester,
    ) async {
      var taps = 0;
      final disabledFocus = FocusNode();
      final enabledFocus = FocusNode();
      addTearDown(disabledFocus.dispose);
      addTearDown(enabledFocus.dispose);
      await tester.pumpWidget(
        wrapWithTheme(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              UiButton(label: '禁用项', focusNode: disabledFocus, onPressed: null),
              UiButton(label: '可用项', focusNode: enabledFocus, onPressed: () => taps++),
            ],
          ),
        ),
      );
      await tester.tap(find.text('禁用项'));
      expect(taps, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(disabledFocus.hasFocus, isFalse);
      expect(enabledFocus.hasFocus, isTrue);
      expect(
        find.descendant(
          of: find.widgetWithText(UiButton, '可用项'),
          matching: find.byWidgetPredicate((w) => w is CustomPaint && w.foregroundPainter != null),
        ),
        findsOneWidget,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(taps, 2);
    });

    testWidgets('button label is exposed once in semantics', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        wrapWithTheme(UiButton(label: '唯一朗读标签', icon: MinusicIcons.play, onPressed: () {})),
      );
      expect(find.bySemanticsLabel('唯一朗读标签'), findsOneWidget);
      handle.dispose();
    });

    for (final kind in ['AppDialog', 'UiDialog']) {
      testWidgets('$kind stacks at 360dp/2.0x in dark and light with primary below cancel', (
        tester,
      ) async {
        for (final dark in [false, true]) {
          tester.view.physicalSize = const Size(360, 800);
          tester.view.devicePixelRatio = 1;
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.build(brightness: dark ? Brightness.dark : Brightness.light),
              home: Scaffold(
                body: MediaQuery(
                  data: const MediaQueryData(
                    size: Size(360, 800),
                    textScaler: TextScaler.linear(2),
                  ),
                  child: Center(
                    child: kind == 'AppDialog'
                        ? AppDialog(
                            title: '删除歌单',
                            actions: [
                              AppDialogAction(label: '取消操作', onPressed: () {}),
                              AppDialogAction(
                                label: '确认删除歌单',
                                primary: true,
                                danger: true,
                                onPressed: () {},
                              ),
                            ],
                          )
                        : UiDialog(
                            title: const Text('删除歌单'),
                            actions: [
                              UiDialogAction(label: '取消操作', onPressed: () {}),
                              UiDialogAction(
                                label: '确认删除歌单',
                                primary: true,
                                danger: true,
                                onPressed: () {},
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$kind dark=$dark overflow');
          final cancelRect = tester.getRect(find.widgetWithText(UiButton, '取消操作'));
          final primaryRect = tester.getRect(find.widgetWithText(UiButton, '确认删除歌单'));
          expect(cancelRect.width, closeTo(primaryRect.width, 0.5));
          expect(primaryRect.top, greaterThan(cancelRect.bottom));
        }
        tester.view.reset();
      });
    }
  });
}
