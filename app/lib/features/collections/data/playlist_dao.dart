import 'package:drift/drift.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/collections/data/collections_failure.dart';
import 'package:minusic/features/library/data/library_models.dart';

class PlaylistSummary {
  const PlaylistSummary({
    required this.id,
    required this.name,
    required this.itemCount,
    required this.updatedAt,
    this.lastUsedAt,
    this.cover,
  });

  final String id;
  final String name;
  final int itemCount;
  final DateTime updatedAt;

  /// Newest qualifying play of any track in this playlist; null when none was
  /// ever played. Derived from play history, so it survives without extra state.
  final DateTime? lastUsedAt;
  final String? cover;
}

class PlaylistItemView {
  const PlaylistItemView({
    required this.itemId,
    required this.playlistId,
    required this.position,
    required this.trackId,
    required this.title,
    required this.artistName,
    required this.uri,
    required this.availability,
    this.artworkRef,
  });

  final String itemId;
  final String playlistId;
  final int position;
  final String trackId;
  final String title;
  final String artistName;
  final String uri;
  final String availability;
  final String? artworkRef;

  /// The queue source shape for 播放全部: the playlist order is the list order.
  Track toTrack() => Track(
    id: trackId,
    title: title,
    artistName: artistName,
    uri: uri,
    availability: availability,
    artworkRef: artworkRef,
  );
}

/// Snapshot of a removed item so the page can undo exactly that removal.
class RemovedPlaylistItem {
  const RemovedPlaylistItem({
    required this.itemId,
    required this.playlistId,
    required this.trackId,
    required this.position,
  });

  final String itemId;
  final String playlistId;
  final String trackId;
  final int position;
}

class PlaylistDao {
  PlaylistDao(this._database);

  final AppDatabase _database;
  var _serial = 0;

  static const _itemColumns =
      'pi.item_id, pi.playlist_id, pi.position, pi.track_id, t.title, a.name AS artist_name,'
      ' f.uri, f.availability, t.artwork_ref';

  Stream<List<PlaylistSummary>> watchPlaylists() {
    return _database
        .customSelect(
          '''
          SELECT p.id, p.name, p.updated_at,
                 COUNT(pi.item_id) AS item_count,
                 (SELECT t.artwork_ref FROM playlist_items ci JOIN tracks t ON t.id=ci.track_id
                  WHERE ci.playlist_id=p.id AND t.artwork_ref IS NOT NULL AND t.artwork_ref!=''
                  ORDER BY ci.position, ci.item_id LIMIT 1) AS cover,
                 (SELECT MAX(h.played_at) FROM play_history h
                  JOIN playlist_items pi2 ON pi2.track_id = h.track_id
                  WHERE pi2.playlist_id = p.id) AS last_used_at
          FROM playlists p
          LEFT JOIN playlist_items pi ON pi.playlist_id = p.id
          GROUP BY p.id
          ORDER BY p.updated_at DESC, p.id ASC
          ''',
          readsFrom: {
            _database.playlists,
            _database.playlistItems,
            _database.playHistory,
            _database.tracks,
          },
        )
        .watch()
        .map(
          (rows) => rows
              .map(
                (row) => PlaylistSummary(
                  id: row.read<String>('id'),
                  name: row.read<String>('name'),
                  itemCount: row.read<int>('item_count'),
                  cover: row.read<String?>('cover'),
                  updatedAt: DateTime.fromMillisecondsSinceEpoch(row.read<int>('updated_at')),
                  lastUsedAt: row.read<int?>('last_used_at') == null
                      ? null
                      : DateTime.fromMillisecondsSinceEpoch(row.read<int>('last_used_at')),
                ),
              )
              .toList(),
        );
  }

  Stream<List<PlaylistItemView>> watchItems(String playlistId) {
    return _database
        .customSelect(
          '''
          SELECT $_itemColumns
          FROM playlist_items pi
          JOIN tracks t ON t.id = pi.track_id
          JOIN audio_files f ON f.id = t.primary_file_id
          LEFT JOIN artists a ON a.id = t.artist_id
          WHERE pi.playlist_id = ?
          ORDER BY pi.position ASC, pi.item_id ASC
          ''',
          variables: [Variable.withString(playlistId)],
          readsFrom: {
            _database.playlistItems,
            _database.tracks,
            _database.audioFiles,
            _database.artists,
          },
        )
        .watch()
        .map((rows) => rows.map(_readItem).toList());
  }

  Stream<int> watchItemCount(String playlistId) {
    return _database
        .customSelect(
          'SELECT COUNT(*) AS total FROM playlist_items WHERE playlist_id = ?',
          variables: [Variable.withString(playlistId)],
          readsFrom: {_database.playlistItems},
        )
        .watch()
        .map((rows) => rows.isEmpty ? 0 : rows.single.read<int>('total'));
  }

