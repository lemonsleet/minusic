import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:minusic/features/library/data/library_models.dart';

/// One-time repair of legacy library data, run by the v8 -> v9 migration.
///
/// Two historical identity bugs are repaired here:
///  * scanned artist ids embedded the per-file content hash, splitting one
///    singer into one artist row per song (merged by normalized name);
///  * a track id equalled the full-file hash, so editing tags externally
///    and rescanning split one song into two tracks (merged back, with
///    favorites / playlist items / genre overrides / history / lyrics and
///    the playback snapshot re-pointed at the survivor).
///
/// All statements are plain SQL against the v9 schema so the migration and
/// the DAO rescan path can share [mergeTrackInto].
Future<void> repairLegacyLibraryData(GeneratedDatabase db) async {
  await _backfillScannedTagValues(db);
  await _mergeArtistsByNormalizedName(db);
  await _unpinManualUnknownArtist(db);
  await _mergeSplitTracks(db);
  await _backfillFileTrackLinks(db);
  await _deleteOrphanArtists(db);
}

Future<List<Map<String, Object?>>> _rows(
  GeneratedDatabase db,
  String sql, [
  List<Variable<Object>> variables = const [],
]) async {
  final rows = await db.customSelect(sql, variables: variables).get();
  return rows.map((row) => row.data).toList();
}

Future<void> _backfillScannedTagValues(GeneratedDatabase db) async {
  // The tag original is only known while the displayed value still comes
  // from the tag; manual rows keep null until the next rescan records it.
  await db.customStatement(
    "UPDATE tracks SET scanned_title = title WHERE scanned_title IS NULL AND title_source != 'manual'",
  );
  await db.customStatement(
    "UPDATE tracks SET scanned_album_name = album_name WHERE scanned_album_name IS NULL AND album_source != 'manual'",
  );
  await db.customStatement(
    'UPDATE tracks SET scanned_artist_name = '
    '(SELECT name FROM artists WHERE artists.id = tracks.artist_id) '
    "WHERE scanned_artist_name IS NULL AND artist_source != 'manual'",
  );
}

Future<void> _mergeArtistsByNormalizedName(GeneratedDatabase db) async {
  final artists = await _rows(db, 'SELECT id, name FROM artists');
  if (artists.isEmpty) return;
  final counts = await _rows(
    db,
    'SELECT artist_id, COUNT(*) AS c FROM tracks WHERE artist_id IS NOT NULL GROUP BY artist_id',
  );
  final trackCount = <String, int>{
    for (final row in counts) row['artist_id']! as String: row['c']! as int,
  };
  final groups = <String, List<Map<String, Object?>>>{};
  for (final artist in artists) {
    final id = artist['id']! as String;
    final name = artist['name']! as String;
    final canonical = id.startsWith('manual-artist:')
        ? manualArtistId(name)
        : scannedArtistId(name);
    groups.putIfAbsent(canonical, () => []).add(artist);
  }
  for (final entry in groups.entries) {
    final canonical = entry.key;
    final members = entry.value;
    // Display casing comes from the member carrying the most tracks.
    members.sort((a, b) {
      final byCount = (trackCount[b['id']] ?? 0).compareTo(trackCount[a['id']] ?? 0);
      if (byCount != 0) return byCount;
      return (a['id']! as String).compareTo(b['id']! as String);
    });
    final displayName = displayArtistName(members.first['name']! as String);
    await db.customStatement(
      'INSERT INTO artists (id, name, normalized_name) VALUES (?, ?, ?) '
      'ON CONFLICT(id) DO UPDATE SET name = excluded.name, '
      'normalized_name = excluded.normalized_name',
      [canonical, displayName, normalizeArtistName(displayName)],
    );
    for (final member in members) {
      final oldId = member['id']! as String;
      if (oldId == canonical) continue;
      await db.customStatement('UPDATE tracks SET artist_id = ? WHERE artist_id = ?', [
        canonical,
        oldId,
      ]);
      await db.customStatement('DELETE FROM artists WHERE id = ?', [oldId]);
    }
  }
}

