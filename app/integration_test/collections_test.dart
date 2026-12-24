import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/collections/data/history_repository.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/library/data/classification_service.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/library_platform_gateway.dart';
import 'package:minusic/features/library/data/library_repository.dart';
import 'package:minusic/features/library/data/sources_repository.dart';

ScannedAudio _audio({String externalId = '1', String identity = 'track-1', String title = '夜航'}) {
  return ScannedAudio(
    source: const AudioSource(
      id: 'media-store',
      type: SourceType.mediaStore,
      uri: 'content://media-store',
      displayName: '设备音频',
    ),
    file: AudioFileIdentity(
      externalId: externalId,
      identityKey: identity,
      uri: 'content://media-store/$externalId',
      relativePath: 'Music/$externalId.mp3',
    ),
    metadata: AudioMetadata(
      title: title,
      artistName: '林一',
      artistId: 'artist-1',
      durationMs: 120000,
      mimeType: 'audio/mpeg',
      genres: const ['Pop', 'Jazz'],
    ),
  );
}

class _Gateway extends LibraryPlatformGateway {
  _Gateway(this.events);
  final List<ScanEvent> events;
  @override
  Stream<ScanEvent> scanAll(String requestId) =>
      Stream.fromIterable(events.map((event) => event.withRequestId(requestId)));
  @override
  Stream<ScanEvent> importSaf(String requestId, List<String> uris) => scanAll(requestId);
  @override
  Future<List<String>> pickAudioFiles() async => const [];
  @override
  Future<String?> pickAudioDirectory() async => null;
  @override
  Future<void> cancelScan(String requestId) async {}
  @override
  Stream<String> watchChanges() => const Stream.empty();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Task 5 collections survive rescan and source reconciliation on Android',
    (tester) async {
      final db = AppDatabase.forTest(NativeDatabase.memory());
      addTearDown(db.close);
      await db.libraryDao.upsertAudio(_audio());
      await db.libraryDao.upsertAudio(_audio(externalId: '2', identity: 'track-2', title: '晚风'));
      final favorites = DriftFavoriteRepository(db);
      final playlists = DriftPlaylistRepository(db);
      final history = DriftHistoryRepository(db);
      final classification = DriftClassificationService(db);

      await favorites.setFavorite('track-2', true);
      final playlistId = await playlists.createPlaylist('通勤');
      await playlists.addTrack(playlistId, 'track-2');
      await playlists.addTrack(playlistId, 'track-2');
      await history.recordPlay('track-2', 31000);
      await classification.saveGenreOverrides('track-1', {'preset:电子'});

      await db.libraryDao.upsertAudio(_audio());
      expect(await classification.effectiveGenreIds('track-1'), {'preset:电子'});
      expect(await db.libraryDao.rawGenreTags('track-1'), unorderedEquals(['Pop', 'Jazz']));

      final library = DriftLibraryRepository(
        database: db,
        gateway: _Gateway([
          ScanEvent.batch(items: [_audio()], processedCount: 1),
          const ScanEvent.complete(processedCount: 1),
        ]),
      );
      final sources = DriftSourcesRepository(database: db, library: library);
      await sources.reconcile('android-task5-reconcile', 'media-store').last;

      final remaining = await db.libraryDao.loadTracks(const TrackQuery());
      expect(remaining.map((track) => track.id), containsAll(<String>['track-1', 'track-2']));
      expect(remaining.firstWhere((track) => track.id == 'track-2').availability, 'offline');
      expect(await favorites.watchFavorite('track-2').first, isTrue);
      expect(await playlists.watchItems(playlistId).first, hasLength(2));
      expect(await history.watchRecent().first, hasLength(1));

      final removed = await playlists.removeItem(
        (await playlists.watchItems(playlistId).first).first.itemId,
      );
      await playlists.restoreItem(removed);
      expect((await playlists.watchItems(playlistId).first).map((item) => item.position), [0, 1]);
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
