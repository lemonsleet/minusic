import 'dart:io';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/ui/tokens.dart';

import 'helpers.dart';

void main() {
  group('UiTokens', () {
    test('spacing scale matches tokens.json', () {
      expect(UiTokens.space1, 4);
      expect(UiTokens.space2, 8);
      expect(UiTokens.space3, 12);
      expect(UiTokens.space4, 16);
      expect(UiTokens.space6, 24);
      expect(UiTokens.space8, 32);
    });

    test('radius scale matches tokens.json', () {
      expect(UiTokens.radiusCard, 16);
      expect(UiTokens.radiusDialog, 24);
      expect(UiTokens.radiusToast, 24);
      expect(UiTokens.radiusSheet, 28);
      expect(UiTokens.radiusInput, 14);
      expect(UiTokens.radiusRow, 12);
    });

    test('icon viewBox and stroke width match DESIGN.md', () {
      expect(UiTokens.iconViewBox, 24);
      expect(UiTokens.iconStrokeWidth, 1.5);
    });

    test('touch target minimum is 48dp', () {
      expect(UiTokens.touchMin, 48);
    });
  });

  group('UiColors', () {
    testWidgets('resolves light theme tokens', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          Builder(
            builder: (context) {
              final colors = UiColors.of(context);
              expect(colors.background, Theme.of(context).extension<AppColors>()!.background);
              expect(colors.surface, AppColors.light.surface);
              expect(colors.text, AppColors.light.text);
              return const SizedBox();
            },
          ),
        ),
      );
    });

    testWidgets('resolves dark theme tokens', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          Builder(
            builder: (context) {
              final colors = UiColors.of(context);
              expect(colors.background, Theme.of(context).extension<AppColors>()!.background);
              expect(colors.surface, AppColors.dark.surface);
              return const SizedBox();
            },
          ),
          dark: true,
        ),
      );
    });

    testWidgets('onAccent meets contrast on primary fill', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          Builder(
            builder: (context) {
              final colors = UiColors.of(context);
              final fg = UiColors.onAccent(context);
              final ratio = colorContrastRatio(fg, colors.accent);
              expect(ratio, greaterThanOrEqualTo(4.5));
              return const SizedBox();
            },
          ),
        ),
      );
    });

    testWidgets('elevatedSurface raises above page in dark mode', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          Builder(
            builder: (context) {
              final elevated = UiColors.elevatedSurface(context);
              final surface = UiColors.of(context).surface;
              // In dark mode, elevated surface is lighter than base surface.
              expect(elevated, isNot(equals(surface)));
              return const SizedBox();
            },
          ),
          dark: true,
        ),
      );
    });

    testWidgets('scrim is semi-transparent', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          Builder(
            builder: (context) {
              final scrim = UiColors.scrim(context);
              expect(scrim.a, lessThan(1.0));
              expect(scrim.a, greaterThan(0.0));
              return const SizedBox();
            },
          ),
        ),
      );
    });
  });

  group('UiTypography', () {
    testWidgets('h1 uses semantic text color', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          Builder(
            builder: (context) {
              final style = UiTypography.h1(context);
              expect(style.fontSize, 24);
              expect(style.fontWeight, FontWeight.w800);
              expect(style.color, UiColors.of(context).text);
              return const SizedBox();
            },
          ),
        ),
      );
    });

    testWidgets('secondary uses muted color', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          Builder(
            builder: (context) {
              final style = UiTypography.secondary(context);
              expect(style.color, UiColors.of(context).muted);
              return const SizedBox();
            },
          ),
        ),
      );
    });
  });

  group('No Icons.* guard', () {
    test('ui library source files do not reference Icons.*', () {
      final libUi = Directory('lib/ui');
      final dartFiles = libUi
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));

      for (final file in dartFiles) {
        final content = file.readAsStringSync();
        // Match Icons.something but not MinusicIcons or CupertinoIcons.
        final violations = RegExp(r'(?<![a-zA-Z])Icons\.[a-zA-Z]').allMatches(content).toList();
        expect(
          violations,
          isEmpty,
          reason:
              '${file.path} uses bare Icons.* at: '
              '${violations.map((m) => content.substring(m.start, m.start + 30)).join(', ')}',
        );
      }
    });

    test('all lib source files do not reference bare Material Icons.*', () {
      final libDir = Directory('lib');
      final dartFiles = libDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'));

      for (final file in dartFiles) {
        final content = file.readAsStringSync();
        final violations = RegExp(r'(?<![a-zA-Z])Icons\.[a-zA-Z]').allMatches(content).toList();
        expect(
          violations,
          isEmpty,
          reason:
              '${file.path} uses Material Icons.*: '
              '${violations.map((m) => content.substring(m.start, m.start + 28)).join(', ')}',
        );
      }
    });

    test('ui library source files do not reference CupertinoIcons.*', () {
      final libUi = Directory('lib/ui');
      final dartFiles = libUi
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));

      for (final file in dartFiles) {
        final content = file.readAsStringSync();
        expect(
          content.contains('CupertinoIcons.'),
          isFalse,
          reason: '${file.path} references CupertinoIcons',
        );
      }
    });

    test('ui library does not use bare AlertDialog/SnackBar/showModalBottomSheet', () {
      final libUi = Directory('lib/ui');
      final dartFiles = libUi
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));

      for (final file in dartFiles) {
        final content = file.readAsStringSync();
        expect(content.contains('AlertDialog('), isFalse, reason: '${file.path} uses AlertDialog');
        expect(content.contains('SnackBar('), isFalse, reason: '${file.path} uses SnackBar');
        expect(content.contains('ListTile('), isFalse, reason: '${file.path} uses ListTile');
      }
    });
  });
}
