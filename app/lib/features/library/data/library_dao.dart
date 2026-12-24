import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/library/data/library_models.dart';

class LibraryDao {
  LibraryDao(this._database);

  final AppDatabase _database;

  Future<void> upsertAudio(ScannedAudio audio) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final source = audio.source;
    final file = audio.file;
    final metadata = audio.metadata;
    final fileId = '${source.id}:${file.externalId}';

    await _database.transaction(() async {
      await _database
          .into(_database.sources)
          .insertOnConflictUpdate(
            SourcesCompanion.insert(
              id: source.id,
              type: source.type.name,
              uri: source.uri,
              displayName: source.displayName,
              grantedAt: Value(now),
              lastSeenAt: now,
              status: const Value('online'),
            ),
          );
      await _database
          .into(_database.audioFiles)
          .insertOnConflictUpdate(
            AudioFilesCompanion.insert(
              id: fileId,
              sourceId: source.id,
              externalId: file.externalId,
              uri: file.uri,
              relativePath: file.relativePath,
              sizeBytes: Value(file.sizeBytes),
              mtimeMs: Value(file.mtimeMs),
              contentHash: Value(file.contentHash),
              identityKey: file.identityKey,
              availability: const Value('available'),
            ),
          );
      await _database
          .into(_database.artists)
          .insertOnConflictUpdate(
            ArtistsCompanion.insert(
              id: metadata.artistId,
              name: metadata.artistName,
              normalizedName: metadata.artistName.trim().toLowerCase(),
            ),
          );
      await _database
          .into(_database.tracks)
          .insertOnConflictUpdate(
            TracksCompanion.insert(
              id: file.identityKey,
              identityKey: file.identityKey,
              primaryFileId: fileId,
              title: metadata.title,
              artistId: Value(metadata.artistId),
              albumName: Value(metadata.albumName),
              durationMs: Value(metadata.durationMs),
              mimeType: Value(metadata.mimeType),
              container: Value(metadata.container),
              codec: Value(metadata.codec),
              artworkRef: Value(metadata.artworkRef),
            ),
          );

      await (_database.delete(_database.trackGenres)
            ..where((row) => row.trackId.equals(file.identityKey))
            ..where((row) => row.origin.equals('tag')))
          .go();
      await (_database.delete(
        _database.trackGenreTags,
      )..where((row) => row.trackId.equals(file.identityKey))).go();
      for (final (index, rawTag) in metadata.genres.indexed) {
        final normalized = rawTag.trim();
        if (normalized.isEmpty) continue;
        final genreId = 'genre:${normalized.toLowerCase()}';
        await _database
            .into(_database.genres)
            .insertOnConflictUpdate(GenresCompanion.insert(id: genreId, name: normalized));
        await _database
            .into(_database.trackGenres)
            .insertOnConflictUpdate(
              TrackGenresCompanion.insert(
                trackId: file.identityKey,
                genreId: genreId,
                origin: 'tag',
                rawTagValue: rawTag,
              ),
            );
        await _database
            .into(_database.trackGenreTags)
            .insert(
              TrackGenreTagsCompanion.insert(
                trackId: file.identityKey,
                genreId: genreId,
                rawTagValue: rawTag,
                position: index,
              ),
            );
      }
      await _updatePrimaryFile(file.identityKey);
    });
  }

  Future<void> _updatePrimaryFile(String identityKey) async {
    final query = _database.select(_database.audioFiles).join([
      innerJoin(_database.sources, _database.sources.id.equalsExp(_database.audioFiles.sourceId)),
    ])..where(_database.audioFiles.identityKey.equals(identityKey));
    final rows = await query.get();
    if (rows.isEmpty) return;
    final candidates =
        rows.map((row) {
          final file = row.readTable(_database.audioFiles);
          final source = row.readTable(_database.sources);
          return (
            file: file,
            source: source,
            available: file.availability == 'available' && source.status == 'online',
          );
        }).toList()..sort((a, b) {
          if (a.available != b.available) return a.available ? -1 : 1;
          if (a.source.type != b.source.type) return a.source.type == 'mediaStore' ? -1 : 1;
          return a.file.id.compareTo(b.file.id);
        });
    await (_database.update(_database.tracks)..where((row) => row.identityKey.equals(identityKey)))
        .write(TracksCompanion(primaryFileId: Value(candidates.first.file.id)));
  }

  Future<void> setSourceAvailability(String sourceId, String status) async {
    await _database.transaction(() async {
      await (_database.update(
        _database.sources,
      )..where((row) => row.id.equals(sourceId))).write(SourcesCompanion(status: Value(status)));
      await (_database.update(
        _database.audioFiles,
      )..where((row) => row.sourceId.equals(sourceId))).write(
        AudioFilesCompanion(availability: Value(status == 'online' ? 'available' : status)),
      );
      final identities =
          await (_database.selectOnly(_database.audioFiles, distinct: true)
                ..addColumns([_database.audioFiles.identityKey])
                ..where(_database.audioFiles.sourceId.equals(sourceId)))
              .get();
      for (final row in identities) {
        await _updatePrimaryFile(row.read(_database.audioFiles.identityKey)!);
      }
    });
  }

  Future<bool> hasTracks() async {
    final count = _database.tracks.id.count();
    final row = await (_database.selectOnly(_database.tracks)..addColumns([count])).getSingle();
    return (row.read(count) ?? 0) > 0;
  }

  Stream<List<Track>> watchTracks(TrackQuery query) {
    final search = query.search.trim();
    final pattern = '%${search.replaceAll(r'', r'\').replaceAll('%', r'%').replaceAll('_', r'_')}%';
    final after = query.after;
    return _database
        .customSelect(
          '''
      SELECT t.id, t.title, t.album_name, t.duration_ms, t.artwork_ref,
             f.uri, f.availability, a.name AS artist_name,
             GROUP_CONCAT(g.name, char(31)) AS genre_names
      FROM tracks t
      JOIN audio_files f ON f.id = t.primary_file_id
      LEFT JOIN artists a ON a.id = t.artist_id
      LEFT JOIN track_genres tg ON tg.track_id = t.id
      LEFT JOIN genres g ON g.id = tg.genre_id
      WHERE (? = '' OR t.title LIKE ? ESCAPE '\\' OR a.name LIKE ? ESCAPE '\\')
        AND (? = 1 OR t.title > ? COLLATE NOCASE
             OR (t.title = ? COLLATE NOCASE AND t.id > ?))
      GROUP BY t.id
      ORDER BY t.title COLLATE NOCASE ASC, t.id ASC
      LIMIT ?
      ''',
          variables: [
            Variable.withString(search),
            Variable.withString(pattern),
            Variable.withString(pattern),
            Variable.withBool(after == null),
            Variable.withString(after?.title ?? ''),
            Variable.withString(after?.title ?? ''),
            Variable.withString(after?.id ?? ''),
            Variable.withInt(query.limit),
          ],
          readsFrom: {
            _database.tracks,
            _database.audioFiles,
            _database.artists,
            _database.trackGenres,
            _database.genres,
          },
        )
        .watch()
        .map((rows) => rows.map(_readTrack).toList());
  }

  Future<List<Track>> loadTracks(TrackQuery query) => watchTracks(query).first;

  Future<Track?> findTrackById(String trackId) async {
    final rows = await _database
        .customSelect(
          '''
      SELECT t.id, t.title, t.album_name, t.duration_ms, t.artwork_ref,
             f.uri, f.availability, a.name AS artist_name,
             GROUP_CONCAT(g.name, char(31)) AS genre_names
      FROM tracks t
      JOIN audio_files f ON f.id = t.primary_file_id
      LEFT JOIN artists a ON a.id = t.artist_id
      LEFT JOIN track_genres tg ON tg.track_id = t.id
      LEFT JOIN genres g ON g.id = tg.genre_id
      WHERE t.id = ?
      GROUP BY t.id
      ''',
          variables: [Variable.withString(trackId)],
          readsFrom: {
            _database.tracks,
            _database.audioFiles,
            _database.artists,
            _database.trackGenres,
            _database.genres,
          },
        )
        .get();
    return rows.isEmpty ? null : _readTrack(rows.single);
  }

  Track _readTrack(QueryRow row) {
    final rawGenres = row.read<String?>('genre_names');
    return Track(
      id: row.read<String>('id'),
      title: row.read<String>('title'),
      artistName: row.read<String?>('artist_name') ?? '未知歌手',
      uri: row.read<String>('uri'),
      availability: row.read<String>('availability'),
      albumName: row.read<String?>('album_name'),
      durationMs: row.read<int?>('duration_ms'),
      artworkRef: row.read<String?>('artwork_ref'),
      genres: rawGenres == null || rawGenres.isEmpty
          ? const []
          : rawGenres.split(String.fromCharCode(31)),
    );
  }

  Future<int> countFiles() async {
    final count = _database.audioFiles.id.count();
    final row = await (_database.selectOnly(_database.audioFiles)..addColumns([count])).getSingle();
    return row.read(count) ?? 0;
  }

  Future<int> countSources() async {
    final count = _database.sources.id.count();
    final row = await (_database.selectOnly(_database.sources)..addColumns([count])).getSingle();
    return row.read(count) ?? 0;
  }

  Future<List<String>> rawGenreTags(String trackId) async {
    final rows =
        await (_database.select(_database.trackGenreTags)
              ..where((row) => row.trackId.equals(trackId))
              ..orderBy([(row) => OrderingTerm.asc(row.position)]))
            .get();
    return rows.map((row) => row.rawTagValue).toList();
  }

  Future<void> beginScan(String requestId, {int? totalCount}) {
    return _database
        .into(_database.scanJobs)
        .insertOnConflictUpdate(
          ScanJobsCompanion.insert(
            id: requestId,
            status: 'running',
            totalCount: Value(totalCount),
            startedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
  }

  Future<void> completeScan(String requestId, ScanProgress progress) {
    return (_database.update(_database.scanJobs)..where((row) => row.id.equals(requestId))).write(
      ScanJobsCompanion(
        status: Value(
          progress.isCancelled
              ? 'cancelled'
              : progress.failures.isEmpty
              ? 'completed'
              : 'partial',
        ),
        processedCount: Value(progress.processedCount),
        totalCount: Value(progress.totalCount),
        errorSummary: Value(
          jsonEncode(progress.failures.map((failure) => failure.toJson()).toList()),
        ),
        finishedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<ScanJob?> readScanJob(String requestId) {
    return (_database.select(
      _database.scanJobs,
    )..where((row) => row.id.equals(requestId))).getSingleOrNull();
  }
}
