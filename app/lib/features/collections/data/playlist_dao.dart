import 'package:drift/drift.dart';
import 'package:minusic/core/database/app_database.dart';

class PlaylistSummary {
  const PlaylistSummary({required this.id, required this.name, required this.itemCount});

  final String id;
  final String name;
  final int itemCount;
}

class PlaylistDao {
  PlaylistDao(this._database);

  final AppDatabase _database;
  var _serial = 0;

  Stream<List<PlaylistSummary>> watchPlaylists() {
    return _database
        .customSelect(
          '''
          SELECT p.id, p.name, COUNT(pi.item_id) AS item_count
          FROM playlists p
          LEFT JOIN playlist_items pi ON pi.playlist_id = p.id
          GROUP BY p.id
          ORDER BY p.updated_at DESC, p.id ASC
          ''',
          readsFrom: {_database.playlists, _database.playlistItems},
        )
        .watch()
        .map(
          (rows) => rows
              .map(
                (row) => PlaylistSummary(
                  id: row.read<String>('id'),
                  name: row.read<String>('name'),
                  itemCount: row.read<int>('item_count'),
                ),
              )
              .toList(),
        );
  }

  Future<String> createPlaylist(String name, {DateTime? now}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(name, 'name', 'empty playlist name');
    final timestamp = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final unique = DateTime.now().microsecondsSinceEpoch;
    final id = 'playlist-$unique-${_serial++}';
    await _database
        .into(_database.playlists)
        .insert(
          PlaylistsCompanion.insert(
            id: id,
            name: trimmed,
            createdAt: timestamp,
            updatedAt: timestamp,
          ),
        );
    return id;
  }

  Future<void> addTrack(String playlistId, String trackId, {DateTime? now}) async {
    await _database.transaction(() async {
      final existing = await (_database.select(
        _database.playlists,
      )..where((row) => row.id.equals(playlistId))).getSingleOrNull();
      if (existing == null) throw StateError('playlist_not_found');
      final maxPosition = await _database
          .customSelect(
            'SELECT COALESCE(MAX(position), -1) AS max_position FROM playlist_items WHERE playlist_id = ?',
            variables: [Variable.withString(playlistId)],
          )
          .getSingle();
      final position = maxPosition.read<int>('max_position') + 1;
      final timestamp = (now ?? DateTime.now()).millisecondsSinceEpoch;
      await _database
          .into(_database.playlistItems)
          .insert(
            PlaylistItemsCompanion.insert(
              itemId: '$playlistId-item-${DateTime.now().microsecondsSinceEpoch}-${_serial++}',
              playlistId: playlistId,
              trackId: trackId,
              position: position,
            ),
          );
      await (_database.update(_database.playlists)..where((row) => row.id.equals(playlistId)))
          .write(PlaylistsCompanion(updatedAt: Value(timestamp)));
    });
  }
}
