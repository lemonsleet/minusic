// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/router/tab_slide_container.dart';

const _aKey = ValueKey('tab-branch-a');
const _bKey = ValueKey('tab-branch-b');
const _width = 800.0;

Widget _harness({required int currentIndex, bool reduced = false}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: Scaffold(
        body: TabSlideContainer(
          currentIndex: currentIndex,
          children: const [
            _Probe(key: _aKey, label: 'A'),
            _Probe(key: _bKey, label: 'B'),
          ],
        ),
      ),
    ),
  );
}

class _Probe extends StatefulWidget {
  const _Probe({super.key, required this.label});

  final String label;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  int count = 0;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${widget.label}:$count'),
          TextButton(onPressed: () => setState(() => count++), child: Text('inc-${widget.label}')),
        ],
      ),
    );
  }
}

double _offsetX(WidgetTester tester, Key key) {
  final transformFinder = find
      .ancestor(
        of: find.byKey(key, skipOffstage: false),
        matching: find.byType(Transform, skipOffstage: false),
      )
      .first;
  final transform = tester.widget<Transform>(transformFinder);
  return transform.transform.getTranslation().x;
}

Offstage _offstageOf(WidgetTester tester, Key key) {
  return tester.widget<Offstage>(
    find
        .ancestor(
          of: find.byKey(key, skipOffstage: false),
          matching: find.byType(Offstage, skipOffstage: false),
        )
        .first,
  );
}

