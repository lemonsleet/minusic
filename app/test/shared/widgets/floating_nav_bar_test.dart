import 'dart:ui' as ui;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/floating_nav_bar.dart';

Widget _host({required Widget child, ThemeData? theme, bool reducedMotion = false}) {
  return MaterialApp(
    locale: const Locale('zh'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: theme ?? AppTheme.light,
    themeAnimationDuration: Duration.zero,
    home: Scaffold(
      body: MediaQuery(
        data: MediaQueryData(disableAnimations: reducedMotion),
        child: Stack(children: [Positioned(left: 0, right: 0, bottom: 0, child: child)]),
      ),
    ),
  );
}

FloatingNavBar _nav({
  NavMode mode = NavMode.tabbar,
  bool hasTrack = false,
  bool isPlaying = false,
  bool mineActive = false,
}) => FloatingNavBar(
  mode: mode,
  libraryActive: !mineActive,
  mineActive: mineActive,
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
  test('shell path is the 204x58 plain capsule with no cradle cut-out', () {
    final path = buildNavShellPath();
    final bounds = path.getBounds();
    expect(bounds.left, closeTo(0, 0.05));
    expect(bounds.top, closeTo(0, 0.05));
    expect(bounds.right, closeTo(204, 0.05));
    expect(bounds.bottom, closeTo(58, 0.05));
    expect(path.contains(const Offset(102, 4)), isTrue, reason: 'plain capsule, no notch');
    expect(path.contains(const Offset(102, 29)), isTrue);
    expect(path.contains(const Offset(10, 29)), isTrue);
    expect(path.contains(const Offset(194, 29)), isTrue);
    expect(path.contains(const Offset(102, -5)), isFalse);
    expect(path.contains(const Offset(2, 2)), isFalse, reason: 'radius 29 corners');
  });

  test('squeeze keyframes match the 620ms light-squeeze contract', () {
    expect(navSqueezeDuration, const Duration(milliseconds: 620));
    expect(navSqueezeKeyframe(0), (1.0, 1.0, 1.0));
    final mid = navSqueezeKeyframe(0.5);
    expect(mid.$1, closeTo(0.5, 0.001));
    expect(mid.$2, closeTo(1.42, 0.001));
    expect(mid.$3, closeTo(0.52, 0.001));
    expect(navSqueezeKeyframe(1), (0.0, 1.0, 1.0));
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

  testWidgets('progress ring draws r26.5 track 3.6 and progress 2.6 inside the disc', (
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
    final image = await tester.runAsync(() => picture.toImage(56, 56));
    expect(image, isNotNull);
    addTearDown(image!.dispose);
    final bytes = await tester.runAsync(() => image.toByteData(format: ui.ImageByteFormat.rawRgba));
    expect(bytes, isNotNull);
    int pixelAt(int x, int y) {
      final offset = (y * 56 + x) * 4;
      return bytes!.getUint32(offset);
    }

    // rawRgba is read big-endian: R G B A.
    final top = pixelAt(28, 1);
    final bottom = pixelAt(28, 54);
    final left = pixelAt(1, 28);
    expect((top >> 24) & 0xFF, closeTo(71, 4));
    expect((top >> 16) & 0xFF, closeTo(117, 4));
    expect((top >> 8) & 0xFF, closeTo(133, 4));
    expect(top & 0xFF, 255);
    expect(bottom, 0xFFFFFFFF);
    expect(left, 0xFFFFFFFF);
    expect(pixelAt(28, 28), 0x00000000, reason: 'ring stays hollow');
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

  testWidgets('active background is 66x52 light block 3dp from the edge, disc protrudes -17dp', (
    tester,
  ) async {
    await tester.pumpWidget(_host(child: _nav(hasTrack: true)));
    await tester.pump();
    final shell = tester.getRect(find.byKey(navShellKey));
    final bg = tester.getRect(find.byKey(navActiveBgKey));
    final disc = tester.getRect(find.byKey(navCenterKey));
    expect(shell.size, const Size(204, 58));
    expect(bg.size, const Size(66, 52));
    expect(bg.left - shell.left, 3);
    expect(bg.top - shell.top, 3);
    expect(shell.bottom - bg.bottom, 3);
    expect(disc.top, shell.top - 17);
    expect(disc.center.dx, shell.center.dx);
    final decoration =
        tester.widget<DecoratedBox>(find.byKey(navActiveBgKey)).decoration as BoxDecoration;
    expect(decoration.color, Color.lerp(const Color(0xFAFFFFFF), AppColors.light.accent, 0.13));
    expect(find.text('音乐'), findsNothing);
    expect(find.text('我的'), findsNothing);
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
    final decoration = button.decoration as BoxDecoration;
    expect(decoration.shape, BoxShape.circle);
    expect(decoration.color, AppColors.light.accent);
    expect(tester.getSemantics(find.byKey(navCenterKey)).label, '暂停');
  });
  testWidgets('active icon uses exact accentFg in light and dark themes', (tester) async {
    Color glyphColor() {
      final paint = tester.widget<CustomPaint>(
        find.descendant(of: find.byKey(navLeftKey), matching: find.byType(CustomPaint)),
      );
      return (paint.painter as dynamic).color as Color;
    }

    await tester.pumpWidget(_host(child: _nav()));
    await tester.pump();
    expect(glyphColor(), const Color(0xFF206864));
    await tester.pumpWidget(
      _host(
        theme: AppTheme.build(brightness: Brightness.dark),
        child: _nav(),
      ),
    );
    await tester.pump();
    // Dark accentFg is palette-derived in AppTheme.build; exact value
    // guards the >=3:1 active-icon contrast fix (was accent ~2.71:1).
    expect(glyphColor(), const Color(0xFF34A9A2));
  });

  testWidgets('squeeze intermediate frame squashes under the disc then settles', (tester) async {
    await tester.pumpWidget(_host(child: _nav()));
    await tester.pump();
    final shell = tester.getRect(find.byKey(navShellKey));
    await tester.pumpWidget(_host(child: _nav(mineActive: true)));
    await tester.pump(const Duration(milliseconds: 310));
    final mid = tester.getRect(find.byKey(navActiveBgKey));
    // 310ms is half of the 620ms squeeze; theory from the cubic +
    // keyframes is about 77.4 x 43.0 (scaleX ~1.17, scaleY ~0.83).
    expect(mid.width, closeTo(77.4, 1.5));
    expect(mid.height, closeTo(43.0, 1.5));
    expect(mid.center.dx, greaterThan(shell.left + 40));
    expect(mid.center.dx, lessThan(shell.right - 40));
    await tester.pump(const Duration(milliseconds: 400));
    final settled = tester.getRect(find.byKey(navActiveBgKey));
    expect(settled.size, const Size(navActiveBgWidth, navActiveBgHeight));
    expect(shell.right - settled.right, navActiveBgInset);
  });

  testWidgets('rapid tab switching restarts squeeze and lands on latest tab', (tester) async {
    await tester.pumpWidget(_host(child: _nav()));
    await tester.pump();
    final shell = tester.getRect(find.byKey(navShellKey));
    await tester.pumpWidget(_host(child: _nav(mineActive: true)));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpWidget(_host(child: _nav()));
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 600));
    final settled = tester.getRect(find.byKey(navActiveBgKey));
    expect(settled.left - shell.left, navActiveBgInset);
    expect(settled.size, const Size(navActiveBgWidth, navActiveBgHeight));
  });

  testWidgets('reduced motion switches tabs without squeeze frames', (tester) async {
    await tester.pumpWidget(_host(reducedMotion: true, child: _nav()));
    await tester.pump();
    final shell = tester.getRect(find.byKey(navShellKey));
    await tester.pumpWidget(_host(reducedMotion: true, child: _nav(mineActive: true)));
    await tester.pump();
    final settled = tester.getRect(find.byKey(navActiveBgKey));
    expect(settled.size, const Size(navActiveBgWidth, navActiveBgHeight));
    expect(shell.right - settled.right, navActiveBgInset);
  });
}
