import 'package:drift/native.dart';
// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/backup/ui/backup_page.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';
import 'package:minusic/features/settings/ui/about_page.dart';
import 'package:minusic/features/settings/ui/settings_page.dart';
import 'package:minusic/features/settings/ui/settings_widgets.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/ui/buttons.dart';

Future<void> _pump(
  WidgetTester tester, {
  double textScale = 1,
  double width = 390,
  Locale locale = const Locale('zh'),
  bool autoLyrics = false,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = AppDatabase.forTest(NativeDatabase.memory());
  addTearDown(db.close);
  if (autoLyrics) {
    await tester.runAsync(() => DriftAppSettingsRepository(db).savePlayback(autoLyrics: true));
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: const Scaffold(body: SettingsPage()),
        ),
      ),
    ),
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });
  await tester.pump();
}

Future<GoRouter> _pumpRouter(WidgetTester tester, String initial) async {
  final db = AppDatabase.forTest(NativeDatabase.memory());
  addTearDown(db.close);
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      for (final root in ['/mine', '/library'])
        GoRoute(
          path: '$root/settings',
          builder: (context, state) => const Scaffold(body: SettingsPage()),
          routes: [
            GoRoute(
              path: 'backup',
              builder: (context, state) => const Scaffold(body: BackupPage()),
            ),
            GoRoute(
              path: 'about',
              builder: (context, state) => const Scaffold(body: AboutPage()),
            ),
          ],
        ),
    ],
  );
  addTearDown(router.dispose);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
      child: MaterialApp.router(
        theme: AppTheme.light,
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        locale: const Locale('zh'),
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  return router;
}

void main() {
  testWidgets('settings lists appearance, backup and about in that order', (tester) async {
    await _pump(tester);
    expect(find.text('个性化与语言'), findsOneWidget);
    expect(tester.getSize(find.byType(SettingsIcon).first), const Size.square(38));
    expect(find.text('数据与备份'), findsOneWidget);
    expect(find.text('关于'), findsOneWidget);
    expect(find.text('外观'), findsOneWidget);
    expect(find.text('跟随系统 · 默认 · 青玉案'), findsOneWidget);
    expect(find.text('语言'), findsOneWidget);
    expect(find.text('跟随系统'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('繁體中文'), findsNothing);
    expect(find.text('中文'), findsOneWidget);
    expect(find.text('播放体验'), findsOneWidget);
    expect(find.text('过渡 · 无缝播放'), findsOneWidget);
    expect(find.text('歌曲淡入淡出'), findsNothing);
    expect(find.byType(Switch), findsNothing);
    expect(find.byType(Slider), findsNothing);
    expect(find.text('本地备份与恢复'), findsOneWidget);
    expect(find.text('关于与开源许可'), findsOneWidget);

    final appearance = tester.getTopLeft(find.text('外观')).dy;
    final backup = tester.getTopLeft(find.text('本地备份与恢复')).dy;
    final about = tester.getTopLeft(find.text('关于与开源许可')).dy;
    expect(appearance < backup && backup < about, isTrue);
  });

  testWidgets('playback note includes auto lyrics on without pending label (zh)', (tester) async {
    await _pump(tester, autoLyrics: true);
    await tester.pump(const Duration(milliseconds: 100));
    final l10n = lookupAppLocalizations(const Locale('zh'));
    expect(find.text(l10n.settingsPlaybackNoteLyrics(l10n.transitionGapless)), findsOneWidget);
  });

  testWidgets('playback note includes auto lyrics on without pending label (en)', (tester) async {
    await _pump(tester, autoLyrics: true, locale: const Locale('en'));
    await tester.pump(const Duration(milliseconds: 100));
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(find.text(l10n.settingsPlaybackNoteLyrics(l10n.transitionGapless)), findsOneWidget);
  });

  testWidgets('settings has no source, filter, background or reduced-motion toggles', (
    tester,
  ) async {
    await _pump(tester);
    for (final forbidden in ['来源扫描', '30 秒', '后台播放', '减少动态', '深色模式', '专辑']) {
      expect(find.textContaining(forbidden), findsNothing, reason: forbidden);
    }
  });

  for (final width in [360.0, 390.0, 480.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('settings fits ${width}dp at ${scale}x with 48dp targets and scrolling', (
        tester,
      ) async {
        await _pump(tester, width: width, textScale: scale);
        expect(tester.takeException(), isNull);
        expect(tester.getSize(find.byType(UiIconButton)).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(find.byType(UiIconButton)).height, greaterThanOrEqualTo(48));
        expect(tester.getSize(find.byKey(settingsSegmentedKey)).height, greaterThanOrEqualTo(36));
        for (final title in ['本地备份与恢复', '关于与开源许可']) {
          await tester.scrollUntilVisible(
            find.text(title, skipOffstage: false),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pump();
          final tile = find.ancestor(of: find.text(title), matching: find.byType(InkWell)).first;
          expect(tester.getSize(tile).height, greaterThanOrEqualTo(48));
          final outerSemantics = find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.label == title,
            skipOffstage: false,
          );
          expect(outerSemantics, findsOneWidget);
          expect(tester.takeException(), isNull);
        }
        await tester.scrollUntilVisible(
          find.text('关于与开源许可'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('both mine and library settings routes reach backup and about', (tester) async {
    final router = await _pumpRouter(tester, '/mine/settings');
    await tester.scrollUntilVisible(
      find.text('本地备份与恢复', skipOffstage: false),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('本地备份与恢复'));
    await tester.pumpAndSettle();
    expect(find.byType(BackupPage), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('关于与开源许可', skipOffstage: false),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('关于与开源许可'));
    await tester.pumpAndSettle();
    expect(find.byType(AboutPage), findsNothing);
    expect(find.text('第三方许可'), findsOneWidget);
    router.go('/library/settings');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('本地备份与恢复', skipOffstage: false),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('本地备份与恢复'));
    await tester.pumpAndSettle();
    expect(find.byType(BackupPage), findsOneWidget);
  });

  testWidgets('keyboard Enter on backup entry navigates to backup page', (tester) async {
    await _pumpRouter(tester, '/mine/settings');
    await tester.scrollUntilVisible(
      find.text('本地备份与恢复', skipOffstage: false),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    Focus.of(tester.element(find.text('本地备份与恢复'))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(BackupPage), findsOneWidget);
  });

  testWidgets('data group manage music entry navigates to /mine/sources', (tester) async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    addTearDown(db.close);
    final router = GoRouter(
      initialLocation: '/mine/settings',
      routes: [
        GoRoute(
          path: '/mine/settings',
          builder: (context, state) => const Scaffold(body: SettingsPage()),
        ),
        GoRoute(
          path: '/mine/sources',
          builder: (context, state) => const Scaffold(body: Text('sources-destination')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
    });
    await tester.pump();

    expect(find.text('管理音乐'), findsOneWidget);
    expect(find.text('导入文件夹、时长过滤'), findsOneWidget);
    await tester.ensureVisible(find.text('管理音乐'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('管理音乐'));
    await tester.pumpAndSettle();
    expect(find.text('sources-destination'), findsOneWidget);
  });
}