Future<void> _unpinManualUnknownArtist(GeneratedDatabase db) async {
  // Clearing the artist in the editor used to pin a manual "未知歌手" that
  // no rescan could ever replace. Convert those rows back to the scanned
  // unknown artist so the next rescan restores the tag value.
  final unknownId = scannedArtistId(unknownArtistName);
  await db.customStatement(
    'INSERT OR IGNORE INTO artists (id, name, normalized_name) VALUES (?, ?, ?)',
    [unknownId, unknownArtistName, normalizeArtistName(unknownArtistName)],
  );
  await db.customStatement(
    "UPDATE tracks SET artist_id = ?, artist_source = 'embedded' "
    "WHERE artist_source = 'manual' AND artist_id IN "
    '(SELECT id FROM artists WHERE normalized_name = ?)',
    [unknownId, normalizeArtistName(unknownArtistName)],
  );
}

Future<void> _mergeSplitTracks(GeneratedDatabase db) async {
  // Ordered by id so which edge wins under the A6 guard below is
  // deterministic instead of depending on the storage order.
  final tracks = await _rows(
    db,
    'SELECT id, identity_key, primary_file_id FROM tracks ORDER BY id ASC',
  );
  if (tracks.length < 2) return;
  final files = await _rows(db, 'SELECT id, identity_key, availability FROM audio_files');
  final fileIdentity = <String, String>{
    for (final file in files) file['id']! as String: file['identity_key']! as String,
  };
  final fileAvailable = <String, bool>{
    for (final file in files) file['id']! as String: file['availability'] == 'available',
  };
  final primaryOf = <String, String>{
    for (final track in tracks) track['id']! as String: track['primary_file_id']! as String,
  };

  // Union-find over tracks that are really the same song: they share the
  // primary file, or one track's identity is the current content identity
  // of another track's primary file (the post-tag-edit duplicate).
  final parent = <String, String>{
    for (final track in tracks) track['id']! as String: track['id']! as String,
  };
  String find(String id) {
    var root = id;
    while (parent[root] != root) {
      root = parent[root]!;
    }
    while (parent[id] != root) {
      final next = parent[id]!;
      parent[id] = root;
      id = next;
    }
    return root;
  }

  // Available primary files per group root. A group may hold at most
  // one available copy: two distinct available primaries are two real
  // copies of the same content, never one track.
  final availablePrimaries = <String, Set<String>>{
    for (final track in tracks)
      track['id']! as String: {
        if (fileAvailable[track['primary_file_id']] ?? false) track['primary_file_id']! as String,
      },
  };

  void union(String a, String b) {
    final ra = find(a);
    final rb = find(b);
    if (ra == rb) return;
    // Transitive guard (A6): the pairwise check below only stops a
    // direct edge between two available copies. An unavailable bridge
    // track could still chain two available copies into one group
    // (avail A - offline B - avail C), merging copies that must stay
    // separate. Conservatively skip any union whose merged group
    // would hold more than one distinct available primary file; the
    // bridge then merges with only the first side it reached.
    final merged = {...availablePrimaries[ra]!, ...availablePrimaries[rb]!};
    if (merged.length > 1) return;
    parent[rb] = ra;
    availablePrimaries[ra] = merged;
    availablePrimaries.remove(rb);
  }

  final byPrimaryFile = <String, String>{};
  final byPrimaryFileIdentity = <String, List<String>>{};
  for (final track in tracks) {
    final id = track['id']! as String;
    final primaryFileId = track['primary_file_id']! as String;
    final previous = byPrimaryFile[primaryFileId];
    if (previous != null) union(previous, id);
    byPrimaryFile[primaryFileId] = id;
    final identity = fileIdentity[primaryFileId];
    if (identity != null) {
      byPrimaryFileIdentity.putIfAbsent(identity, () => []).add(id);
    }
  }
  for (final track in tracks) {
    final id = track['id']! as String;
    for (final other in byPrimaryFileIdentity[track['identity_key']] ?? const <String>[]) {
      if (other == id) continue;
      // Content identity is only a weak hint: two copies of the same
      // content with distinct, still-available primary files are two
      // tracks, and merging them would let editing one hijack the
      // other's references. Only merge when at most one side still has
      // a usable primary (the post-tag-edit split pair).
      final primaryA = primaryOf[id]!;
      final primaryB = primaryOf[other]!;
      if (primaryA != primaryB &&
          (fileAvailable[primaryA] ?? false) &&
          (fileAvailable[primaryB] ?? false)) {
        continue;
      }
      union(id, other);
    }
  }

  final groups = <String, List<String>>{};
  for (final track in tracks) {
    final id = track['id']! as String;
    groups.putIfAbsent(find(id), () => []).add(id);
  }
  for (final group in groups.values) {
    if (group.length < 2) continue;
    final survivor = await _pickSurvivor(db, group, fileIdentity);
    for (final donor in group) {
      if (donor != survivor) await mergeTrackInto(db, survivor, donor);
    }
    await _refreshSurvivorIdentity(db, survivor);
  }
}

