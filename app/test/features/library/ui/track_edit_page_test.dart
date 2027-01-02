// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/data/track_editor_repository.dart';
import 'package:minusic/features/library/ui/track_edit_page.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/cover_palette.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/tokens.dart';

import '../../../helpers/task5_page_harness.dart';
import '../../library/fixtures.dart';

class _FakeLyricsPicker implements LyricsFilePicker {
  _FakeLyricsPicker(this.result);
  LyricsImport? result;
  var calls = 0;
  @override
  Future<LyricsImport?> pickLyricsFile() async {
    calls++;
    return result;
  }
}

Future<AppDatabase> _pumpEditor(
  WidgetTester tester, {
  required _FakeLyricsPicker picker,
  Size viewSize = const Size(390, 844),
  double textScale = 1,
}) async {
  final db = task5TestDatabase();
  await db.libraryDao.upsertAudio(scannedAudio());
  tester.view.physicalSize = viewSize;
  tester.view.devicePixelRatio = 1;
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      lyricsFilePickerProvider.overrideWithValue(picker),
    ],
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
    container.dispose();
    await db.close();
  });
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('zh'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        const TrackEditPage(trackId: 'track-fab096379bd8eb3636966d5649a975de'),
                  ),
                ),
                child: const Text('打开编辑器'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('打开编辑器'));
  await tester.pumpAndSettle();
  return db;
}

