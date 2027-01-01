import 'dart:ui' show CheckedState;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/playlist_picker_sheet.dart';
import 'package:minusic/shared/widgets/sort_sheet.dart';
import 'package:minusic/shared/widgets/app_list_row.dart';

class _FakePlaylistRepository implements PlaylistRepository {
  @override
  Future<void> addTracks(String playlistId, List<String> trackIds) async {
    for (final id in trackIds) {
      await addTrack(playlistId, id);
    }
  }

  final playlists = <PlaylistSummary>[
    PlaylistSummary(id: 'p1', name: '通勤', itemCount: 1, updatedAt: DateTime(2026, 12, 25)),
  ];

  @override
  Stream<List<PlaylistSummary>> watchPlaylists() => Stream.value(playlists);

  @override
  Stream<List<PlaylistItemView>> watchItems(String playlistId) => Stream.value(const [
    PlaylistItemView(
      itemId: 'i1',
      playlistId: 'p1',
      position: 0,
      trackId: 'track-fab096379bd8eb3636966d5649a975de',
      title: '夜航',
      artistName: '林一',
      uri: 'content://media-store/1',
      availability: 'available',
    ),
  ]);

  @override
  Stream<int> watchItemCount(String playlistId) => Stream.value(1);

  @override
  Future<int> count() async => 1;

  @override
  Future<String> createPlaylist(String name) async => 'new';

  @override
  Future<void> renamePlaylist(String playlistId, String name) async {}

  @override
  Future<void> deletePlaylist(String playlistId) async {}

  @override
  Future<String> addTrack(String playlistId, String trackId) async => 'added';

  @override
  Future<RemovedPlaylistItem> removeItem(String itemId) async => throw UnimplementedError();

  @override
  Future<void> restoreItem(RemovedPlaylistItem removed) async {}

  @override
  Future<void> moveItem(String itemId, int targetPosition) async {}

  @override
  Future<void> moveItemBefore(String itemId, String? beforeItemId) async {}
}

void main() {
  testWidgets('sort sheet uses mutually exclusive radio semantics and returns selection', (
    tester,
  ) async {
    TrackSort? chosen;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        locale: const Locale('zh'),
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                chosen = await showSortSheet(context, current: TrackSort.title);
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(AppRadioRow<TrackSort>), findsNWidgets(TrackSort.values.length));
    expect(find.byType(RadioListTile<TrackSort>), findsNothing);
    expect(find.byType(CheckboxListTile), findsNothing);

    final artistSemantics = tester.getSemantics(
      find.ancestor(of: find.text('按歌手'), matching: find.byType(Semantics)).first,
    );
    final flags = artistSemantics.getSemanticsData().flagsCollection;
    expect(flags.isInMutuallyExclusiveGroup, isTrue);
    expect(flags.isChecked, CheckedState.isFalse);

    await tester.tap(find.text('按歌手'));
    await tester.pumpAndSettle();
    expect(chosen, TrackSort.artist);
  });

  testWidgets('duplicate playlist notice is announced via a live region', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [playlistRepositoryProvider.overrideWithValue(_FakePlaylistRepository())],
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showPlaylistPicker(
                  context,
                  trackIds: const ['track-fab096379bd8eb3636966d5649a975de'],
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('通勤'));
    await tester.pumpAndSettle();
    expect(find.text('歌单里已有这首歌，可再次添加'), findsOneWidget);
    final liveRegion = find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.liveRegion == true,
    );
    expect(find.ancestor(of: find.text('歌单里已有这首歌，可再次添加'), matching: liveRegion), findsWidgets);
  });
}