  Future<int> count() async {
    final row = await _database.customSelect('SELECT COUNT(*) AS total FROM playlists').getSingle();
    return row.read<int>('total');
  }

  Future<PlaylistItemView?> findItem(String itemId) async {
    final sql = [
      'SELECT $_itemColumns FROM playlist_items pi',
      'JOIN tracks t ON t.id = pi.track_id',
      'JOIN audio_files f ON f.id = t.primary_file_id',
      'LEFT JOIN artists a ON a.id = t.artist_id',
      'WHERE pi.item_id = ?',
    ].join(' ');
    final rows = await _database
        .customSelect(
          sql,
          variables: [Variable.withString(itemId)],
          readsFrom: {_database.playlistItems, _database.tracks},
        )
        .get();
    return rows.isEmpty ? null : _readItem(rows.single);
  }

  Future<String> createPlaylist(String name, {DateTime? now}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw CollectionsFailure('empty_name', name: name);
    return _database.transaction(() async {
      await _ensureUniqueName(trimmed);
      final timestamp = (now ?? DateTime.now()).millisecondsSinceEpoch;
      final id = _newId('playlist');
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
    });
  }

  Future<void> renamePlaylist(String playlistId, String name, {DateTime? now}) {
    final trimmed = name.trim();
    return _database.transaction(() async {
      if (trimmed.isEmpty) throw CollectionsFailure('empty_name', name: name);
      await _requirePlaylist(playlistId);
      await _ensureUniqueName(trimmed, exceptId: playlistId);
      await (_database.update(
        _database.playlists,
      )..where((row) => row.id.equals(playlistId))).write(
        PlaylistsCompanion(
          name: Value(trimmed),
          updatedAt: Value((now ?? DateTime.now()).millisecondsSinceEpoch),
        ),
      );
    });
  }

  Future<void> deletePlaylist(String playlistId) {
    return _database.transaction(() async {
      await _requirePlaylist(playlistId);
      await (_database.delete(
        _database.playlistItems,
      )..where((row) => row.playlistId.equals(playlistId))).go();
      await (_database.delete(_database.playlists)..where((row) => row.id.equals(playlistId))).go();
    });
  }

  /// Duplicate additions are intentional: every item gets its own itemId
  /// (docs/arch/DATA.md), so nothing is silently deduplicated.
  Future<String> addTrack(String playlistId, String trackId, {DateTime? now}) async {
    return (await addTracks(playlistId, [trackId], now: now)).single;
  }

  Future<List<String>> addTracks(String playlistId, List<String> trackIds, {DateTime? now}) async {
    if (trackIds.isEmpty) return const [];
    final ids = <String>[];
    await _database.transaction(() async {
      await _requirePlaylist(playlistId);
      final maxPosition = await _database
          .customSelect(
            'SELECT COALESCE(MAX(position), -1) AS max_position FROM playlist_items WHERE playlist_id = ?',
            variables: [Variable.withString(playlistId)],
          )
          .getSingle();
      var position = maxPosition.read<int>('max_position') + 1;
      await _database.batch((batch) {
        for (final trackId in trackIds) {
          final itemId = _newId('$playlistId-item');
          ids.add(itemId);
          batch.insert(
            _database.playlistItems,
            PlaylistItemsCompanion.insert(
              itemId: itemId,
              playlistId: playlistId,
              trackId: trackId,
              position: position++,
            ),
          );
        }
      });
      await _touch(playlistId, now);
    });
    return ids;
  }

  Future<RemovedPlaylistItem> removeItem(String itemId, {DateTime? now}) {
    return _database.transaction(() async {
      final item = await findItem(itemId);
      if (item == null) throw const CollectionsFailure('not_found');
      await (_database.delete(
        _database.playlistItems,
      )..where((row) => row.itemId.equals(itemId))).go();
      await _reindex(item.playlistId);
      await _touch(item.playlistId, now);
      return RemovedPlaylistItem(
        itemId: item.itemId,
        playlistId: item.playlistId,
        trackId: item.trackId,
        position: item.position,
      );
    });
  }

  Future<void> restoreItem(RemovedPlaylistItem removed, {DateTime? now}) {
    return _database.transaction(() async {
      await _requirePlaylist(removed.playlistId);
      final exists = await _database
          .customSelect(
            'SELECT item_id FROM playlist_items WHERE item_id = ?',
            variables: [Variable.withString(removed.itemId)],
          )
          .getSingleOrNull();
      if (exists != null) return;
      await _database
          .into(_database.playlistItems)
          .insert(
            PlaylistItemsCompanion.insert(
              itemId: removed.itemId,
              playlistId: removed.playlistId,
              trackId: removed.trackId,
              position: removed.position,
            ),
          );
      await _reindex(removed.playlistId);
      await _touch(removed.playlistId, now);
    });
  }

