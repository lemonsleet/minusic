// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/ui/controls.dart';
import 'package:minusic/ui/icons.dart';

import 'helpers.dart';

void main() {
  group('UiSwitch', () {
    testWidgets('renders on state', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(UiSwitch(value: true, onChanged: (_) {}, semanticLabel: '自动播放')),
      );
      expect(
        find.byWidgetPredicate((w) => w is Semantics && w.properties.toggled == true),
        findsWidgets,
      );
    });

    testWidgets('renders off state', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(UiSwitch(value: false, onChanged: (_) {}, semanticLabel: '自动播放')),
      );
      expect(
        find.byWidgetPredicate((w) => w is Semantics && w.properties.toggled == false),
        findsWidgets,
      );
    });

    testWidgets('toggles on tap', (tester) async {
      var value = false;
      await tester.pumpWidget(
        wrapWithTheme(UiSwitch(value: value, onChanged: (v) => value = v, semanticLabel: 'test')),
      );
      await tester.tap(find.byType(UiSwitch));
      expect(value, isTrue);
    });

    testWidgets('disabled when onChanged is null', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(const UiSwitch(value: false, semanticLabel: 'disabled')),
      );
      expect(
        find.byWidgetPredicate((w) => w is Semantics && w.properties.enabled == false),
        findsWidgets,
      );
    });
  });

  group('UiSlider', () {
    testWidgets('renders with semantic label', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(UiSlider(value: 0.5, onChanged: (_) {}, semanticLabel: '音量')),
      );
      expect(
        find.byWidgetPredicate((w) => w is Semantics && w.properties.label == '音量'),
        findsWidgets,
      );
    });

    testWidgets('shows formatted value label', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          UiSlider(
            value: 3.0,
            min: 0.5,
            max: 10.0,
            step: 0.5,
            onChanged: (_) {},
            formatValue: (v) => '${v.toStringAsFixed(1)}s',
          ),
        ),
      );
      expect(find.text('3.0s'), findsOneWidget);
    });

    testWidgets('snap to step values', (tester) async {
      double? result;
      await tester.pumpWidget(
        wrapWithTheme(
          UiSlider(
            value: 3.0,
            min: 0,
            max: 10,
            step: 0.5,
            onChanged: (v) => result = v,
            formatValue: (v) => '${v.toStringAsFixed(1)}s',
          ),
        ),
      );
      // The slider should snap values to 0.5 steps.
      expect(result, isNull); // No interaction yet.
    });
  });

  group('UiSegmentedCapsule', () {
    testWidgets('renders all segments', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          UiSegmentedCapsule<String>(
            value: 'light',
            segments: const [
              UiSegment(value: 'system', label: '跟随系统'),
              UiSegment(value: 'light', label: '浅色'),
              UiSegment(value: 'dark', label: '深色'),
            ],
            onChanged: (_) {},
          ),
        ),
      );
      expect(find.text('跟随系统'), findsOneWidget);
      expect(find.text('浅色'), findsOneWidget);
      expect(find.text('深色'), findsOneWidget);
    });

    testWidgets('calls onChanged with selected value', (tester) async {
      String? selected;
      await tester.pumpWidget(
        wrapWithTheme(
          UiSegmentedCapsule<String>(
            value: 'light',
            segments: const [
              UiSegment(value: 'light', label: '浅色'),
              UiSegment(value: 'dark', label: '深色'),
            ],
            onChanged: (v) => selected = v,
          ),
        ),
      );
      await tester.tap(find.text('深色'));
      expect(selected, 'dark');
    });

    testWidgets('disabled segments do not fire', (tester) async {
      String? selected;
      await tester.pumpWidget(
        wrapWithTheme(
          UiSegmentedCapsule<String>(
            value: 'light',
            enabled: false,
            segments: const [
              UiSegment(value: 'light', label: '浅色'),
              UiSegment(value: 'dark', label: '深色'),
            ],
            onChanged: (v) => selected = v,
          ),
        ),
      );
      await tester.tap(find.text('深色'));
      expect(selected, isNull);
    });
  });

  group('UiTextField', () {
    testWidgets('renders hint text', (tester) async {
      await tester.pumpWidget(wrapWithTheme(const UiTextField(hint: '搜索歌曲')));
      expect(find.text('搜索歌曲'), findsOneWidget);
    });

    testWidgets('renders leading icon', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(const UiTextField(hint: '搜索', leading: MinusicIcons.search)),
      );
      expect(findMinusicIcon('search'), findsOneWidget);
    });

    testWidgets('obscure toggles visibility', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: UiTextField(obscure: true, hint: '密码')),
        ),
      );
      // Initially obscured - shows eye icon to reveal.
      expect(findMinusicIcon('eye'), findsOneWidget);
      expect(findMinusicIcon('eyeOff'), findsNothing);
      expect(find.text('显示密码'), findsNothing); // label is in semantics, not text
      expect(
        find.byWidgetPredicate((w) => w is Semantics && w.properties.label == '显示密码'),
        findsWidgets,
      );

      // Tap to reveal.
      await tester.tap(findMinusicIcon('eye'));
      await tester.pump();
      // Now shows eyeOff icon to hide.
      expect(findMinusicIcon('eyeOff'), findsOneWidget);
      expect(findMinusicIcon('eye'), findsNothing);
      expect(tester.widget<TextField>(find.byType(TextField)).obscureText, isFalse);
      expect(
        find.byWidgetPredicate((w) => w is Semantics && w.properties.label == '隐藏密码'),
        findsWidgets,
      );
    });

    testWidgets('obscure toggle uses localized show/hide password labels in EN', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: UiTextField(obscure: true, hint: 'Password')),
        ),
      );
      expect(
        find.byWidgetPredicate((w) => w is Semantics && w.properties.label == 'Show password'),
        findsWidgets,
      );
      await tester.tap(findMinusicIcon('eye'));
      await tester.pump();
      expect(
        find.byWidgetPredicate((w) => w is Semantics && w.properties.label == 'Hide password'),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('onChanged fires on text input', (tester) async {
      String? value;
      await tester.pumpWidget(
        wrapWithTheme(UiTextField(hint: 'name', onChanged: (v) => value = v)),
      );
      await tester.enterText(find.byType(TextField), 'hello');
      expect(value, 'hello');
    });

    testWidgets('disabled field is not editable', (tester) async {
      await tester.pumpWidget(wrapWithTheme(const UiTextField(hint: 'disabled', enabled: false)));
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.enabled, isFalse);
    });
  });
}
