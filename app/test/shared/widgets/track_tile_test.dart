// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/track_tile.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/tokens.dart';

Finder _menuButton() => find.byWidgetPredicate(
  (widget) =>
      widget is UiIconButton &&
      widget.icon == MinusicIcons.more &&
      widget.plain &&
      widget.iconSize == 20 &&
      widget.size == 48,
);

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
    final button = _menuButton();
    expect(button, findsOneWidget);
    expect(find.byType(IconButton), findsNothing);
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
    final button = _menuButton();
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

  testWidgets('TrackTile uses single-line title, 9dp artwork radius and Lucide icons', (
    tester,
  ) async {
    Widget buildTile({String? artworkRef, bool isFavorite = true}) => MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      locale: const Locale('zh'),
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: TrackTile(
          data: TrackTileData(
            trackId: 't9',
            title: '一首非常非常非常非常非常长不会换行的歌曲标题',
            artistName: '歌手',
            availability: 'available',
            artworkRef: artworkRef,
          ),
          isFavorite: isFavorite,
          onTap: () {},
          onMenu: () {},
        ),
      ),
    );

    await tester.pumpWidget(buildTile(artworkRef: 'missing-cover.png'));
    final clip = tester.widget<ClipRRect>(find.byType(ClipRRect));
    expect(clip.borderRadius, BorderRadius.circular(UiTokens.radiusCover));
    expect(UiTokens.radiusCover, 9);

    await tester.pumpWidget(buildTile());
    final title = tester.widget<Text>(find.text('一首非常非常非常非常非常长不会换行的歌曲标题'));
    expect(title.maxLines, 1);
    expect(title.overflow, TextOverflow.ellipsis);

    final favorite = find.byWidgetPredicate(
      (widget) =>
          widget is MinusicIcon && widget.icon == MinusicIcons.heartFilled && widget.size == 18,
    );
    expect(favorite, findsOneWidget);

    final fallbackIcon = find.byWidgetPredicate(
      (widget) => widget is MinusicIcon && widget.icon == MinusicIcons.music && widget.size == 22,
    );
    expect(fallbackIcon, findsOneWidget);
    final fallbackBox = find.byWidgetPredicate(
      (widget) =>
          widget is Container &&
          widget.constraints?.maxWidth == 44 &&
          widget.constraints?.maxHeight == 44,
    );
    expect(tester.getSize(fallbackBox), const Size(44, 44));
    final decoration = tester.widget<Container>(fallbackBox).decoration! as BoxDecoration;
    expect(decoration.borderRadius, BorderRadius.circular(UiTokens.radiusCover));
    expect(find.byType(Icon), findsNothing);
  });

  testWidgets('TrackTile displays classified failure reason from TrackFailureDetailsScope', (
    tester,
  ) async {
    final details = ValueNotifier<Map<String, TrackFailureRecord>>({
      'k1': const TrackFailureRecord(
        reason: TrackFailureReason.unsupportedFormat,
        scope: TrackFailureScope.persistent,
        recordedAtMs: 1,
      ),
      'io1': const TrackFailureRecord(
        reason: TrackFailureReason.ioTemporary,
        scope: TrackFailureScope.session,
        recordedAtMs: 2,
      ),
    });
    addTearDown(details.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        locale: const Locale('zh'),
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: TrackFailureDetailsScope(
            notifier: details,
            child: Column(
              children: [
                TrackTile(
                  data: const TrackTileData(
                    trackId: 'k1',
                    title: '加密歌曲',
                    artistName: '歌手',
                    availability: 'available',
                  ),
                ),
                TrackTile(
                  data: const TrackTileData(
                    trackId: 'io1',
                    title: '临时失败',
                    artistName: '歌手',
                    availability: 'available',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('格式暂不支持'), findsOneWidget);
    expect(find.text('文件暂时无法读取'), findsOneWidget);
  });
}