  /// Moves an item to [targetPosition] (index in the visible order) and rewrites
  /// the whole contiguous position range inside one transaction, so a failure
  /// leaves the stored order untouched.
  Future<void> moveItem(String itemId, int targetPosition, {DateTime? now}) {
    return _database.transaction(() async {
      final item = await findItem(itemId);
      if (item == null) throw const CollectionsFailure('not_found');
      final ordered = await _itemsOf(item.playlistId);
      final from = ordered.indexWhere((entry) => entry.itemId == itemId);
      final to = targetPosition.clamp(0, ordered.length - 1);
      ordered.removeAt(from);
      ordered.insert(to, item);
      await _writePositions(ordered);
      await _touch(item.playlistId, now);
    });
  }

  /// Moves [itemId] before a stable neighbour. A missing neighbour fails
  /// instead of silently moving a different row after a concurrent edit.
  Future<void> moveItemBefore(String itemId, String? beforeItemId, {DateTime? now}) {
    return _database.transaction(() async {
      final item = await findItem(itemId);
      if (item == null) throw const CollectionsFailure('not_found');
      if (itemId == beforeItemId) return;
      final ordered = await _itemsOf(item.playlistId);
      final from = ordered.indexWhere((entry) => entry.itemId == itemId);
      ordered.removeAt(from);
      var to = ordered.length;
      if (beforeItemId != null) {
        to = ordered.indexWhere((entry) => entry.itemId == beforeItemId);
        if (to < 0) throw const CollectionsFailure('concurrent_modification');
      }
      ordered.insert(to, item);
      await _writePositions(ordered);
      await _touch(item.playlistId, now);
    });
  }

  Future<List<PlaylistItemView>> _itemsOf(String playlistId) async {
    final rows = await _database
        .customSelect(
          '''
          SELECT $_itemColumns
          FROM playlist_items pi
          JOIN tracks t ON t.id = pi.track_id
          JOIN audio_files f ON f.id = t.primary_file_id
          LEFT JOIN artists a ON a.id = t.artist_id
          WHERE pi.playlist_id = ?
          ORDER BY pi.position ASC, pi.item_id ASC
          ''',
          variables: [Variable.withString(playlistId)],
        )
        .get();
    return rows.map(_readItem).toList();
  }

  Future<void> _reindex(String playlistId) async {
    await _writePositions(await _itemsOf(playlistId));
  }

  /// Rewrites the whole contiguous position range in one batch/transaction.
  Future<void> _writePositions(List<PlaylistItemView> ordered) async {
    await _database.batch((batch) {
      for (var index = 0; index < ordered.length; index += 1) {
        final entry = ordered[index];
        if (entry.position == index) continue;
        batch.update(
          _database.playlistItems,
          PlaylistItemsCompanion(position: Value(index)),
          where: (row) => row.itemId.equals(entry.itemId),
        );
      }
    });
  }

  PlaylistItemView _readItem(QueryRow row) => PlaylistItemView(
    itemId: row.read<String>('item_id'),
    playlistId: row.read<String>('playlist_id'),
    position: row.read<int>('position'),
    trackId: row.read<String>('track_id'),
    title: row.read<String>('title'),
    artistName: row.read<String?>('artist_name') ?? '',
    uri: row.read<String>('uri'),
    availability: row.read<String>('availability'),
    artworkRef: row.read<String?>('artwork_ref'),
  );

  Future<void> _requirePlaylist(String playlistId) async {
    final existing = await (_database.select(
      _database.playlists,
    )..where((row) => row.id.equals(playlistId))).getSingleOrNull();
    if (existing == null) throw CollectionsFailure('not_found', playlistId: playlistId);
  }

  Future<void> _ensureUniqueName(String name, {String? exceptId}) async {
    final matches = await _database
        .customSelect(
          'SELECT id, name FROM playlists WHERE LOWER(TRIM(name)) = LOWER(?)',
          variables: [Variable.withString(name)],
        )
        .get();
    final conflict = matches.any((row) => row.read<String>('id') != exceptId);
    if (conflict) throw CollectionsFailure('name_taken', name: name);
  }

  Future<void> _touch(String playlistId, DateTime? now) async {
    await (_database.update(_database.playlists)..where((row) => row.id.equals(playlistId))).write(
      PlaylistsCompanion(updatedAt: Value((now ?? DateTime.now()).millisecondsSinceEpoch)),
    );
  }

  String _newId(String prefix) => '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_serial++}';
}
