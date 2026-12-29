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
        locale: const Locale('zh'),
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: TrackTile(
            data: const TrackTileData(
              trackId: 't1',
              title: '测试歌曲',
              artistName: '歌手',
              availability: 'available',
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
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: TrackTile(
              data: const TrackTileData(
                trackId: 't2',
                title: '非常长的一段歌曲标题用来测试三百六十宽度两倍字体不溢出',
                artistName: '很长的歌手名',
                availability: 'available',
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
  testWidgets('TrackTile isCurrent highlights the title with accentFg semibold', (tester) async {
    Widget tile(bool current) => MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      locale: const Locale('zh'),
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: TrackTile(
          data: const TrackTileData(
            trackId: 't1',
            title: '当前歌曲',
            artistName: '歌手',
            availability: 'available',
          ),
          isCurrent: current,
          onTap: () {},
        ),
      ),
    );
    await tester.pumpWidget(tile(true));
    var style = tester.widget<Text>(find.text('当前歌曲')).style!;
    expect(style.color, const Color(0xFF206864));
    expect(style.fontWeight, FontWeight.w600);
    await tester.pumpWidget(tile(false));
    style = tester.widget<Text>(find.text('当前歌曲')).style ?? const TextStyle();
    expect(style.color, isNot(const Color(0xFF206864)));
    expect(style.fontWeight, isNot(FontWeight.w600));
  });
}