Future<String> _pickSurvivor(
  GeneratedDatabase db,
  List<String> group,
  Map<String, String> fileIdentity,
) async {
  var best = group.first;
  var bestScore = -1;
  for (final id in group) {
    final rows = await _rows(
      db,
      'SELECT identity_key, primary_file_id, title_source, artist_source, '
      'album_source, lyrics_text FROM tracks WHERE id = ?',
      [Variable.withString(id)],
    );
    final track = rows.single;
    final refs = await _rows(
      db,
      'SELECT '
      '(SELECT COUNT(*) FROM favorites WHERE track_id = ?) + '
      '(SELECT COUNT(*) FROM playlist_items WHERE track_id = ?) + '
      '(SELECT COUNT(*) FROM genre_overrides WHERE track_id = ?) + '
      '(SELECT COUNT(*) FROM play_history WHERE track_id = ?) AS c',
      List.filled(4, Variable.withString(id)),
    );
    var score = (refs.single['c']! as int) * 10;
    for (final source in ['title_source', 'artist_source', 'album_source']) {
      if (track[source] == 'manual') score += 3;
    }
    if (track['lyrics_text'] != null) score += 3;
    if (fileIdentity[track['primary_file_id']] == track['identity_key']) score += 1;
    if (score > bestScore || (score == bestScore && id.compareTo(best) < 0)) {
      best = id;
      bestScore = score;
    }
  }
  return best;
}

Future<void> _refreshSurvivorIdentity(GeneratedDatabase db, String survivorId) async {
  final rows = await _rows(
    db,
    'SELECT t.identity_key AS track_identity, f.identity_key AS file_identity, '
    't.primary_file_id AS primary_file_id FROM tracks t '
    'LEFT JOIN audio_files f ON f.id = t.primary_file_id WHERE t.id = ?',
    [Variable.withString(survivorId)],
  );
  if (rows.isEmpty) return;
  final fileIdentity = rows.single['file_identity'] as String?;
  if (fileIdentity == null || fileIdentity == rows.single['track_identity']) return;
  final conflict = await _rows(db, 'SELECT id FROM tracks WHERE identity_key = ? AND id != ?', [
    Variable.withString(fileIdentity),
    Variable.withString(survivorId),
  ]);
  if (conflict.isNotEmpty) return;
  await db.customStatement('UPDATE tracks SET identity_key = ? WHERE id = ?', [
    fileIdentity,
    survivorId,
  ]);
}

