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
  const pivot = Offset(157, 58);
  const base = Offset(-50, -128);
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
    expect(tonearmRestDegrees, 24);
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
    'dragging the tonearm onto the disc reports a drop ratio, dragging out reports rest',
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
      final rect = tester.getRect(find.byKey(vinylDiscKey));
      // Grab directly on the tube along the resting arm axis (zero grab offset).
      var g = await tester.startGesture(_pointForAngle(rect.center, tonearmRestDegrees));
      await g.moveBy(const Offset(0, 18));
      await g.moveTo(_pointForAngle(rect.center, -7));
      await tester.pump(const Duration(milliseconds: 50));
      await g.up();
      await tester.pump();
      expect(releases, hasLength(1));
      expect(releases.single, isNotNull);
      expect(releases.single!, closeTo(0.5, 0.1));
      await tester.pumpAndSettle();

      // Drag back out toward the resting off-disc angle: rest (null) release.
      g = await tester.startGesture(_pointForAngle(rect.center, -7));
      await g.moveBy(const Offset(12, -20));
      await g.moveTo(_pointForAngle(rect.center, tonearmRestDegrees + 2));
      await tester.pump(const Duration(milliseconds: 50));
      await g.up();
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
    final pt = _pointForAngle(rect.center, tonearmRestDegrees);
    final down = await tester.startGesture(pt);
    await tester.pump(const Duration(milliseconds: 30));
    await down.up();
    await tester.pump();
    expect(releases, isEmpty);

    final gesture = await tester.startGesture(_pointForAngle(rect.center, tonearmRestDegrees));
    await gesture.moveBy(const Offset(0, 20));
    await gesture.moveTo(_pointForAngle(rect.center, -7));
    await tester.pump(const Duration(milliseconds: 50));
    expect(previews.last, isNotNull);
    await gesture.cancel();
    await tester.pump();
    expect(releases, isEmpty);
    expect(previews.last, isNull, reason: 'cancel only revokes preview');
  });

  testWidgets('drop threshold boundary: above rests, below cuts', (tester) async {
    final releases = <double?>[];
    for (final (angle, cuts) in [(5.0, false), (3.0, true)]) {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(_discHost(releases: releases));
      await tester.pump();
      final rect = tester.getRect(find.byKey(vinylDiscKey));
      final gesture = await tester.startGesture(_pointForAngle(rect.center, tonearmRestDegrees));
      await gesture.moveBy(const Offset(-4, 16));
      await gesture.moveTo(_pointForAngle(rect.center, angle));
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.up();
      await tester.pump();
      expect(releases.last == null, !cuts, reason: 'angle $angle');
      await tester.pumpAndSettle();
    }
    expect(releases, hasLength(2));
  });

  testWidgets('grab offset is preserved instead of snapping to pointer', (tester) async {
    final releases = <double?>[];
    await tester.pumpWidget(_discHost(releases: releases));
    await tester.pump();
    final rect = tester.getRect(find.byKey(vinylDiscKey));
    // Arm rests at 24deg. Grab 8deg off the arm axis (angle 16, within [-16, 28] clamp):
    // grabOffset = 24 - 16 = +8deg.
    final gesture = await tester.startGesture(_pointForAngle(rect.center, 16));
    await gesture.moveBy(const Offset(0, 6));
    // Pointer angle -15 + offset 8 = arm angle -7 -> ratio ~0.5 (not pointer's ~0.93).
    await gesture.moveTo(_pointForAngle(rect.center, -15));
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.up();
    await tester.pump();
    expect(releases, hasLength(1));
    expect(releases.last, closeTo(0.5, 0.02));
    await tester.pumpAndSettle();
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
    final grab = _pointForAngle(rect.center, tonearmRestDegrees);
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
    await gesture.moveBy(const Offset(0, 20));
    await gesture.cancel();
    await tester.pump();
    expect(starts, 2);
    expect(cancels, 1);
    expect(releases, hasLength(1));
  });
}
