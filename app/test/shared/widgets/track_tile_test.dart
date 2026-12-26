// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/track_tile.dart';

Widget _app(Widget child, {bool reducedMotion = false}) {
  return MediaQuery(
    data: MediaQueryData(disableAnimations: reducedMotion),
    child: MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('TrackTile inline favorite/info buttons keep 48x48dp targets, no menu', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var favoriteTaps = 0;
    var infoTaps = 0;
    await tester.pumpWidget(
      _app(
        TrackTile(
          data: const TrackTileData(
            trackId: 't1',
            title: '测试歌曲',
            artistName: '歌手',
            availability: 'available',
          ),
          onTap: () {},
          onToggleFavorite: () => favoriteTaps++,
          onOpenInfo: () => infoTaps++,
        ),
      ),
    );
    expect(find.byIcon(Icons.more_horiz), findsNothing);
    for (final icon in [Icons.favorite_border, Icons.info_outline]) {
      final button = find.widgetWithIcon(IconButton, icon);
      expect(button, findsOneWidget);
      final size = tester.getSize(button);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.tap(find.byIcon(Icons.info_outline));
    expect(favoriteTaps, 1);
    expect(infoTaps, 1);
  });

  testWidgets('TrackTile handles 360dp 2x font with trailingText and inline actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: TrackTile(
              data: const TrackTileData(
                trackId: 't2',
                title: '非常长的一段歌曲标题用来测试三百六十宽度两倍字体不溢出',
                artistName: '很长的歌手名',
                availability: 'available',
                genres: ['摇滚', '流行'],
                trailingText: '12:34',
              ),
              isFavorite: true,
              onTap: () {},
              onToggleFavorite: () {},
              onOpenInfo: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final button = find.widgetWithIcon(IconButton, Icons.favorite);
    final size = tester.getSize(button);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets('current track shows equalizer bars and accent title, no text badge', (tester) async {
    await tester.pumpWidget(
      _app(
        const TrackTile(
          data: TrackTileData(
            trackId: 't3',
            title: '当前歌曲',
            artistName: '歌手',
            availability: 'available',
          ),
          isCurrent: true,
          isPlayingCurrent: false,
        ),
        reducedMotion: true,
      ),
    );
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      expect(find.byKey(ValueKey('equalizer-bar-$i')), findsOneWidget);
    }
    expect(find.text('当前播放'), findsNothing);
    final title = tester.widget<Text>(find.text('当前歌曲'));
    expect(title.style?.color, AppColors.light.accent);
  });
}