/// Merges [donorId] into [survivorId]: user references move, manual edits
/// and lyrics are adopted when the survivor lacks them, fresher scanned
/// values win for embedded fields, then the donor row is deleted.
Future<void> mergeTrackInto(GeneratedDatabase db, String survivorId, String donorId) async {
  if (survivorId == donorId) return;
  final survivorRows = await _rows(db, 'SELECT * FROM tracks WHERE id = ?', [
    Variable.withString(survivorId),
  ]);
  final donorRows = await _rows(db, 'SELECT * FROM tracks WHERE id = ?', [
    Variable.withString(donorId),
  ]);
  if (survivorRows.isEmpty || donorRows.isEmpty) return;
  final survivor = survivorRows.single;
  final donor = donorRows.single;

  final donorFile = await _rows(db, 'SELECT identity_key FROM audio_files WHERE id = ?', [
    Variable.withString(donor['primary_file_id']! as String),
  ]);
  final survivorFile = await _rows(db, 'SELECT identity_key FROM audio_files WHERE id = ?', [
    Variable.withString(survivor['primary_file_id']! as String),
  ]);
  final donorIsFresher =
      donorFile.isNotEmpty &&
      donorFile.single['identity_key'] == donor['identity_key'] &&
      (survivorFile.isEmpty || survivorFile.single['identity_key'] != survivor['identity_key']);

  final updates = <String, Object?>{};
  void adoptManual(String valueColumn, String sourceColumn) {
    if (survivor[sourceColumn] != 'manual' && donor[sourceColumn] == 'manual') {
      updates[valueColumn] = donor[valueColumn];
      updates[sourceColumn] = 'manual';
    } else if (donorIsFresher && survivor[sourceColumn] != 'manual') {
      updates[valueColumn] = donor[valueColumn];
    }
  }

  adoptManual('title', 'title_source');
  adoptManual('artist_id', 'artist_source');
  adoptManual('album_name', 'album_source');
  if (survivor['lyrics_text'] == null && donor['lyrics_text'] != null) {
    updates['lyrics_text'] = donor['lyrics_text'];
    updates['lyrics_source'] = donor['lyrics_source'];
    updates['lyrics_file_name'] = donor['lyrics_file_name'];
  }
  // Scanned tag originals must track the displayed (fresher) values:
  // when the donor is fresher its scanned_* wins outright, otherwise
  // "restore tag artist" would resurrect the pre-edit value.
  for (final column in ['scanned_title', 'scanned_artist_name', 'scanned_album_name']) {
    if (donor[column] != null && (donorIsFresher || survivor[column] == null)) {
      updates[column] = donor[column];
    }
  }
  for (final column in ['duration_ms', 'mime_type', 'container', 'codec', 'artwork_ref']) {
    if (survivor[column] == null && donor[column] != null) {
      updates[column] = donor[column];
    }
  }
  if (updates.isNotEmpty) {
    final assignments = updates.keys.map((column) => '$column = ?').join(', ');
    await db.customStatement('UPDATE tracks SET $assignments WHERE id = ?', [
      ...updates.values,
      survivorId,
    ]);
  }

  await db.customStatement(
    'INSERT OR IGNORE INTO favorites (track_id, added_at) '
    'SELECT ?, added_at FROM favorites WHERE track_id = ?',
    [survivorId, donorId],
  );
  await db.customStatement('DELETE FROM favorites WHERE track_id = ?', [donorId]);
  await db.customStatement('UPDATE playlist_items SET track_id = ? WHERE track_id = ?', [
    survivorId,
    donorId,
  ]);
  // Category/genre tables were dropped in schema v10; this merge also
  // runs from the DAO rescan path, so only touch them when present
  // (the v8 -> v9 repair still needs them).
  final genreTables = await _rows(
    db,
    "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'genre_overrides'",
  );
  if (genreTables.isNotEmpty) {
    await db.customStatement(
      'INSERT OR IGNORE INTO genre_overrides (track_id, genre_id, created_at) '
      'SELECT ?, genre_id, created_at FROM genre_overrides WHERE track_id = ?',
      [survivorId, donorId],
    );
    await db.customStatement('DELETE FROM genre_overrides WHERE track_id = ?', [donorId]);
    await db.customStatement(
      'INSERT OR IGNORE INTO track_genres (track_id, genre_id, origin, raw_tag_value) '
      'SELECT ?, genre_id, origin, raw_tag_value FROM track_genres WHERE track_id = ?',
      [survivorId, donorId],
    );
    await db.customStatement('DELETE FROM track_genres WHERE track_id = ?', [donorId]);
    final survivorTags = await _rows(
      db,
      'SELECT COUNT(*) AS c FROM track_genre_tags WHERE track_id = ?',
      [Variable.withString(survivorId)],
    );
    if ((survivorTags.single['c']! as int) == 0) {
      await db.customStatement('UPDATE track_genre_tags SET track_id = ? WHERE track_id = ?', [
        survivorId,
        donorId,
      ]);
    } else {
      await db.customStatement('DELETE FROM track_genre_tags WHERE track_id = ?', [donorId]);
    }
  }
  await db.customStatement('UPDATE play_history SET track_id = ? WHERE track_id = ?', [
    survivorId,
    donorId,
  ]);
  await db.customStatement('UPDATE audio_files SET track_id = ? WHERE track_id = ?', [
    survivorId,
    donorId,
  ]);
  await db.customStatement(
    'UPDATE playback_snapshot SET current_track_id = ? WHERE current_track_id = ?',
    [survivorId, donorId],
  );
  await _rewriteQueueTrackId(db, donorId, survivorId);
  await db.customStatement('DELETE FROM tracks WHERE id = ?', [donorId]);
}

