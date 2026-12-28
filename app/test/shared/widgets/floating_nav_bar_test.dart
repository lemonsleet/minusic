import 'dart:ui' as ui;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/floating_nav_bar.dart';

Widget _host({required Widget child, ThemeData? theme}) {
  return MaterialApp(
    locale: const Locale('zh'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: theme ?? AppTheme.light,
    themeAnimationDuration: Duration.zero,
    home: Scaffold(
      body: Stack(children: [Positioned(left: 0, right: 0, bottom: 0, child: child)]),
    ),
  );
}

FloatingNavBar _nav({
  NavMode mode = NavMode.tabbar,
  bool hasTrack = false,
  bool isPlaying = false,
}) => FloatingNavBar(
  mode: mode,
  libraryActive: true,
  mineActive: false,
  hasTrack: hasTrack,
  isPlaying: isPlaying,
  isLoading: false,
  isUnavailable: false,
  onLibrary: () {},
  onMine: () {},
  onCenter: () {},
  trackTitle: '',
);

void main() {
  test('shell path keeps prototype bounds and the concave R34 cradle', () {
    final path = buildNavShellPath();
    final bounds = path.getBounds();
    expect(bounds.left, closeTo(0, 0.05));
    expect(bounds.top, closeTo(0, 0.05));
    expect(bounds.right, closeTo(208, 0.05));
    expect(bounds.bottom, closeTo(62, 0.05));
    expect(path.contains(const Offset(104, 20)), isFalse, reason: 'cradle interior is open');
    expect(path.contains(const Offset(104, 0)), isFalse);
    expect(path.contains(const Offset(104, 40)), isTrue);
    expect(path.contains(const Offset(10, 30)), isTrue);
    expect(path.contains(const Offset(198, 30)), isTrue);
    expect(path.contains(const Offset(104, -5)), isFalse);
  });

  test('painters repaint only when their inputs change', () {
    const shell = NavShellPainter(fillColor: Colors.white, strokeColor: Colors.black);
    expect(
      shell.shouldRepaint(
        const NavShellPainter(fillColor: Colors.white, strokeColor: Colors.black),
      ),
      isFalse,
    );
    expect(
      shell.shouldRepaint(
        const NavShellPainter(fillColor: Colors.black, strokeColor: Colors.black),
      ),
      isTrue,
    );
    const ring = NavProgressRingPainter(
      progress: 0.25,
      trackColor: Colors.white,
      progressColor: Color(0xFF477585),
    );
    expect(
      ring.shouldRepaint(
        const NavProgressRingPainter(
          progress: 0.25,
          trackColor: Colors.white,
          progressColor: Color(0xFF477585),
        ),
      ),
      isFalse,
    );
    expect(
      ring.shouldRepaint(
        const NavProgressRingPainter(
          progress: 0.5,
          trackColor: Colors.white,
          progressColor: Color(0xFF477585),
        ),
      ),
      isTrue,
    );
    expect(
      ring.shouldRepaint(
        const NavProgressRingPainter(
          progress: 0.25,
          trackColor: Colors.white,
          progressColor: Color(0xFF477585),
          elevated: true,
        ),
      ),
      isTrue,
    );
  });

  testWidgets('progress ring draws r30.5 track 3.6 and progress 2.6 at the prototype colors', (
    tester,
  ) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const painter = NavProgressRingPainter(
      progress: 0.25,
      trackColor: Color(0xFFFFFFFF),
      progressColor: Color(0xFF477585),
    );
    painter.paint(canvas, const Size.square(navRingDiameter));
    final picture = recorder.endRecording();
    final image = await tester.runAsync(() => picture.toImage(76, 76));
    expect(image, isNotNull);
    addTearDown(image!.dispose);
    final bytes = await tester.runAsync(() => image.toByteData(format: ui.ImageByteFormat.rawRgba));
    expect(bytes, isNotNull);
    int pixelAt(int x, int y) {
      final offset = (y * 76 + x) * 4;
      return bytes!.getUint32(offset);
    }

    // rawRgba is read big-endian: R G B A.
    final top = pixelAt(38, 7);
    final bottom = pixelAt(38, 68);
    final left = pixelAt(7, 38);
    expect((top >> 24) & 0xFF, closeTo(71, 4));
    expect((top >> 16) & 0xFF, closeTo(117, 4));
    expect((top >> 8) & 0xFF, closeTo(133, 4));
    expect(top & 0xFF, 255);
    expect(bottom, 0xFFFFFFFF);
    expect(left, 0xFFFFFFFF);
    expect(pixelAt(38, 38), 0x00000000, reason: 'ring stays hollow');
  });

  testWidgets('shell and ring colors follow light, dark, neumorphic and glass tokens', (
    tester,
  ) async {
    Future<({NavShellPainter shell, NavProgressRingPainter ring})> read(
      Brightness brightness,
      AppMaterial material,
    ) async {
      await tester.pumpWidget(
        _host(
          theme: AppTheme.build(brightness: brightness, material: material),
          child: _nav(),
        ),
      );
      await tester.pump();
      final shell = tester.widget<CustomPaint>(find.byKey(navShellKey)).painter! as NavShellPainter;
      final ring =
          tester.widget<CustomPaint>(find.byKey(navDiscProgressKey)).painter!
              as NavProgressRingPainter;
      return (shell: shell, ring: ring);
    }

    final standardLight = await read(Brightness.light, AppMaterial.standard);
    expect(standardLight.shell.fillColor, const Color(0xFAFFFFFF));
    expect(standardLight.shell.strokeColor, const Color(0xD9BECACF));
    expect(standardLight.ring.trackColor, const Color(0xE0FFFFFF));

    final standardDark = await read(Brightness.dark, AppMaterial.standard);
    expect(standardDark.shell.fillColor, const Color(0xFA1C252B));
    expect(standardDark.shell.strokeColor, const Color(0xD9465863));
    expect(standardDark.ring.trackColor, const Color(0xEB1C252B));

    final mimicLight = await read(Brightness.light, AppMaterial.neumorphic);
    expect(mimicLight.shell.fillColor, const Color(0xFFF2F7F9));
    expect(mimicLight.shell.strokeColor, const Color(0xD9BECACF));

    final mimicDark = await read(Brightness.dark, AppMaterial.neumorphic);
    expect(mimicDark.shell.fillColor, const Color(0xFF202B33));
    expect(mimicDark.shell.strokeColor, const Color(0xD9465863));

    final glassLight = await read(Brightness.light, AppMaterial.glass);
    expect(glassLight.shell.fillColor, const Color(0xD1FFFFFF));
    expect(glassLight.shell.strokeColor, const Color(0xE6FFFFFF));

    final glassDark = await read(Brightness.dark, AppMaterial.glass);
    expect(glassDark.shell.fillColor, const Color(0xD61C252B));
    expect(glassDark.shell.strokeColor, const Color(0x29FFFFFF));
  });

  testWidgets('player mode shows only a solid accent play/pause button at the disc anchor', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(child: _nav(mode: NavMode.player, hasTrack: true, isPlaying: true)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));

    expect(find.byKey(navPlayerButtonKey), findsOneWidget);
    expect(find.byKey(navDiscSurfaceKey), findsNothing);
    expect(find.byKey(navDiscProgressKey), findsNothing);
    expect(find.byKey(navDiscCoverKey), findsNothing);
    expect(tester.getSize(find.byKey(navCenterKey)), const Size(56, 56));
    expect(tester.getSize(find.byKey(navPlayerButtonKey)), const Size(56, 56));
    final button = tester.widget<AnimatedContainer>(find.byKey(navPlayerButtonKey));
    final decoration = button.decoration! as BoxDecoration;
    expect(decoration.shape, BoxShape.circle);
    expect(decoration.color, AppColors.light.accent);
    expect(tester.getSemantics(find.byKey(navCenterKey)).label, '暂停');
  });
}
