// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/track_tile.dart';

import '../../helpers/fake_playback_engine.dart';

Widget wrapTile(Widget child, {FakePlaybackEngine? engine}) {
  final fake = engine ?? FakePlaybackEngine();
  return ProviderScope(
    overrides: [playbackEngineProvider.overrideWith((ref) async => fake)],
    child: MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      locale: const Locale('zh'),
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('TrackTile more-actions IconButton keeps at least 48x48dp touch target', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      wrapTile(
        const TrackTile(
          data: TrackTileData(
            trackId: 't1',
            title: '测试歌曲',
            artistName: '歌手',
            availability: 'available',
          ),
          onTap: _noop,
          onMenu: _noop,
        ),
      ),
    );
    await tester.pump();
    final button = find.widgetWithIcon(IconButton, Icons.more_horiz);
    expect(button, findsOneWidget);
    final size = tester.getSize(button);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets('TrackTile handles 360dp 2x font with trailingText, favorite and menu', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      wrapTile(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
          child: const TrackTile(
            data: TrackTileData(
              trackId: 't2',
              title: '非常长的一段歌曲标题用来测试三百六十宽度两倍字体不溢出',
              artistName: '很长的歌手名',
              availability: 'available',
              genres: ['摇滚', '流行'],
              trailingText: '12:34:56:789',
            ),
            isFavorite: true,
            onTap: _noop,
            onMenu: _noop,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.widgetWithIcon(IconButton, Icons.more_horiz)).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('prototype row equalizer animates when playing and freezes on pause', (tester) async {
    final engine = FakePlaybackEngine(
      initial: const PlaybackSnapshot(currentTrackId: 't1', status: PlaybackStatus.playing),
    );
    addTearDown(engine.dispose);
    await tester.pumpWidget(
      wrapTile(
        const Column(
          children: [
            TrackTile(
              data: TrackTileData(
                trackId: 't1',
                title: '七里香',
                artistName: '周杰伦',
                availability: 'available',
                genres: ['流行', '轻音乐'],
                durationMs: 75400,
              ),
            ),
            TrackTile(
              data: TrackTileData(
                trackId: 't2',
                title: '普通曲',
                artistName: '歌手B',
                availability: 'available',
              ),
            ),
          ],
        ),
        engine: engine,
      ),
    );
    await tester.pump();
    expect(find.byKey(trackCoverScrimKey), findsOneWidget);
    expect(find.byKey(trackEqualizerKey), findsOneWidget);
    expect(find.text('1:15'), findsOneWidget);
    final titleWidget = tester.widget<Text>(find.text('七里香'));
    expect(titleWidget.style?.color, AppTheme.light.extension<AppColors>()!.accent);

    final before = _barScale(tester, 1);
    await tester.pump(const Duration(milliseconds: 240));
    expect(_barScale(tester, 1), isNot(closeTo(before, 0.0001)));

    engine.emit(engine.snapshot.copyWith(status: PlaybackStatus.paused));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final pausedScale = _barScale(tester, 0);
    expect(pausedScale, closeTo(0.3, 0.01));
    expect(_barScale(tester, 1), closeTo(0.8, 0.01));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_barScale(tester, 0), closeTo(pausedScale, 0.0001));
  });

  testWidgets('reduced motion keeps current equalizer static', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final engine = FakePlaybackEngine(
      initial: const PlaybackSnapshot(currentTrackId: 't1', status: PlaybackStatus.playing),
    );
    addTearDown(engine.dispose);
    await tester.pumpWidget(
      wrapTile(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: const TrackTile(
            data: TrackTileData(
              trackId: 't1',
              title: '曲',
              artistName: '歌手',
              availability: 'available',
            ),
          ),
        ),
        engine: engine,
      ),
    );
    await tester.pump();
    final s1 = _barScale(tester, 0);
    await tester.pump(const Duration(milliseconds: 300));
    expect(_barScale(tester, 0), closeTo(s1, 0.0001));
  });
}

double _barScale(WidgetTester tester, int barIndex) {
  final transforms = tester
      .widgetList<Transform>(
        find.descendant(of: find.byKey(trackEqualizerKey), matching: find.byType(Transform)),
      )
      .toList();
  return transforms[barIndex].transform.storage[5];
}

void _noop() {}
