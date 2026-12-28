import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/database/data_repair.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/preset_genres.dart';

/// Unknown artist sorts last, so real names come first (PAGES.md).
const String unknownArtistOrder =
    "ORDER BY CASE WHEN a.name = '未知歌手' THEN 1 ELSE 0 END, LOWER(a.name) ASC";

/// Shared album-name trim SQL expression (spaces, tabs, LF and CR), so album
/// grouping, album detail filters and unknown-album checks agree.
const String albumNameTrimExpr =
    "TRIM(IFNULL(t.album_name, ''), ' ' || char(9) || char(10) || char(13))";

class LibraryDao {
  LibraryDao(this._database);

  final AppDatabase _database;

  /// Source status value domain (sources.status / audio_files.availability).
  ///
  /// Two orthogonal dimensions share the single status column and must never
  /// be conflated:
  /// - Authorization states ([authorizationStatuses]): `revoked` (permission
  ///   withdrawn) and `removed` (user removed the source). Only an explicit
  ///   re-grant, re-add or a successful full reconcile clears them; a
  ///   single-file rescan never does. The matching file availability uses
  ///   the same word, so a removed source's files are `removed`, not
  ///   `revoked`.
  /// - Reconcile results ([reconcileStatuses]) for authorized sources,
  ///   always derived from file availability: `online` (every file
  ///   available), `partial` (some files offline, the rest playable) and
  ///   `offline` (no file available). One offline file therefore makes the
  ///   source `partial`, never unavailable as a whole.
  static const Set<String> authorizationStatuses = {'revoked', 'removed'};
  static const Set<String> reconcileStatuses = {'online', 'partial', 'offline'};

  /// Scanned artist ids must aggregate by singer name only. Legacy gateway
  /// forms embedded the per-file hash or the MediaStore artist id; rewrite
  /// those to the canonical name key even if an old payload reaches here.
  static String _canonicalScannedArtistId(AudioMetadata metadata) {
    final id = metadata.artistId;
    if (id.startsWith('media-store-artist:') ||
        (id.startsWith('metadata-artist:') && id != scannedArtistId(metadata.artistName))) {
      return scannedArtistId(metadata.artistName);
    }
    return id;
  }

  Future<void> upsertAudio(ScannedAudio audio) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final source = audio.source;
    final file = audio.file;
    final metadata = audio.metadata;
    final fileId = '${source.id}:${file.externalId}';
    final artistName = metadata.artistName.trim().isEmpty
        ? unknownArtistName
        : displayArtistName(metadata.artistName);
    final artistId = _canonicalScannedArtistId(
      AudioMetadata(title: metadata.title, artistName: artistName, artistId: metadata.artistId),
    );