Future<void> _rewriteQueueTrackId(GeneratedDatabase db, String donorId, String survivorId) async {
  final rows = await _rows(db, 'SELECT id, queue_json FROM playback_snapshot');
  for (final row in rows) {
    final raw = row['queue_json'] as String?;
    if (raw == null || !raw.contains(donorId)) continue;
    Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      continue;
    }
    var changed = false;
    void walk(Object? node) {
      if (node is Map) {
        final track = node['track'];
        if (track is Map && track['id'] == donorId) {
          track['id'] = survivorId;
          changed = true;
        }
        node.values.forEach(walk);
      } else if (node is List) {
        node.forEach(walk);
      }
    }

    walk(decoded);
    if (changed) {
      await db.customStatement('UPDATE playback_snapshot SET queue_json = ? WHERE id = ?', [
        jsonEncode(decoded),
        row['id'],
      ]);
    }
  }
}

Future<void> _backfillFileTrackLinks(GeneratedDatabase db) async {
  await db.customStatement(
    'UPDATE audio_files SET track_id = NULL WHERE track_id IS NOT NULL '
    'AND track_id NOT IN (SELECT id FROM tracks)',
  );
  final files = await _rows(
    db,
    'SELECT id, identity_key FROM audio_files WHERE track_id IS NULL ORDER BY id ASC',
  );
  for (final file in files) {
    // The primary-file claimant wins (A1): with two copies of the same
    // content, one track's identity equals both files' identity, so an
    // identity-first lookup would cross-link the second copy's file to
    // the first copy's track. Identity is only a fallback when no track
    // claims this file as primary, and only when it names exactly one
    // candidate -- an ambiguous identity stays unlinked rather than
    // guessing.
    final byPrimary = await _rows(
      db,
      'SELECT id FROM tracks WHERE primary_file_id = ? ORDER BY id ASC',
      [Variable.withString(file['id']! as String)],
    );
    final String? trackId;
    if (byPrimary.isNotEmpty) {
      trackId = byPrimary.first['id']! as String;
    } else {
      final byIdentity = await _rows(db, 'SELECT id FROM tracks WHERE identity_key = ?', [
        Variable.withString(file['identity_key']! as String),
      ]);
      trackId = byIdentity.length == 1 ? byIdentity.single['id']! as String : null;
    }
    if (trackId == null) continue;
    await db.customStatement('UPDATE audio_files SET track_id = ? WHERE id = ?', [
      trackId,
      file['id'],
    ]);
  }
}

Future<void> _deleteOrphanArtists(GeneratedDatabase db) async {
  await db.customStatement(
    'DELETE FROM artists WHERE id NOT IN '
    '(SELECT DISTINCT artist_id FROM tracks WHERE artist_id IS NOT NULL)',
  );
}
