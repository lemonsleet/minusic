import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/backup/domain/backup_codec.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/backup/domain/backup_models.dart';

void main() {
  BackupPayload sample() => BackupPayload(
    createdAt: DateTime.utc(2026, 12, 24, 9, 30),
    favorites: const [FavoriteBackup(trackId: 't1', addedAtMs: 1000)],
    playlists: const [PlaylistBackup(id: 'p1', name: '通勤', createdAtMs: 10, updatedAtMs: 20)],
    playlistItems: const [
      PlaylistItemBackup(itemId: 'i1', playlistId: 'p1', trackId: 't1', position: 0),
      PlaylistItemBackup(itemId: 'i2', playlistId: 'p1', trackId: 't1', position: 1),
    ],
    history: const [HistoryBackup(id: 7, trackId: 't1', playedAtMs: 300, listenedMs: 30000)],
    settings: const [SettingBackup(key: 'appearance', value: 'light')],
  );

  test('encode then decode round-trips every user-data field and order', () {
    final decoded = BackupCodec.decode(BackupCodec.encode(sample()));
    expect(decoded.createdAt.toUtc(), DateTime.utc(2026, 12, 24, 9, 30));
    expect(decoded.favorites, sample().favorites);
    expect(decoded.playlistItems.map((i) => i.position).toList(), [0, 1]);
    expect(decoded.playlistItems.map((i) => i.itemId).toSet(), {'i1', 'i2'});
    expect(decoded.history.single.listenedMs, 30000);
    expect(decoded.settings.single.value, 'light');
  });

  test('payload exposes counts of each restored collection', () {
    final counts = sample().counts;
    expect(counts.favorites, 1);
    expect(counts.playlists, 1);
    expect(counts.playlistItems, 2);
    expect(counts.playHistory, 1);
    expect(counts.settings, 1);
  });

  test('decode rejects a foreign or wrong-version envelope', () {
    expect(
      () => BackupCodec.decode('{"format":"other","version":1}'),
      throwsA(isA<BackupFormatException>()),
    );
    expect(
      () => BackupCodec.decode('{"format":"minusic-backup","version":99}'),
      throwsA(isA<BackupFormatException>()),
    );
  });

  test('decode rejects non-JSON and truncated payloads', () {
    expect(() => BackupCodec.decode('not json'), throwsA(isA<BackupFormatException>()));
    final partial = BackupCodec.encode(sample()).substring(0, 20);
    expect(() => BackupCodec.decode(partial), throwsA(isA<BackupFormatException>()));
  });

  test('decode rejects duplicate ids and malformed rows', () {
    Map<String, Object?> base() => <String, Object?>{
      'format': 'minusic-backup',
      'version': 1,
      'appSchemaVersion': 7,
      'createdAt': 1,
      'favorites': const <Object?>[],
      'playlists': const <Object?>[],
      'playlistItems': const <Object?>[],
      'genreOverrides': const <Object?>[],
      'playHistory': const <Object?>[],
      'settings': const <Object?>[],
    };
    final dupeItems = base()
      ..['playlists'] = [
        {'id': 'p1', 'name': 'x', 'createdAtMs': 1, 'updatedAtMs': 1},
      ]
      ..['playlistItems'] = [
        {'itemId': 'i1', 'playlistId': 'p1', 'trackId': 't1', 'position': 0},
        {'itemId': 'i1', 'playlistId': 'p1', 'trackId': 't2', 'position': 1},
      ];
    expect(() => BackupCodec.decode(jsonEncode(dupeItems)), throwsA(isA<BackupFormatException>()));
    final dupFav = base()
      ..['favorites'] = [
        {'trackId': 't1', 'addedAtMs': 1},
        {'trackId': 't1', 'addedAtMs': 2},
      ];
    expect(() => BackupCodec.decode(jsonEncode(dupFav)), throwsA(isA<BackupFormatException>()));
    final badRow = base()
      ..['favorites'] = [
        {'trackId': 123},
      ];
    expect(() => BackupCodec.decode(jsonEncode(badRow)), throwsA(isA<BackupFormatException>()));
  });

  test('legacy genreOverrides sections are ignored, never written', () {
    // Backups stamped 7-9 carry manual categories; v1.13 removed them, so
    // decoding must ignore the section (even malformed rows) instead of
    // failing, and new backups must not write it back.
    final legacy = jsonDecode(BackupCodec.encode(sample())) as Map<String, dynamic>;
    legacy['appSchemaVersion'] = 9;
    legacy['genreOverrides'] = [
      {'trackId': 't1', 'genreId': 'preset:流行', 'createdAtMs': 1},
      {'trackId': 't1', 'genreId': 'preset:流行', 'createdAtMs': 2},
    ];
    final decoded = BackupCodec.decode(jsonEncode(legacy));
    expect(decoded.favorites, hasLength(1));
    final encoded = jsonDecode(BackupCodec.encode(decoded)) as Map<String, dynamic>;
    expect(encoded.containsKey('genreOverrides'), isFalse);
  });

  test('decode rejects duplicate history ids', () {
    final dupHistory = jsonDecode(BackupCodec.encode(sample())) as Map<String, dynamic>;
    dupHistory['playHistory'] = [
      {'id': 3, 'trackId': 't1', 'playedAtMs': 10, 'listenedMs': 30000},
      {'id': 3, 'trackId': 't1', 'playedAtMs': 20, 'listenedMs': 30000},
    ];
    expect(() => BackupCodec.decode(jsonEncode(dupHistory)), throwsA(isA<BackupFormatException>()));
  });

  test('settings preserve schemaVersion, empty values and v1 default schemaVersion', () {
    final payload = BackupPayload(
      createdAt: DateTime.utc(2026, 12, 24),
      favorites: const [],
      playlists: const [],
      playlistItems: const [],
      history: const [],
      settings: const [SettingBackup(key: 'k', value: '', schemaVersion: 3)],
    );
    final decoded = BackupCodec.decode(BackupCodec.encode(payload));
    expect(decoded.settings.single.value, '');
    expect(decoded.settings.single.schemaVersion, 3);
    final legacy = jsonDecode(BackupCodec.encode(payload)) as Map<String, dynamic>;
    legacy['settings'] = [
      {'key': 'legacy', 'value': 'x'},
    ];
    expect(BackupCodec.decode(jsonEncode(legacy)).settings.single.schemaVersion, 1);
  });

  test('appSchemaVersion matches the database and accepts the legacy range', () {
    expect(backupAppSchemaVersion, AppDatabase.currentSchemaVersion);
    final encoded = jsonDecode(BackupCodec.encode(sample())) as Map<String, dynamic>;
    expect(encoded['appSchemaVersion'], AppDatabase.currentSchemaVersion);
    // Genuine v7 backups and v8 backups mis-stamped as 7 by the old
    // hardcoded constant must both restore; future versions are refused.
    for (final accepted in [7, 8, backupAppSchemaVersion]) {
      final doc = jsonDecode(BackupCodec.encode(sample())) as Map<String, dynamic>;
      doc['appSchemaVersion'] = accepted;
      expect(BackupCodec.decode(jsonEncode(doc)).favorites, hasLength(1));
    }
    for (final rejected in [6, backupAppSchemaVersion + 1, '9', null]) {
      final doc = jsonDecode(BackupCodec.encode(sample())) as Map<String, dynamic>;
      doc['appSchemaVersion'] = rejected;
      expect(() => BackupCodec.decode(jsonEncode(doc)), throwsA(isA<BackupFormatException>()));
    }
  });

  test('manual metadata and lyrics round-trip; legacy documents decode as null', () {
    final payload = BackupPayload(
      createdAt: DateTime.utc(2026, 12, 28),
      favorites: const [],
      playlists: const [],
      playlistItems: const [],
      history: const [],
      settings: const [],
      trackMetadata: const [
        TrackMetadataBackup(
          trackId: 't1',
          title: '手动标题',
          artistName: '手动歌手',
          albumSource: 'manual',
          lyricsText: '[00:01.00]歌词',
          lyricsSource: 'file',
          lyricsFileName: 'a.lrc',
        ),
        TrackMetadataBackup(trackId: 't2', lyricsText: '只有歌词', lyricsSource: 'paste'),
      ],
    );
    final decoded = BackupCodec.decode(BackupCodec.encode(payload));
    expect(decoded.trackMetadata, payload.trackMetadata);
    expect(decoded.counts.trackMetadata, 2);

    final legacy = jsonDecode(BackupCodec.encode(payload)) as Map<String, dynamic>;
    legacy.remove('trackMetadata');
    legacy['appSchemaVersion'] = 7;
    expect(BackupCodec.decode(jsonEncode(legacy)).trackMetadata, isNull);
  });
}