    await _database.transaction(() async {
      // A single-file upsert must not wash the whole source status: an
      // existing source keeps its authorization/reconcile status (only a
      // full scan or explicit re-grant may clear revoked/removed, see
      // refreshSourceStatusAfterFullScan). New sources start online.
      final existingSource = await (_database.select(
        _database.sources,
      )..where((row) => row.id.equals(source.id))).getSingleOrNull();
      if (existingSource == null) {
        await _database
            .into(_database.sources)
            .insert(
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
      } else {
        await (_database.update(_database.sources)..where((row) => row.id.equals(source.id))).write(
          SourcesCompanion(
            type: Value(source.type.name),
            uri: Value(source.uri),
            displayName: Value(source.displayName),
            lastSeenAt: Value(now),
          ),
        );
      }
      // Locate the existing track for this file BEFORE overwriting the
      // file row: audio_files.id (via its track link) is the stable
      // locator, so an external tag edit that changes the content hash
      // updates identity_key on the same track instead of splitting it.
      // The hash remains only a de-duplication hint for a file seen for
      // the first time whose content already exists under another source.
      final existingFile = await (_database.select(
        _database.audioFiles,
      )..where((row) => row.id.equals(fileId))).getSingleOrNull();
      Future<TrackRow?> trackById(String? id) async => id == null
          ? null
          : (_database.select(
              _database.tracks,
            )..where((row) => row.id.equals(id))).getSingleOrNull();
      Future<TrackRow?> trackByIdentity(String identityKey) => (_database.select(
        _database.tracks,
      )..where((row) => row.identityKey.equals(identityKey))).getSingleOrNull();

      final byFileLink = await trackById(existingFile?.trackId);
      final byPrimaryFile = byFileLink == null
          ? await (_database.select(
              _database.tracks,
            )..where((row) => row.primaryFileId.equals(fileId))).getSingleOrNull()
          : null;
      final byOldIdentity = existingFile != null && existingFile.identityKey != file.identityKey
          ? await trackByIdentity(existingFile.identityKey)
          : null;
      final byIdentity = await trackByIdentity(file.identityKey);

      var existing = byFileLink ?? byPrimaryFile ?? byOldIdentity ?? byIdentity;
      // A split pair (old track holding the user references plus a fresh
      // duplicate created by the hash change) heals by merging the other
      // candidate into the located track.
      for (final candidate in [byFileLink, byPrimaryFile, byOldIdentity, byIdentity]) {
        if (existing != null && candidate != null && candidate.id != existing.id) {
          await mergeTrackInto(_database, existing.id, candidate.id);
        }
      }
      if (existing != null) existing = await trackById(existing.id);
      final trackId = existing?.id ?? await _newTrackId(fileId);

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
              // A brand-new track does not exist yet and tracks.primary_file_id
              // references this file, so link after inserting the track.
              trackId: Value(existing == null ? null : trackId),
            ),
          );
      if (existing?.artistSource != 'manual') {
        await _database
            .into(_database.artists)
            .insertOnConflictUpdate(
              ArtistsCompanion.insert(
                id: artistId,
                name: artistName,
                normalizedName: normalizeArtistName(artistName),
              ),
            );
      }
      if (existing == null) {
        await _database
            .into(_database.tracks)
            .insert(
              TracksCompanion.insert(
                // Independent stable id: derived from the first file that
                // introduced the track, never from the content hash, and
                // never changed afterwards.
                id: trackId,
                identityKey: file.identityKey,
                primaryFileId: fileId,
                title: metadata.title,
                artistId: Value(artistId),
                albumName: Value(metadata.albumName),
                durationMs: Value(metadata.durationMs),
                mimeType: Value(metadata.mimeType),
                container: Value(metadata.container),
                codec: Value(metadata.codec),
                artworkRef: Value(metadata.artworkRef),
                scannedTitle: Value(metadata.title),
                scannedArtistName: Value(artistName),
                scannedAlbumName: Value(metadata.albumName),
              ),
            );
      } else {
        final manualTitle = existing.titleSource == 'manual';
        final manualArtist = existing.artistSource == 'manual';
        final manualAlbum = existing.albumSource == 'manual';
        await (_database.update(_database.tracks)..where((row) => row.id.equals(trackId))).write(
          TracksCompanion(
            identityKey: Value(file.identityKey),
            primaryFileId: Value(fileId),
            title: Value(manualTitle ? existing.title : metadata.title),
            titleSource: Value(manualTitle ? 'manual' : 'embedded'),
            artistId: Value(manualArtist ? existing.artistId : artistId),
            artistSource: Value(manualArtist ? 'manual' : 'embedded'),
            albumName: Value(manualAlbum ? existing.albumName : metadata.albumName),
            albumSource: Value(manualAlbum ? 'manual' : 'embedded'),
            durationMs: Value(metadata.durationMs),
            mimeType: Value(metadata.mimeType),
            container: Value(metadata.container),
            codec: Value(metadata.codec),
            artworkRef: Value(metadata.artworkRef),
            scannedTitle: Value(metadata.title),
            scannedArtistName: Value(artistName),
            scannedAlbumName: Value(metadata.albumName),
            // Lyrics columns are intentionally untouched on rescan.
          ),
        );
      }

      await (_database.update(
        _database.audioFiles,
      )..where((row) => row.id.equals(fileId))).write(AudioFilesCompanion(trackId: Value(trackId)));

      await (_database.delete(_database.trackGenres)
            ..where((row) => row.trackId.equals(trackId))
            ..where((row) => row.origin.equals('tag')))
          .go();
      await (_database.delete(
        _database.trackGenreTags,
      )..where((row) => row.trackId.equals(trackId))).go();
      for (final (index, rawTag) in metadata.genres.indexed) {
        final normalized = rawTag.trim();
        if (normalized.isEmpty) continue;
        final presetId = matchPresetGenre(normalized);
        final genreId = presetId ?? tagGenreId(normalized);
        final displayName = presetId == null
            ? normalized
            : presetGenres
                      .where((preset) => preset.id == presetId)
                      .map((preset) => preset.name)
                      .firstOrNull ??
                  normalized;
        await _database
            .into(_database.genres)
            .insertOnConflictUpdate(GenresCompanion.insert(id: genreId, name: displayName));
        await _database
            .into(_database.trackGenres)
            .insertOnConflictUpdate(
              TrackGenresCompanion.insert(
                trackId: trackId,
                genreId: genreId,
                origin: 'tag',
                rawTagValue: rawTag,
              ),
            );
        await _database
            .into(_database.trackGenreTags)
            .insert(
              TrackGenreTagsCompanion.insert(
                trackId: trackId,
                genreId: genreId,
                rawTagValue: rawTag,
                position: index,
              ),
            );
      }
      await _updatePrimaryFileForTrack(trackId);
      // A returning file can lift a partial/offline source, but the result
      // is derived from every file of the source: other offline files keep
      // it partial instead of the single rescan washing it to online.
      if (existingSource != null &&
          (existingSource.status == 'partial' || existingSource.status == 'offline')) {
        await _refreshReconcileStatus(source.id);
      }
    });
  }

  /// Derives the reconcile status (online/partial/offline) from the file
  /// availabilities of an authorized source. Authorization states
  /// (revoked/removed) are left untouched by single-file rescans; this
  /// entry point is the explicit re-grant / re-add / full-reconcile path.
  /// Files still marked revoked/removed were not seen by the full scan
  /// and become offline.
  Future<void> refreshSourceStatusAfterFullScan(String sourceId) =>
      _database.transaction(() => _refreshReconcileStatus(sourceId, clearAuthorization: true));

  Future<void> _refreshReconcileStatus(String sourceId, {bool clearAuthorization = false}) async {
    final source = await (_database.select(
      _database.sources,
    )..where((row) => row.id.equals(sourceId))).getSingleOrNull();
    if (source == null) return;
    if (authorizationStatuses.contains(source.status) && !clearAuthorization) return;
    if (clearAuthorization) {
      final stale =
          await (_database.select(_database.audioFiles)
                ..where((row) => row.sourceId.equals(sourceId))
                ..where((row) => row.availability.isIn(authorizationStatuses.toList())))
              .get();
      for (final row in stale) {
        await (_database.update(_database.audioFiles)..where((item) => item.id.equals(row.id)))
            .write(const AudioFilesCompanion(availability: Value('offline')));
        await _updatePrimaryFile(row.identityKey);
      }
    }
    final files = await (_database.select(
      _database.audioFiles,
    )..where((row) => row.sourceId.equals(sourceId))).get();
    final available = files.where((row) => row.availability == 'available').length;
    final unavailable = files.length - available;
    final status = available == 0 && unavailable > 0
        ? 'offline'
        : unavailable > 0
        ? 'partial'
        : 'online';
    if (status != source.status) {
      await (_database.update(
        _database.sources,
      )..where((row) => row.id.equals(sourceId))).write(SourcesCompanion(status: Value(status)));
    }
  }

  Future<String> _newTrackId(String fileId) async {
    final base = stableTrackIdForFile(fileId);
    var candidate = base;
    var suffix = 2;
    while (await (_database.select(
          _database.tracks,
        )..where((row) => row.id.equals(candidate))).getSingleOrNull() !=
        null) {
      candidate = '$base-${suffix++}';
    }
    return candidate;
  }

  Future<void> _updatePrimaryFileForTrack(String trackId) async {
    final query = _database.select(_database.audioFiles).join([
      innerJoin(_database.sources, _database.sources.id.equalsExp(_database.audioFiles.sourceId)),
    ])..where(_database.audioFiles.trackId.equals(trackId));
    final rows = await query.get();
    if (rows.isEmpty) return;
    final candidates =
        rows.map((row) {
          final file = row.readTable(_database.audioFiles);
          final source = row.readTable(_database.sources);
          return (
            file: file,
            source: source,
            // Partial means some other file is offline; this file stays
            // playable and eligible as primary.
            available:
                file.availability == 'available' &&
                (source.status == 'online' || source.status == 'partial'),
          );
        }).toList()..sort((a, b) {
          if (a.available != b.available) return a.available ? -1 : 1;
          if (a.source.type != b.source.type) return a.source.type == 'mediaStore' ? -1 : 1;
          return a.file.id.compareTo(b.file.id);
        });
    await (_database.update(_database.tracks)..where((row) => row.id.equals(trackId))).write(
      TracksCompanion(primaryFileId: Value(candidates.first.file.id)),
    );
  }

  /// Legacy entry point keyed by content identity; resolves through the
  /// file->track link first so stale identities still find their track.
  Future<void> _updatePrimaryFile(String identityKey) async {
    final files = await (_database.select(
      _database.audioFiles,
    )..where((row) => row.identityKey.equals(identityKey))).get();
    final trackIds = files.map((file) => file.trackId).whereType<String>().toSet();
    if (trackIds.isEmpty) {
      final track = await (_database.select(
        _database.tracks,
      )..where((row) => row.identityKey.equals(identityKey))).getSingleOrNull();
      if (track != null) trackIds.add(track.id);
    }
    for (final trackId in trackIds) {
      await _updatePrimaryFileForTrack(trackId);
    }
  }

  /// Applies an explicit source-level transition. [status] must be in the
  /// documented domain: authorization states (revoked/removed) mark every
  /// file with the same word; `offline` marks reachable files offline;
  /// `online`/`partial` are reconcile results and are re-derived from file
  /// availability (clearing any authorization state) instead of being
  /// trusted blindly.
  Future<void> setSourceAvailability(String sourceId, String status) async {
    if (!authorizationStatuses.contains(status) && !reconcileStatuses.contains(status)) {
      throw ArgumentError.value(status, 'status', 'unknown source status');
    }
    await _database.transaction(() async {
      if (status == 'online' || status == 'partial') {
        await _refreshReconcileStatus(sourceId, clearAuthorization: true);
        return;
      }
      await (_database.update(
        _database.sources,
      )..where((row) => row.id.equals(sourceId))).write(SourcesCompanion(status: Value(status)));
      final fileUpdate = _database.update(_database.audioFiles)
        ..where((row) => row.sourceId.equals(sourceId));
      if (status == 'offline') {
        // Going offline must not erase per-file authorization marks.
        fileUpdate.where((row) => row.availability.isIn(const ['available', 'pending', 'offline']));
      }
      await fileUpdate.write(AudioFilesCompanion(availability: Value(status)));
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

  /// Effective genre membership: manual overrides win; a track without any
  /// override is classified from its mapped raw tags (docs/arch/DATA.md 2).
  /// `unclassified` is mutually exclusive with any explicit category: a
  /// legacy or restored row set holding both resolves to the explicit
  /// categories only, never to both.
  static const List<String> _cteParts = [
    'WITH effective_genres AS ('
        ' SELECT track_id, genre_id FROM genre_overrides go'
        " WHERE go.genre_id != '$unclassifiedGenreId' OR NOT EXISTS ("
        ' SELECT 1 FROM genre_overrides x WHERE x.track_id = go.track_id'
        " AND x.genre_id != '$unclassifiedGenreId')"
        ' UNION ALL'
        ' SELECT tg.track_id, tg.genre_id FROM track_genres tg'
        ' WHERE NOT EXISTS ('
        ' SELECT 1 FROM genre_overrides go WHERE go.track_id = tg.track_id))',
  ];

  static String get effectiveGenresCte => _cteParts.join(' ');

  /// Unclassified membership for track alias `t` (requires
  /// [effectiveGenresCte]): no effective preset category and no explicit
  /// manual category. Explicitly classified tracks never leak in, even if
  /// a legacy `unclassified` override row sits next to a preset override.
  static const String unclassifiedPredicate =
      '(NOT EXISTS (SELECT 1 FROM effective_genres eg JOIN genres pg'
      ' ON pg.id = eg.genre_id AND pg.is_preset = 1 WHERE eg.track_id = t.id)'
      ' AND NOT EXISTS (SELECT 1 FROM genre_overrides go WHERE go.track_id = t.id'
      " AND go.genre_id != '$unclassifiedGenreId'))";

  /// Deterministic keyset expression per sort, always ending with the stable
  /// track id, so paging never repeats or drops a row (docs/arch/DATA.md 5).
  static String sortExpression(TrackSort sort) => switch (sort) {
    TrackSort.title => "IFNULL(LOWER(t.title), '') || char(31) || t.id",
    TrackSort.artist =>
      "IFNULL(LOWER(a.name), '') || char(31) || LOWER(t.title) || char(31) || t.id",
    TrackSort.duration => [
      "CASE WHEN t.duration_ms IS NULL THEN '1' ELSE '0' END",
      "|| printf('%013d', IFNULL(t.duration_ms, 0)) || char(31) || t.id",
    ].join(' '),
    TrackSort.recentlyAdded => "printf('%013d', f.rowid) || char(31) || t.id",
  };

  Stream<List<Track>> watchTracks(TrackQuery query) {
    final sortExpr = sortExpression(query.sort);
    final newestFirst = query.sort == TrackSort.recentlyAdded;
    final where = <String>[];
    final variables = <Variable<Object>>[];
    final search = query.search.trim();
    if (search.isNotEmpty) {
      final pattern = Variable.withString(_likePattern(search));
      final escape = String.fromCharCode(92);
      final quote = String.fromCharCode(39);
      final escapeClause = quote + escape + quote;
      where.add(
        [
          '(',
          't.title LIKE ? ESCAPE$escapeClause',
          'OR a.name LIKE ? ESCAPE$escapeClause',
          'OR EXISTS (SELECT 1 FROM effective_genres eg2 JOIN genres g2'
              ' ON g2.id = eg2.genre_id WHERE eg2.track_id = t.id'
              ' AND g2.name LIKE ? ESCAPE$escapeClause',
          '))',
        ].join(' '),
      );
      variables.addAll([pattern, pattern, pattern]);
    }
    final artistId = query.artistId;
    if (artistId != null) {
      where.add('t.artist_id = ?');
      variables.add(Variable.withString(artistId));
    }
    if (query.genreIds.isNotEmpty) {
      final placeholders = List.filled(query.genreIds.length, '?').join(', ');
      where.add(
        'EXISTS (SELECT 1 FROM effective_genres eg WHERE eg.track_id = t.id'
        ' AND eg.genre_id IN ($placeholders))',
      );
      variables.addAll(query.genreIds.map(Variable.withString));
    }
    if (query.unclassifiedOnly) {
      where.add(unclassifiedPredicate);
    }
    if (query.favoritesOnly) {
      where.add('EXISTS (SELECT 1 FROM favorites fav WHERE fav.track_id = t.id)');
    }
    final tagGenreRawTag = query.tagGenreRawTag;
    if (tagGenreRawTag != null) {
      where.add(
        'EXISTS (SELECT 1 FROM track_genre_tags tgt WHERE tgt.track_id = t.id'
        ' AND TRIM(tgt.raw_tag_value) = ?)',
      );
      variables.add(Variable.withString(tagGenreRawTag));
    }
    if (query.untaggedOnly) {
      where.add(
        "NOT EXISTS (SELECT 1 FROM track_genre_tags tgt WHERE tgt.track_id = t.id"
        " AND TRIM(tgt.raw_tag_value) != '')",
      );
    }
    final albumName = query.albumName;
    if (albumName != null) {
      where.add('$albumNameTrimExpr = ?');
      variables.add(Variable.withString(albumName));
    }
    if (query.unknownAlbumOnly) {
      where.add("$albumNameTrimExpr = ''");
    }
    final after = query.after;
    if (after != null) {
      where.add(sortExpr + (newestFirst ? ' < ?' : ' > ?'));
      variables.add(Variable.withString(after.sortKey));
    }
    final sql = [
      effectiveGenresCte,
      'SELECT t.id, t.title, t.album_name, t.duration_ms, t.artwork_ref,',
      ' f.uri, f.availability, a.name AS artist_name,',
      ' $sortExpr AS sort_key',
      'FROM tracks t',
      'JOIN audio_files f ON f.id = t.primary_file_id',
      'LEFT JOIN artists a ON a.id = t.artist_id',
      if (where.isNotEmpty) 'WHERE ${where.join(' AND ')}',
      'ORDER BY sort_key ${newestFirst ? 'DESC' : 'ASC'}',
      'LIMIT ?',
    ].join(' ');
    variables.add(Variable.withInt(query.limit));
    return _database
        .customSelect(
          sql,
          variables: variables,
          readsFrom: {
            _database.tracks,
            _database.audioFiles,
            _database.artists,
            _database.trackGenres,
            _database.genreOverrides,
            _database.genres,
            _database.favorites,
            _database.trackGenreTags,
          },
        )
        .watch()
        .asyncMap((rows) async {
          if (rows.isEmpty) return const <Track>[];
          final names = await _genreNamesByTrack(
            rows.map((row) => row.read<String>('id')).toList(),
          );
          return [
            for (final row in rows) _readTrack(row, names[row.read<String>('id')] ?? const []),
          ];
        });
  }

  Future<Map<String, List<String>>> _genreNamesByTrack(List<String> trackIds) async {
    final placeholders = List.filled(trackIds.length, '?').join(', ');
    final sql = [
      effectiveGenresCte,
      'SELECT eg.track_id, g.name FROM effective_genres eg',
      'JOIN genres g ON g.id = eg.genre_id',
      'WHERE eg.track_id IN ($placeholders)',
      'ORDER BY eg.track_id, g.is_preset DESC, g.sort_order ASC, g.name ASC',
    ].join(' ');
    final rows = await _database
        .customSelect(
          sql,
          variables: trackIds.map(Variable.withString).toList(),
          readsFrom: {_database.genres, _database.trackGenres, _database.genreOverrides},
        )
        .get();
    final result = <String, List<String>>{};
    for (final row in rows) {
      final trackId = row.read<String>('track_id');
      final name = row.read<String>('name');
      final values = result.putIfAbsent(trackId, () => <String>[]);
      if (!values.contains(name)) values.add(name);
    }
    return result;
  }

  /// Escapes LIKE wildcards so a query containing percent, underscore or the
  /// escape character itself matches literally.
  static String _likePattern(String raw) {
    final buffer = StringBuffer('%');
    for (final unit in raw.codeUnits) {
      if (unit == 37 || unit == 95 || unit == 92) buffer.writeCharCode(92);
      buffer.writeCharCode(unit);
    }
    return '$buffer%';
  }

  Future<List<Track>> loadTracks(TrackQuery query) => watchTracks(query).first;

  Future<Track?> findTrackById(String trackId) async {
    final sql = [
      effectiveGenresCte,
      'SELECT t.id, t.title, t.album_name, t.duration_ms, t.artwork_ref,',
      ' f.uri, f.availability, a.name AS artist_name,',
      ' ${sortExpression(TrackSort.title)} AS sort_key',
      'FROM tracks t',
      'JOIN audio_files f ON f.id = t.primary_file_id',
      'LEFT JOIN artists a ON a.id = t.artist_id',
      'WHERE t.id = ?',
    ].join(' ');
    final rows = await _database
        .customSelect(
          sql,
          variables: [Variable.withString(trackId)],
          readsFrom: {
            _database.tracks,
            _database.audioFiles,
            _database.artists,
            _database.trackGenres,
            _database.genreOverrides,
            _database.genres,
          },
        )
        .get();
    if (rows.isEmpty) return null;
    final names = await _genreNamesByTrack([trackId]);
    return _readTrack(rows.single, names[trackId] ?? const []);
  }

  Track _readTrack(QueryRow row, List<String> genres) {
    return Track(
      id: row.read<String>('id'),
      title: row.read<String>('title'),
      artistName: row.read<String?>('artist_name') ?? '未知歌手',
      uri: row.read<String>('uri'),
      availability: row.read<String>('availability'),
      albumName: row.read<String?>('album_name'),
      durationMs: row.read<int?>('duration_ms'),
      artworkRef: row.read<String?>('artwork_ref'),
      genres: genres,
      sortKey: row.read<String?>('sort_key') ?? '',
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

  // ---------------------------------------------------------------------
  // Task 5: browsing, categories, manual classification and sources.
  // ---------------------------------------------------------------------

  Stream<List<ArtistSummary>> watchArtists({String search = ''}) {
    final where = <String>[];
    final variables = <Variable<Object>>[];
    if (search.trim().isNotEmpty) {
      final escapeClause = "ESCAPE '${String.fromCharCode(92)}'";
      where.add('LOWER(a.name) LIKE ? $escapeClause');
      variables.add(Variable.withString(_likePattern(search.trim().toLowerCase())));
    }
    final sql = [
      'SELECT a.id, a.name, COUNT(DISTINCT t.id) AS track_count,',
      '(SELECT t2.artwork_ref FROM tracks t2 WHERE t2.artist_id = a.id',
      " AND t2.artwork_ref IS NOT NULL AND t2.artwork_ref != ''",
      ' ORDER BY LOWER(t2.title) ASC, t2.id ASC LIMIT 1) AS artwork_ref FROM artists a',
      'INNER JOIN tracks t ON t.artist_id = a.id',
      if (where.isNotEmpty) 'WHERE ${where.join(' AND ')}',
      'GROUP BY a.id',
      unknownArtistOrder,
    ].join(' ');
    return _database
        .customSelect(sql, variables: variables, readsFrom: {_database.artists, _database.tracks})
        .watch()
        .map(
          (rows) => rows
              .map(
                (row) => ArtistSummary(
                  id: row.read<String>('id'),
                  name: row.read<String>('name'),
                  trackCount: row.read<int>('track_count'),
                  artworkRef: row.read<String?>('artwork_ref'),
                ),
              )
              .toList(),
        );
  }

  /// Raw-tag genres (PAGE-TAG-GENRES): grouped by the trimmed original tag text
  /// from track_genre_tags (independent of mapped preset categories and manual
  /// overrides), multi-tag tracks counted once in each bucket, untagged last.
  Stream<List<TagGenreSummary>> watchTagGenres() {
    const sql = [
      'SELECT name, track_id, title, artwork_ref, is_untagged FROM (',
      ' SELECT TRIM(tgt.raw_tag_value) AS name, t.id AS track_id, t.title AS title,',
      ' t.artwork_ref AS artwork_ref, 0 AS is_untagged',
      ' FROM track_genre_tags tgt JOIN tracks t ON t.id = tgt.track_id',
      " WHERE TRIM(tgt.raw_tag_value) != ''",
      ' UNION ALL',
      " SELECT '' AS name, t.id AS track_id, t.title AS title, t.artwork_ref AS artwork_ref,",
      ' 1 AS is_untagged FROM tracks t',
      ' WHERE NOT EXISTS (SELECT 1 FROM track_genre_tags x WHERE x.track_id = t.id',
      " AND TRIM(x.raw_tag_value) != '')",
      ') ORDER BY is_untagged ASC, LOWER(name) ASC, name ASC, LOWER(title) ASC, track_id ASC',
    ];
    return _database
        .customSelect(sql.join(' '), readsFrom: {_database.trackGenreTags, _database.tracks})
        .watch()
        .map((rows) {
          final byId = <String, _TagGenreAccumulator>{};
          for (final row in rows) {
            final isUntagged = row.read<int>('is_untagged') == 1;
            final tagText = row.read<String>('name');
            final id = isUntagged ? untaggedGenreId : 'raw:$tagText';
            final acc = byId.putIfAbsent(
              id,
              () => _TagGenreAccumulator(
                id: id,
                name: isUntagged ? '' : tagText,
                rawTag: isUntagged ? null : tagText,
              ),
            );
            acc.addTrack(
              row.read<String>('track_id'),
              row.read<String>('title'),
              row.read<String?>('artwork_ref'),
            );
          }
          final summaries = byId.values.map((acc) => acc.build()).toList();
          summaries.sort((a, b) {
            final untaggedOrder = (a.isUntagged ? 1 : 0).compareTo(b.isUntagged ? 1 : 0);
            if (untaggedOrder != 0) return untaggedOrder;
            final lowerNameOrder = a.name.toLowerCase().compareTo(b.name.toLowerCase());
            if (lowerNameOrder != 0) return lowerNameOrder;
            return a.name.compareTo(b.name);
          });
          return summaries;
        });
  }

  /// Albums (PAGE-ALBUMS): grouped by trimmed album name, name order with
  /// the unknown album last.
  Stream<List<AlbumSummary>> watchAlbums() {
    final sql = [
      'SELECT $albumNameTrimExpr AS album_name, t.id AS track_id,',
      ' t.title AS title, t.artwork_ref AS artwork_ref, a.name AS artist_name',
      'FROM tracks t LEFT JOIN artists a ON a.id = t.artist_id',
      "ORDER BY CASE WHEN $albumNameTrimExpr = '' THEN 1 ELSE 0 END,",
      ' LOWER(album_name) ASC, LOWER(t.title) ASC, t.id ASC',
    ];
    return _database
        .customSelect(sql.join(' '), readsFrom: {_database.tracks, _database.artists})
        .watch()
        .map((rows) {
          final byName = <String, _AlbumAccumulator>{};
          for (final row in rows) {
            final name = row.read<String>('album_name');
            final acc = byName.putIfAbsent(name, () => _AlbumAccumulator(name: name));
            acc.addTrack(
              row.read<String>('track_id'),
              row.read<String?>('artist_name'),
              row.read<String?>('artwork_ref'),
            );
          }
          return byName.values.map((acc) => acc.build()).toList();
        });
  }

  /// Preset categories plus the unclassified view, each with its distinct
  /// track count (PAGES.md 4: a track in three categories counts once in each).
  Stream<List<GenreSummary>> watchBrowseGenres() {
    // Batch C predicate: explicitly classified tracks never leak into the
    // unclassified view, even with legacy mixed override rows.
    const unclassifiedMatch = unclassifiedPredicate;
    final presetRows = [
      'SELECT g.id AS genre_id, g.name AS genre_name, g.is_preset, g.sort_order,',
      't.id AS track_id, t.title AS title, t.artwork_ref AS artwork_ref',
      'FROM genres g LEFT JOIN effective_genres eg ON eg.genre_id = g.id',
      'LEFT JOIN tracks t ON t.id = eg.track_id WHERE g.is_preset = 1',
    ].join(' ');
    final unclassifiedRows = [
      'SELECT g.id AS genre_id, g.name AS genre_name, g.is_preset, g.sort_order,',
      't.id AS track_id, t.title AS title, t.artwork_ref AS artwork_ref',
      'FROM genres g LEFT JOIN tracks t ON ($unclassifiedMatch)',
      "WHERE g.id = '$unclassifiedGenreId'",
    ].join(' ');
    final sql = [
      effectiveGenresCte,
      'SELECT * FROM (',
      presetRows,
      'UNION ALL',
      unclassifiedRows,
      ') ORDER BY is_preset DESC, sort_order ASC, LOWER(genre_name) ASC,',
      'LOWER(title) ASC, track_id ASC',
    ].join(' ');
    return _database
        .customSelect(
          sql,
          readsFrom: {
            _database.genres,
            _database.tracks,
            _database.trackGenres,
            _database.genreOverrides,
          },
        )
        .watch()
        .map((rows) {
          final order = <String>[];
          final byId = <String, _GenreAccumulator>{};
          for (final row in rows) {
            final id = row.read<String>('genre_id');
            final acc = byId.putIfAbsent(id, () {
              order.add(id);
              return _GenreAccumulator(
                id: id,
                name: row.read<String>('genre_name'),
                isPreset: row.read<int>('is_preset') == 1,
              );
            });
            final trackId = row.read<String?>('track_id');
            if (trackId != null) {
              acc.addTrack(trackId, row.read<String>('title'), row.read<String?>('artwork_ref'));
            }
          }
          return [for (final id in order) byId[id]!.build()];
        });
  }

  Future<Set<String>> effectiveGenreIds(String trackId) async {
    final manual = await (_database.select(
      _database.genreOverrides,
    )..where((row) => row.trackId.equals(trackId))).get();
    if (manual.isNotEmpty) {
      final ids = manual.map((row) => row.genreId).toSet();
      // unclassified is mutually exclusive with explicit categories.
      if (ids.length > 1) ids.remove(unclassifiedGenreId);
      return ids;
    }
    final tags = await (_database.select(
      _database.trackGenres,
    )..where((row) => row.trackId.equals(trackId))).get();
    return tags.map((row) => row.genreId).toSet();
  }

  /// Writes the manual category selection for one track.
  ///
  /// Confirming the automatic result persists it as manual overrides, so a
  /// later tag change or rescan cannot silently reclassify a track the user
  /// already approved; only re-saving the identical manual selection (or
  /// clearing when nothing is stored) performs no write. Clearing every
  /// override returns the track to automatic classification; choosing the
  /// unclassified category is an explicit manual state and survives a
  /// rescan. `unclassified` is mutually exclusive with preset categories:
  /// a selection holding both keeps the explicit categories only.
  Future<GenreEditResult> saveGenreOverrides(
    String trackId,
    Set<String> desiredGenreIds, {
    DateTime? now,
  }) {
    return _database.transaction(() async {
      final existing = await (_database.select(
        _database.genreOverrides,
      )..where((row) => row.trackId.equals(trackId))).get();
      final current = existing.map((row) => row.genreId).toSet();
      final desired = desiredGenreIds.where(editableManualGenreIds.contains).toSet();
      if (desired.length > 1) desired.remove(unclassifiedGenreId);
      if (desired.length == current.length && desired.containsAll(current)) {
        return GenreEditResult(
          trackId: trackId,
          changed: false,
          genreIds: (await effectiveGenreIds(trackId)).toList(),
        );
      }
      final timestamp = (now ?? DateTime.now()).millisecondsSinceEpoch;
      final toDelete = current.difference(desired);
      for (final genreId in toDelete) {
        await (_database.delete(_database.genreOverrides)
              ..where((row) => row.trackId.equals(trackId))
              ..where((row) => row.genreId.equals(genreId)))
            .go();
      }
      final toInsert = desired.difference(current);
      for (final genreId in toInsert) {
        await _ensureGenreRow(genreId);
        await _database
            .into(_database.genreOverrides)
            .insertOnConflictUpdate(
              GenreOverridesCompanion.insert(
                trackId: trackId,
                genreId: genreId,
                createdAt: timestamp,
              ),
            );
      }
      return GenreEditResult(
        trackId: trackId,
        changed: true,
        genreIds: (await effectiveGenreIds(trackId)).toList(),
      );
    });
  }

  Future<void> _ensureGenreRow(String genreId) async {
    if (genreId == unclassifiedGenreId) return;
    final existing = await (_database.select(
      _database.genres,
    )..where((row) => row.id.equals(genreId))).getSingleOrNull();
    if (existing != null) return;
    final preset = presetGenres.where((item) => item.id == genreId).firstOrNull;
    await _database
        .into(_database.genres)
        .insertOnConflictUpdate(
          GenresCompanion.insert(
            id: genreId,
            name: preset?.name ?? genreId,
            isPreset: Value(preset != null),
            sortOrder: Value(preset?.sortOrder ?? 500),
          ),
        );
  }

  Future<TrackDetail?> findTrackDetail(String trackId) async {
    final sql = [
      'SELECT t.id, t.title, t.album_name, t.duration_ms, t.artwork_ref,',
      ' t.mime_type, t.container, t.codec, t.title_source, t.artist_source,',
      ' t.album_source, t.scanned_title, t.scanned_artist_name,',
      ' t.scanned_album_name,',
      ' t.lyrics_text, t.lyrics_source, t.lyrics_file_name,',
      ' a.name AS artist_name, f.uri, f.relative_path, f.availability,',
      ' s.id AS source_id, s.display_name, s.type AS source_type,',
      ' s.status AS source_status',
      'FROM tracks t',
      'JOIN audio_files f ON f.id = t.primary_file_id',
      'JOIN sources s ON s.id = f.source_id',
      'LEFT JOIN artists a ON a.id = t.artist_id',
      'WHERE t.id = ?',
    ].join(' ');
    final rows = await _database
        .customSelect(
          sql,
          variables: [Variable.withString(trackId)],
          readsFrom: {_database.tracks, _database.audioFiles, _database.sources, _database.artists},
        )
        .get();
    if (rows.isEmpty) return null;
    final row = rows.single;
    final genreRows = await _database
        .customSelect(
          [
            effectiveGenresCte,
            'SELECT eg.genre_id, g.name, g.is_preset, g.sort_order',
            'FROM effective_genres eg JOIN genres g ON g.id = eg.genre_id',
            'WHERE eg.track_id = ?',
            'ORDER BY g.is_preset DESC, g.sort_order ASC, LOWER(g.name) ASC',
          ].join(' '),
          variables: [Variable.withString(trackId)],
        )
        .get();
    final overrideRows = await (_database.select(
      _database.genreOverrides,
    )..where((item) => item.trackId.equals(trackId))).get();
    return TrackDetail(
      trackId: row.read<String>('id'),
      title: row.read<String>('title'),
      artistName: row.read<String?>('artist_name') ?? '',
      availability: row.read<String>('availability'),
      rawGenreTags: await rawGenreTags(trackId),
      effectiveGenreIds: genreRows.map((item) => item.read<String>('genre_id')).toList(),
      effectiveGenreNames: genreRows.map((item) => item.read<String>('name')).toList(),
      hasManualOverride: overrideRows.isNotEmpty,
      manualGenreIds: overrideRows.map((row) => row.genreId).toList(),
      sourceName: row.read<String>('display_name'),
      sourceType: row.read<String>('source_type'),
      sourceStatus: row.read<String>('source_status'),
      relativePath: row.read<String>('relative_path'),
      albumName: row.read<String?>('album_name'),
      durationMs: row.read<int?>('duration_ms'),
      mimeType: row.read<String?>('mime_type'),
      container: row.read<String?>('container'),
      codec: row.read<String?>('codec'),
      artworkRef: row.read<String?>('artwork_ref'),
      lyricsText: row.read<String?>('lyrics_text'),
      lyricsSource: row.read<String?>('lyrics_source'),
      lyricsFileName: row.read<String?>('lyrics_file_name'),
      titleSource: row.read<String>('title_source'),
      artistSource: row.read<String>('artist_source'),
      albumSource: row.read<String>('album_source'),
      tagTitle: row.read<String?>('scanned_title'),
      tagArtistName: row.read<String?>('scanned_artist_name'),
      tagAlbumName: row.read<String?>('scanned_album_name'),
    );
  }

  Stream<Track?> watchTrackById(String trackId) {
    final sql = [
      effectiveGenresCte,
      'SELECT t.id, t.title, t.album_name, t.duration_ms, t.artwork_ref,',
      ' f.uri, f.availability, a.name AS artist_name,',
      ' ${sortExpression(TrackSort.title)} AS sort_key',
      'FROM tracks t',
      'JOIN audio_files f ON f.id = t.primary_file_id',
      'LEFT JOIN artists a ON a.id = t.artist_id',
      'WHERE t.id = ?',
    ].join(' ');
    return _database
        .customSelect(
          sql,
          variables: [Variable.withString(trackId)],
          readsFrom: {
            _database.tracks,
            _database.audioFiles,
            _database.artists,
            _database.trackGenres,
            _database.genreOverrides,
            _database.genres,
          },
        )
        .watch()
        .asyncMap((rows) async {
          if (rows.isEmpty) return null;
          final names = await _genreNamesByTrack([trackId]);
          return _readTrack(rows.single, names[trackId] ?? const []);
        });
  }

  Stream<List<SourceSnapshot>> watchSources() {
    final sql = [
      'SELECT s.id, s.type, s.uri, s.display_name, s.status, s.granted_at, s.last_seen_at,',
      ' (SELECT COUNT(DISTINCT t.id) FROM tracks t',
      '  JOIN audio_files f ON f.id = t.primary_file_id',
      '  WHERE f.source_id = s.id) AS track_count',
      'FROM sources s',
      "ORDER BY CASE WHEN s.type = 'mediaStore' THEN 0 ELSE 1 END, s.display_name ASC",
    ].join(' ');
    return _database
        .customSelect(sql, readsFrom: {_database.sources, _database.audioFiles, _database.tracks})
        .watch()
        .map(
          (rows) => rows
              .map(
                (row) => SourceSnapshot(
                  id: row.read<String>('id'),
                  type: row.read<String>('type'),
                  uri: row.read<String>('uri'),
                  displayName: row.read<String>('display_name'),
                  status: row.read<String>('status'),
                  trackCount: row.read<int>('track_count'),
                  grantedAt: _readTime(row.read<int?>('granted_at')),
                  lastSeenAt: _readTime(row.read<int?>('last_seen_at')),
                ),
              )
              .toList(),
        );
  }

  static DateTime? _readTime(int? value) =>
      value == null ? null : DateTime.fromMillisecondsSinceEpoch(value);

  /// Marks the files that a completed scan did not report as offline, leaving
  /// tracks, favorites, playlists and history references intact (DATA.md 3.4).
  Future<List<String>> markUnseenFilesOffline(
    String sourceId,
    Set<String> seenFileIds, {
    bool Function()? isCancelled,
  }) async {
    final changed = <String>[];
    await _database.transaction(() async {
      if (isCancelled?.call() == true) throw StateError('scan_cancelled');
      final rows =
          await (_database.select(_database.audioFiles)
                ..where((row) => row.sourceId.equals(sourceId))
                ..where((row) => row.availability.equals('available')))
              .get();
      for (final row in rows) {
        if (seenFileIds.contains(row.id)) continue;
        if (isCancelled?.call() == true) throw StateError('scan_cancelled');
        await (_database.update(_database.audioFiles)..where((item) => item.id.equals(row.id)))
            .write(const AudioFilesCompanion(availability: Value('offline')));
        changed.add(row.id);
        await _updatePrimaryFile(row.identityKey);
      }
      if (isCancelled?.call() == true) throw StateError('scan_cancelled');
      // Derived, not assumed: some files left playable means partial,
      // none left means offline, and an authorization state is preserved.
      await _refreshReconcileStatus(sourceId);
    });
    return changed;
  }

  Future<void> restoreFilesAvailable(Iterable<String> fileIds) async {
    final ids = fileIds.toList(growable: false);
    if (ids.isEmpty) return;
    await _database.transaction(() async {
      final rows = await (_database.select(
        _database.audioFiles,
      )..where((row) => row.id.isIn(ids))).get();
      for (final row in rows) {
        await (_database.update(_database.audioFiles)..where((item) => item.id.equals(row.id)))
            .write(const AudioFilesCompanion(availability: Value('available')));
        await _updatePrimaryFile(row.identityKey);
      }
      // Restoring some files must not wash the source to online while
      // other files are still offline, nor clear an authorization state.
      for (final sourceId in rows.map((row) => row.sourceId).toSet()) {
        await _refreshReconcileStatus(sourceId);
      }
    });
  }

  /// Removing a source never deletes audio or user references; the references
  /// stay and are shown as unavailable until the source is added again.
  /// Source and files share the `removed` word (never `revoked`, which is
  /// reserved for withdrawn permission).
  Future<void> removeSource(String sourceId) async {
    await _database.transaction(() async {
      await (_database.update(_database.sources)..where((row) => row.id.equals(sourceId))).write(
        const SourcesCompanion(status: Value('removed')),
      );
      await (_database.update(_database.audioFiles)..where((row) => row.sourceId.equals(sourceId)))
          .write(const AudioFilesCompanion(availability: Value('removed')));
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

  Future<List<ScanFailure>> latestScanFailures() async {
    final job =
        await (_database.select(_database.scanJobs)
              ..orderBy([(row) => OrderingTerm.desc(row.startedAt)])
              ..limit(1))
            .getSingleOrNull();
    final summary = job?.errorSummary;
    if (job == null || summary == null || summary.isEmpty) return const [];
    final decoded = jsonDecode(summary);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<Object?, Object?>>()
        .map(
          (entry) => ScanFailure(
            uri: entry['uri'] as String? ?? '',
            reason: entry['reason'] as String? ?? '',
          ),
        )
        .toList();
  }

  /// Marks every file of a source as pending so a finished scan can tell which
  /// ones the platform no longer reports.
  Future<int> markSourceFilesPending(String sourceId) async {
    return (_database.update(_database.audioFiles)
          ..where((row) => row.sourceId.equals(sourceId))
          ..where((row) => row.availability.equals('available')))
        .write(const AudioFilesCompanion(availability: Value('pending')));
  }

  /// Files still pending after a scan disappeared from the source: they become
  /// offline, and their tracks keep existing with their user data attached.
  Future<List<String>> finalizePendingFiles(
    String sourceId, {
    Set<String> exceptFileIds = const {},
  }) async {
    final pending =
        await (_database.select(_database.audioFiles)
              ..where((row) => row.sourceId.equals(sourceId))
              ..where((row) => row.availability.equals('pending'))
              ..where((row) => row.id.isNotIn(exceptFileIds)))
            .get();
    await _database.transaction(() async {
      for (final row in pending) {
        await (_database.update(_database.audioFiles)..where((item) => item.id.equals(row.id)))
            .write(const AudioFilesCompanion(availability: Value('offline')));
        await _updatePrimaryFile(row.identityKey);
      }
      // The reconcile result is derived even when nothing disappeared, so
      // a recovered source does not stay partial/offline forever.
      await _refreshReconcileStatus(sourceId);
    });
    return pending.map((row) => row.identityKey).toList();
  }

  /// Restores availability after a failed or cancelled snapshot. Files that
  /// were already offline/revoked were never marked pending and stay unchanged.
  Future<void> restorePendingFiles(String sourceId) async {
    final pending =
        await (_database.select(_database.audioFiles)
              ..where((row) => row.sourceId.equals(sourceId))
              ..where((row) => row.availability.equals('pending')))
            .get();
    await _database.transaction(() async {
      for (final row in pending) {
        await (_database.update(_database.audioFiles)..where((item) => item.id.equals(row.id)))
            .write(const AudioFilesCompanion(availability: Value('available')));
        await _updatePrimaryFile(row.identityKey);
      }
      await _refreshReconcileStatus(sourceId);
    });
  }
}

class _TagGenreAccumulator {
  _TagGenreAccumulator({required this.id, required this.name, this.rawTag});

  final String id;
  final String name;
  final String? rawTag;
  final Set<String> _trackIds = {};
  final List<String> _titles = [];
  final List<String?> _artworkRefs = [];

  void addTrack(String trackId, String title, String? artworkRef) {
    if (!_trackIds.add(trackId)) return;
    if (_artworkRefs.length < 4) _artworkRefs.add(artworkRef);
    if (_titles.length < 2 && !_titles.contains(title)) _titles.add(title);
  }

  TagGenreSummary build() => TagGenreSummary(
    id: id,
    name: name,
    rawTag: rawTag,
    trackCount: _trackIds.length,
    representativeTitles: List<String>.unmodifiable(_titles),
    artworkRefs: List<String?>.unmodifiable(_artworkRefs),
  );
}

class _AlbumAccumulator {
  _AlbumAccumulator({required this.name});

  final String name;
  final Set<String> _trackIds = {};
  final List<String> _artistNames = [];
  String? _artworkRef;

  void addTrack(String trackId, String? artistName, String? artworkRef) {
    if (!_trackIds.add(trackId)) return;
    final artist = artistName?.trim();
    if (artist != null && artist.isNotEmpty && !_artistNames.contains(artist)) {
      _artistNames.add(artist);
    }
    _artworkRef ??= artworkRef;
  }

  AlbumSummary build() => AlbumSummary(
    name: name.isEmpty ? null : name,
    trackCount: _trackIds.length,
    artistNames: List.unmodifiable(_artistNames),
    artworkRef: _artworkRef,
  );
}

class _GenreAccumulator {
  _GenreAccumulator({required this.id, required this.name, required this.isPreset});

  final String id;
  final String name;
  final bool isPreset;
  final Set<String> _trackIds = {};
  final List<String> _titles = [];
  final List<String?> _artworkRefs = [];

  void addTrack(String trackId, String title, String? artworkRef) {
    if (!_trackIds.add(trackId)) return;
    if (_artworkRefs.length < 4) _artworkRefs.add(artworkRef);
    if (_titles.length < 2 && !_titles.contains(title)) _titles.add(title);
  }

  GenreSummary build() => GenreSummary(
    id: id,
    name: name,
    trackCount: _trackIds.length,
    isPreset: isPreset,
    representativeTitles: List<String>.unmodifiable(_titles),
    artworkRefs: List<String?>.unmodifiable(_artworkRefs),
  );
}
