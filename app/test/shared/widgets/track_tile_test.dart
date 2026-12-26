// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/track_tile.dart';

void main() {
  testWidgets('TrackTile more-actions IconButton keeps at least 48x48dp touch target', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: TrackTile(
            data: const TrackTileData(
              trackId: 't1',
              title: '测试歌曲',
              artistName: '歌手',
              availability: 'available',
              genres: [],
            ),
            onTap: () {},
            onMenu: () {},
          ),
        ),
      ),
    );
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
                trailingText: '12:34:56:789',
              ),
              isFavorite: true,
              onTap: () {},
              onMenu: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final button = find.widgetWithIcon(IconButton, Icons.more_horiz);
    final size = tester.getSize(button);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets('current track row shows equalizer semantics and keeps the menu', (tester) async {
    var menuTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: TrackTile(
            data: const TrackTileData(
              trackId: 't3',
              title: '当前歌曲',
              artistName: '歌手',
              availability: 'available',
            ),
            isCurrent: true,
            isPlayingCurrent: false,
            onTap: () {},
            onMenu: () => menuTaps++,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(
      find.byWidgetPredicate((w) => w is Semantics && w.properties.label == '已暂停'),
      findsOneWidget,
    );
    await tester.tap(find.byIcon(Icons.more_horiz));
    expect(menuTaps, 1);
  });
}