void main() {
  testWidgets('keeps both branches mounted and isolates the inactive branch', (tester) async {
    await tester.pumpWidget(_harness(currentIndex: 0));

    expect(find.byKey(_aKey, skipOffstage: false), findsOneWidget);
    expect(find.byKey(_bKey, skipOffstage: false), findsOneWidget);
    expect(_offstageOf(tester, _aKey).offstage, isFalse);
    expect(_offstageOf(tester, _bKey).offstage, isTrue);
    expect(_offsetX(tester, _aKey), 0);
    expect(_offsetX(tester, _bKey), closeTo(_width, 1e-6));

    expect(
      tester
          .widget<ExcludeFocus>(
            find
                .ancestor(
                  of: find.byKey(_bKey, skipOffstage: false),
                  matching: find.byType(ExcludeFocus, skipOffstage: false),
                )
                .first,
          )
          .excluding,
      isTrue,
    );
    expect(
      tester
          .widget<ExcludeSemantics>(
            find
                .ancestor(
                  of: find.byKey(_bKey, skipOffstage: false),
                  matching: find.byType(ExcludeSemantics, skipOffstage: false),
                )
                .first,
          )
          .excluding,
      isTrue,
    );
    expect(
      tester
          .widget<IgnorePointer>(
            find
                .ancestor(
                  of: find.byKey(_bKey, skipOffstage: false),
                  matching: find.byType(IgnorePointer, skipOffstage: false),
                )
                .first,
          )
          .ignoring,
      isTrue,
    );
    expect(
      tester
          .widget<IgnorePointer>(
            find
                .ancestor(
                  of: find.byKey(_aKey, skipOffstage: false),
                  matching: find.byType(IgnorePointer, skipOffstage: false),
                )
                .first,
          )
          .ignoring,
      isFalse,
    );
    final tickerMode = tester.widget<TickerMode>(
      find
          .ancestor(
            of: find.byKey(_bKey, skipOffstage: false),
            matching: find.byType(TickerMode, skipOffstage: false),
          )
          .first,
    );
    expect(tickerMode.enabled, isFalse);

    await tester.tap(find.text('inc-A'));
    await tester.pump();
    expect(find.text('A:1'), findsOneWidget);
  });

  testWidgets('slides in target direction and slides the old branch out', (tester) async {
    await tester.pumpWidget(_harness(currentIndex: 0));

    await tester.pumpWidget(_harness(currentIndex: 1));
    await tester.pump(const Duration(milliseconds: 120));

    // Home -> Mine: new Mine enters from the right, old Home exits left.
    expect(_offsetX(tester, _bKey), greaterThan(0));
    expect(_offsetX(tester, _aKey), lessThan(0));
    // Old branch still on stage during transition but isolated.
    expect(_offstageOf(tester, _aKey).offstage, isFalse);
    expect(
      tester
          .widget<IgnorePointer>(
            find
                .ancestor(
                  of: find.byKey(_aKey, skipOffstage: false),
                  matching: find.byType(IgnorePointer, skipOffstage: false),
                )
                .first,
          )
          .ignoring,
      isTrue,
    );

    await tester.pumpAndSettle();
    expect(_offstageOf(tester, _bKey).offstage, isFalse);
    expect(_offstageOf(tester, _aKey).offstage, isTrue);
    expect(_offsetX(tester, _bKey), closeTo(0, 1e-6));

    await tester.pumpWidget(_harness(currentIndex: 0));
    await tester.pump(const Duration(milliseconds: 120));

    // Mine -> Home: new Home enters from the left, old Mine exits right.
    expect(_offsetX(tester, _aKey), lessThan(0));
    expect(_offsetX(tester, _bKey), greaterThan(0));

    await tester.pumpAndSettle();
    expect(_offstageOf(tester, _aKey).offstage, isFalse);
    expect(_offstageOf(tester, _bKey).offstage, isTrue);
  });

  testWidgets('interruption continues from current position and latest target wins', (
    tester,
  ) async {
    await tester.pumpWidget(_harness(currentIndex: 0));
    await tester.pumpWidget(_harness(currentIndex: 1));
    await tester.pump(const Duration(milliseconds: 80));
    final midOffset = _offsetX(tester, _bKey);
    expect(midOffset, greaterThan(0));
    expect(midOffset, lessThan(_width));

    // Switch back while sliding: no jump on the first frame.
    await tester.pumpWidget(_harness(currentIndex: 0));
    expect(_offsetX(tester, _bKey), closeTo(midOffset, 0.01));
    await tester.pump(const Duration(milliseconds: 30));

    // Switch again before settle: the latest target (1) wins.
    await tester.pumpWidget(_harness(currentIndex: 1));
    await tester.pumpAndSettle();
    expect(_offstageOf(tester, _bKey).offstage, isFalse);
    expect(_offstageOf(tester, _aKey).offstage, isTrue);
    expect(_offsetX(tester, _bKey), closeTo(0, 1e-6));
  });

  testWidgets('preserves branch state across tab switches', (tester) async {
    await tester.pumpWidget(_harness(currentIndex: 0));
    await tester.tap(find.text('inc-A'));
    await tester.pump();
    expect(find.text('A:1'), findsOneWidget);

    await tester.pumpWidget(_harness(currentIndex: 1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('inc-B'));
    await tester.pump();
    expect(find.text('B:1'), findsOneWidget);

    await tester.pumpWidget(_harness(currentIndex: 0));
    await tester.pumpAndSettle();
    expect(find.text('A:1'), findsOneWidget);
    expect(find.byKey(_bKey, skipOffstage: false), findsOneWidget);
    expect(find.text('B:1', skipOffstage: false), findsOneWidget);
  });

  testWidgets('reduced motion snaps directly without slide', (tester) async {
    await tester.pumpWidget(_harness(currentIndex: 0, reduced: true));
    await tester.pumpWidget(_harness(currentIndex: 1, reduced: true));

    expect(_offstageOf(tester, _bKey).offstage, isFalse);
    expect(_offstageOf(tester, _aKey).offstage, isTrue);
    expect(_offsetX(tester, _bKey), closeTo(0, 1e-6));

    // The snap must not later drift back into a slide animation.
    await tester.pump(const Duration(milliseconds: 120));
    expect(_offsetX(tester, _bKey), closeTo(0, 1e-6));
    expect(_offstageOf(tester, _aKey).offstage, isTrue);
  });
}
