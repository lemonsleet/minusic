import 'dart:math' as math;

// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/ui/player_providers.dart';
import 'package:minusic/features/player/ui/vinyl_disc.dart';
import 'package:minusic/l10n/app_localizations.dart';

Track _track(String id) => Track(
  id: id,
  title: '歌曲$id',
  artistName: '歌手',
  uri: 'content://audio/$id',
  availability: 'available',
  durationMs: 180000,
);

QueueEntry _entry(String entryId, String trackId) =>
    QueueEntry(entryId: entryId, track: _track(trackId));

Widget _discHost({
  required List<double?> releases,
  List<double?>? previews,
  VoidCallback? onArmDragStart,
  VoidCallback? onArmCancel,
}) {
  return MaterialApp(
    locale: const Locale('zh'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.light,
    home: Scaffold(
      body: Center(
        child: VinylDisc(
          size: 312,
          playing: false,
          semanticsLabel: '播放',
          onTap: () {},
          onArmRelease: releases.add,
          onArmPreview: previews?.add,
          onArmDragStart: onArmDragStart,
          onArmCancel: onArmCancel,
        ),
      ),
    ),
  );
}

/// Pointer position whose angle around the tonearm pivot equals
/// [degrees] in tonearm coordinates (312dp disc geometry).
Offset _pointForAngle(Offset center, double degrees) {
  const pivot = Offset(219, -96);
  const base = Offset(-106, 27);
  final rad = degrees * math.pi / 180;
  final rotated = Offset(
    base.dx * math.cos(rad) - base.dy * math.sin(rad),
    base.dx * math.sin(rad) + base.dy * math.cos(rad),
  );
  return center + pivot + rotated;
}

void main() {
  test('tonearm angle walks from outer groove to inner groove with progress', () {
    expect(tonearmAngleForProgress(0), tonearmStartDegrees);
    expect(tonearmAngleForProgress(0.5), -7);
    expect(tonearmAngleForProgress(1), tonearmEndDegrees);
    expect(tonearmProgressForAngle(0), 0);
    expect(tonearmProgressForAngle(-7), closeTo(0.5, 0.001));
    expect(tonearmProgressForAngle(-14), 1);
    expect(tonearmRestDegrees, 36);
  });

  test('queue display order inserts manual entries after the cursor', () {
    final queue = QueueSnapshot(
      source: [_entry('s1', '1'), _entry('s2', '2'), _entry('s3', '3')],
      originalSource: [_entry('s1', '1'), _entry('s2', '2'), _entry('s3', '3')],
      manual: [_entry('m1', '9')],
      current: _entry('s2', '2'),
      sourceCursor: 1,
      manualSerial: 1,
      mode: PlaybackMode.sequence,
      version: 3,
    );
    expect(queueDisplayEntries(queue).map((e) => e.entryId), ['s1', 's2', 'm1', 's3']);
  });

  test('queue display order shows a manual current at its playing position', () {
    final queue = QueueSnapshot(
      source: [_entry('s1', '1'), _entry('s2', '2')],
      originalSource: [_entry('s1', '1'), _entry('s2', '2')],
      manual: [_entry('m2', '8')],
      current: _entry('m1', '9'),
      sourceCursor: 0,
      manualSerial: 2,
      mode: PlaybackMode.sequence,
      version: 4,
    );
    expect(queueDisplayEntries(queue).map((e) => e.entryId), ['s1', 'm1', 'm2', 's2']);
  });

  testWidgets(
    'dragging the tonearm onto the disc reports a seek ratio, dragging out reports rest',
    (tester) async {
      final releases = <double?>[];
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light,
          home: Scaffold(
            body: Center(
              child: VinylDisc(
                size: 312,
                playing: false,
                semanticsLabel: '播放',
                onTap: () {},
                onArmRelease: releases.add,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final discRect = tester.getRect(find.byKey(vinylDiscKey));
      // Needle rest position is up-right of the disc; grab near the arm tube
      // (right edge, upper third) and drag it down onto the disc.
      final grab = Offset(discRect.left + 300, discRect.top + 25);
      final gesture = await tester.startGesture(grab);
      await gesture.moveBy(const Offset(-10, 30));
      await gesture.moveBy(const Offset(-14, 45));
      await gesture.moveTo(Offset(discRect.center.dx + 108, discRect.center.dy - 40));
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.up();
      await tester.pump();
      expect(releases, hasLength(1));
      expect(releases.single, isNotNull);
      expect(releases.single!, inInclusiveRange(0, 1));
      await tester.pumpAndSettle();

      // Drag back out to the upper right: rest (pause) signal.
      final gesture2 = await tester.startGesture(
        Offset(discRect.center.dx + 108, discRect.center.dy - 40),
      );
      await gesture2.moveBy(const Offset(20, -40));
      await gesture2.moveTo(Offset(discRect.right + 30, discRect.top - 30));
      await tester.pump(const Duration(milliseconds: 50));
      await gesture2.up();
      await tester.pump();
      expect(releases, hasLength(2));
      expect(releases.last, isNull);
    },
  );
  test('preview and release share one drop threshold', () {
    expect(tonearmDropThresholdDegrees, tonearmStartDegrees + 4);
  });

  testWidgets('tapping the tonearm and cancelling a drag commit nothing', (tester) async {
    final releases = <double?>[];
    final previews = <double?>[];
    await tester.pumpWidget(_discHost(releases: releases, previews: previews));
    await tester.pump();
    final rect = tester.getRect(find.byKey(vinylDiscKey));
    await tester.tapAt(Offset(rect.left + 300, rect.top + 25));
    await tester.pump();
    expect(releases, isEmpty);

    final gesture = await tester.startGesture(Offset(rect.left + 300, rect.top + 25));
    await gesture.moveBy(const Offset(-24, 75));
    await gesture.moveTo(Offset(rect.center.dx + 108, rect.center.dy - 40));
    await tester.pump(const Duration(milliseconds: 50));
    expect(previews.last, isNotNull);
    await gesture.cancel();
    await tester.pump();
    expect(releases, isEmpty);
    expect(previews.last, isNull, reason: 'cancel only revokes preview');
  });

  testWidgets('drop threshold boundary: above rests, below seeks', (tester) async {
    final releases = <double?>[];
    await tester.pumpWidget(_discHost(releases: releases));
    await tester.pump();
    final rect = tester.getRect(find.byKey(vinylDiscKey));
    final needleRest = _pointForAngle(rect.center, tonearmRestDegrees);
    for (final (angle, seeks) in [(5.0, false), (3.0, true)]) {
      final gesture = await tester.startGesture(needleRest);
      await gesture.moveBy(const Offset(-10, 20));
      await gesture.moveTo(_pointForAngle(rect.center, angle));
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.up();
      await tester.pump();
      expect(releases.last == null, !seeks, reason: 'angle $angle');
      await tester.pumpAndSettle();
    }
    expect(releases, hasLength(2));
  });

  testWidgets('grab offset is preserved instead of snapping to pointer', (tester) async {
    final releases = <double?>[];
    await tester.pumpWidget(_discHost(releases: releases));
    await tester.pump();
    final rect = tester.getRect(find.byKey(vinylDiscKey));
    final target = _pointForAngle(rect.center, -7);
    // Centered grab on the needle: arm follows pointer angle.
    var gesture = await tester.startGesture(_pointForAngle(rect.center, tonearmRestDegrees));
    await gesture.moveBy(const Offset(-10, 20));
    await gesture.moveTo(target);
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.up();
    await tester.pump();
    final centered = releases.last!;
    expect(centered, closeTo(0.5, 0.08));
    await tester.pumpAndSettle();
    // Arm now rests at -7deg. Grab it off-center (pointer angle -19):
    // dragging the pointer back to -7 must leave the needle near the
    // outer groove instead of snapping to the pointer's -7 (0.5).
    gesture = await tester.startGesture(_pointForAngle(rect.center, -19));
    await gesture.moveBy(const Offset(10, -20));
    await gesture.moveTo(target);
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.up();
    await tester.pump();
    expect(releases.last, closeTo(0, 0.05));
  });

  testWidgets('drag start fires for a whole outside drag, cancel fires on cancel', (tester) async {
    final releases = <double?>[];
    var starts = 0;
    var cancels = 0;
    await tester.pumpWidget(
      _discHost(
        releases: releases,
        onArmDragStart: () => starts += 1,
        onArmCancel: () => cancels += 1,
      ),
    );
    await tester.pump();
    final rect = tester.getRect(find.byKey(vinylDiscKey));
    final grab = Offset(rect.left + 300, rect.top + 25);
    var gesture = await tester.startGesture(grab);
    await gesture.moveBy(const Offset(30, -30));
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.up();
    await tester.pump();
    expect(starts, 1);
    expect(cancels, 0);
    expect(releases, [null]);
    await tester.pumpAndSettle();
    gesture = await tester.startGesture(grab);
    await gesture.moveBy(const Offset(-24, 75));
    await gesture.cancel();
    await tester.pump();
    expect(starts, 2);
    expect(cancels, 1);
    expect(releases, hasLength(1));
  });
}