void main() {
  testWidgets('track editor uses status bar icons readable on its palette', (tester) async {
    await _pumpEditor(tester, picker: _FakeLyricsPicker(null));

    final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find
          .descendant(
            of: find.byType(TrackEditPage),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          )
          .first,
    );
    expect(region.value, statusBarStyleForBackground(defaultAlbumPalette.first));
  });

  testWidgets('imports lyrics file, edits metadata and saves real database values', (tester) async {
    final picker = _FakeLyricsPicker(
      const LyricsImport(fileName: 'night.lrc', text: '[00:01.00]第一句\n第二句'),
    );
    final db = await _pumpEditor(tester, picker: picker);

    // Lyrics now live in a bottom sheet opened from the entry row.
    await tester.tap(find.byKey(const Key('track-edit-lyric-entry')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('track-edit-pick-lyrics')));
    await tester.pumpAndSettle();
    expect(picker.calls, 1);
    expect(find.textContaining('night.lrc'), findsWidgets);
    expect(find.textContaining('2 行'), findsWidgets);
    expect(find.textContaining('LRC'), findsWidgets);
    // Close the sheet before saving.
    await tester.tap(find.byKey(const Key('track-edit-lyric-done')));
    await tester.pumpAndSettle();

    final editorScrollable = find
        .descendant(of: find.byType(TrackEditPage), matching: find.byType(Scrollable))
        .first;
    await tester.enterText(find.byKey(const Key('track-edit-title-field')), '晚风新章');
    await tester.scrollUntilVisible(
      find.byKey(const Key('track-edit-artist-field'), skipOffstage: false),
      160,
      scrollable: editorScrollable,
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('track-edit-artist-field')), '周野');
    await tester.scrollUntilVisible(
      find.byKey(const Key('track-edit-album-field'), skipOffstage: false),
      160,
      scrollable: editorScrollable,
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('track-edit-album-field')), '海边电台');
    await tester.scrollUntilVisible(
      find.byKey(const Key('track-edit-save'), skipOffstage: false),
      220,
      scrollable: find
          .descendant(of: find.byType(TrackEditPage), matching: find.byType(Scrollable))
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('track-edit-save')));
    await tester.pumpAndSettle();

    final detail = (await db.libraryDao.findTrackDetail('track-fab096379bd8eb3636966d5649a975de'))!;
    expect(detail.title, '晚风新章');
    expect(detail.artistName, '周野');
    expect(detail.albumName, '海边电台');
    expect(detail.lyricsText, contains('第二句'));
    expect(detail.lyricsSource, 'file');
    expect(find.text('打开编辑器'), findsOneWidget);
  });

  testWidgets('empty title shows inline error, preserves inputs and stays on page', (tester) async {
    final db = await _pumpEditor(tester, picker: _FakeLyricsPicker(null));
    await tester.enterText(find.byKey(const Key('track-edit-artist-field')), '不应丢失');
    await tester.enterText(find.byKey(const Key('track-edit-title-field')), '');
    await tester.scrollUntilVisible(
      find.byKey(const Key('track-edit-save'), skipOffstage: false),
      220,
      scrollable: find
          .descendant(of: find.byType(TrackEditPage), matching: find.byType(Scrollable))
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('track-edit-save')));
    await tester.pumpAndSettle();
    expect(find.text('请输入歌曲名称'), findsOneWidget);
    expect(find.byKey(const Key('track-edit-title-field')), findsOneWidget);
    final artistField = tester.widget<TextField>(find.byKey(const Key('track-edit-artist-field')));
    expect(artistField.controller!.text, '不应丢失');
    expect(
      (await db.libraryDao.findTrackDetail('track-fab096379bd8eb3636966d5649a975de'))!.title,
      '夜航',
    );
  });

  testWidgets('360x640 at 2x text survives editor fields and actions without overflow', (
    tester,
  ) async {
    await _pumpEditor(
      tester,
      picker: _FakeLyricsPicker(null),
      viewSize: const Size(360, 640),
      textScale: 2,
    );
    expect(find.byKey(const Key('track-edit-title-field')), findsOneWidget);
    expect(tester.takeException(), isNull);
    final saveFinder = find.byKey(const Key('track-edit-save'), skipOffstage: false);
    await tester.scrollUntilVisible(
      saveFinder,
      260,
      scrollable: find
          .descendant(of: find.byType(TrackEditPage), matching: find.byType(Scrollable))
          .first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('dark editor: 160dp cover, 20dp badge, 42dp save capsule, no route marker', (
    tester,
  ) async {
    await _pumpEditor(tester, picker: _FakeLyricsPicker(null));
    final title = tester.widget<TextField>(find.byKey(const Key('track-edit-title-field')));
    expect(
      (title.decoration!.enabledBorder! as OutlineInputBorder).borderRadius,
      BorderRadius.circular(24),
    );
    final cover = tester.getSize(find.byKey(const Key('track-edit-cover')));
    expect(cover.width, 160);
    expect(cover.height, 160);
    final badge = tester.getSize(find.byKey(const Key('track-edit-cover-badge')));
    expect(badge.width, 20);
    expect(badge.height, 20);
    final save = tester.getSize(find.byKey(const Key('track-edit-save')));
    expect(save.height, greaterThanOrEqualTo(UiTokens.touchMin));
    final saveVisual = tester.getSize(
      find.descendant(
        of: find.byKey(const Key('track-edit-save')),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect(saveVisual.height, UiTokens.buttonStandardHeight);
    expect(find.text('/tracks/'), findsNothing);
    expect(find.text('编辑歌曲'), findsNothing);
  });

  testWidgets('lyric entry opens bottom sheet and done closes it', (tester) async {
    await _pumpEditor(tester, picker: _FakeLyricsPicker(null));
    await tester.tap(find.byKey(const Key('track-edit-lyric-entry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('track-edit-lyrics-field')), findsOneWidget);
    final doneButton = find.byKey(const Key('track-edit-lyric-done'));
    expect(doneButton, findsOneWidget);
    // Sheet header keeps the confirm action but never a top-right close X.
    final headerRow = find.ancestor(of: doneButton, matching: find.byType(Row)).first;
    expect(find.descendant(of: headerRow, matching: find.byType(IconButton)), findsNothing);
    expect(
      find.descendant(
        of: headerRow,
        matching: find.byWidgetPredicate((w) => w is MinusicIcon && w.icon == MinusicIcons.close),
      ),
      findsNothing,
    );
    await tester.tap(doneButton);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('track-edit-lyrics-field')), findsNothing);
  });

  testWidgets(
    'external provider reload while editing keeps fields, focus and entered text mounted',
    (tester) async {
      await _pumpEditor(tester, picker: _FakeLyricsPicker(null));
      final artistFinder = find.byKey(const Key('track-edit-artist-field'));
      await tester.enterText(artistFinder, '正在输入的歌手');
      await tester.tap(artistFinder);
      await tester.pump();
      final container = ProviderScope.containerOf(tester.element(find.byType(TrackEditPage)));
      container.invalidate(trackDetailProvider('track-fab096379bd8eb3636966d5649a975de'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.byKey(const Key('track-edit-title-field')), findsOneWidget);
      final editable = tester.widget<EditableText>(
        find.descendant(of: artistFinder, matching: find.byType(EditableText)),
      );
      expect(editable.controller.text, '正在输入的歌手');
      expect(editable.focusNode.hasFocus, isTrue);
    },
  );
}
