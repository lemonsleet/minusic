import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/database/data_repair.dart';
import 'package:minusic/features/library/data/library_models.dart';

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
      // The hash is only a weak hint for a file seen for the first time:
      // it may re-adopt a track whose copy vanished, but it never merges
      // two copies that both still exist.
      final existingFile = await (_database.select(
        _database.audioFiles,
      )..where((row) => row.id.equals(fileId))).getSingleOrNull();
      Future<TrackRow?> trackById(String? id) async => id == null
          ? null
          : (_database.select(
              _database.tracks,
            )..where((row) => row.id.equals(id))).getSingleOrNull();
      Future<List<TrackRow>> tracksByIdentity(String identityKey) =>
          (_database.select(_database.tracks)
                ..where((row) => row.identityKey.equals(identityKey))
                ..orderBy([(row) => OrderingTerm.asc(row.id)]))
              .get();

      Future<bool> hasUsablePrimary(TrackRow track) async {
        if (track.primaryFileId == fileId) return true;
        final primary = await (_database.select(
          _database.audioFiles,
        )..where((row) => row.id.equals(track.primaryFileId))).getSingleOrNull();
        return primary != null && primary.availability == 'available';
      }

      final byFileLink = await trackById(existingFile?.trackId);
      // Every track claiming this file as primary is a split pair for the
      // same file (legacy link-null rows included); collecting all of
      // them avoids a getSingleOrNull crash when two exist.
      final byPrimaryFile =
          await (_database.select(_database.tracks)
                ..where((row) => row.primaryFileId.equals(fileId))
                ..orderBy([(row) => OrderingTerm.asc(row.id)]))
              .get();

      // Deterministic survivor choice (A4), never storage order: the
      // track the file link points at first, then the one carrying the
      // most user references / manual edits, then the smallest id.
      final splitPair = await _orderCandidates(
        [byFileLink, ...byPrimaryFile].whereType<TrackRow>(),
        fileLinkTrackId: byFileLink?.id,
      );
      var existing = splitPair.firstOrNull;
      if (existing == null) {
        // Content identity is only a weak hint. Adopt an identity match
        // solely when it has no other usable primary file (its copy is
        // gone/offline, so this file is that track returning). A match
        // with a distinct available primary is a second copy of the same
        // content: it keeps its own track and references, and this file
        // gets a fresh track instead of hijacking the other copy.
        // Among adoptable matches the same deterministic order applies
        // (references/manual first, then id), so a returning file does
        // not adopt a different track depending on row order.
        final identityCandidates = <TrackRow>[
          if (existingFile != null && existingFile.identityKey != file.identityKey)
            ...await tracksByIdentity(existingFile.identityKey),
          ...await tracksByIdentity(file.identityKey),
        ];
        final adoptable = <TrackRow>[];
        for (final candidate in identityCandidates) {
          if (!await hasUsablePrimary(candidate)) adoptable.add(candidate);
        }
        existing = (await _orderCandidates(adoptable)).firstOrNull;
      }
      // Heal split pairs for this same file only: the file link and every
      // primary-file claimant merge into the located track. Identity
      // matches with their own usable primary are never merged here.
      if (existing != null) {
        for (final candidate in [byFileLink, ...byPrimaryFile]) {
          if (candidate != null && candidate.id != existing.id) {
            await mergeTrackInto(_database, existing.id, candidate.id);
          }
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
            // An app-private manual cover takes precedence over scanned artwork.
            artworkRef: existing.artworkRef?.contains('/track-covers/') == true
                ? const Value.absent()
                : Value(metadata.artworkRef),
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

  /// Orders survivor/adoption candidates deterministically (A4): the
  /// file-link target first, then more user references and manual
  /// edits, then ascending id. Duplicates by id collapse to one entry.
  /// The reference weighting mirrors the migration survivor pick in
  /// data_repair.dart (genre tables no longer exist at v10).
  Future<List<TrackRow>> _orderCandidates(
    Iterable<TrackRow> candidates, {
    String? fileLinkTrackId,
  }) async {
    final byId = <String, TrackRow>{for (final candidate in candidates) candidate.id: candidate};
    final scores = <String, int>{};
    for (final candidate in byId.values) {
      final refs = await _database
          .customSelect(
            'SELECT '
            '(SELECT COUNT(*) FROM favorites WHERE track_id = ?) + '
            '(SELECT COUNT(*) FROM playlist_items WHERE track_id = ?) + '
            '(SELECT COUNT(*) FROM play_history WHERE track_id = ?) AS c',
            variables: List.filled(3, Variable.withString(candidate.id)),
            readsFrom: {_database.favorites, _database.playlistItems, _database.playHistory},
          )
          .getSingle();
      var score = refs.read<int>('c') * 10;
      for (final source in [candidate.titleSource, candidate.artistSource, candidate.albumSource]) {
        if (source == 'manual') score += 3;
      }
      if (candidate.lyricsText != null) score += 3;
      scores[candidate.id] = score;
    }
    return byId.values.toList()..sort((a, b) {
      final aLinked = a.id == fileLinkTrackId;
      final bLinked = b.id == fileLinkTrackId;
      if (aLinked != bLinked) return aLinked ? -1 : 1;
      final byScore = scores[b.id]!.compareTo(scores[a.id]!);
      if (byScore != 0) return byScore;
      return a.id.compareTo(b.id);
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
      // Duplicate content copies share an identity; refresh them all.
      final tracks = await (_database.select(
        _database.tracks,
      )..where((row) => row.identityKey.equals(identityKey))).get();
      trackIds.addAll(tracks.map((track) => track.id));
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
          ')',
        ].join(' '),
      );
      variables.addAll([pattern, pattern]);
    }
    final artistId = query.artistId;
    if (artistId != null) {
      where.add('t.artist_id = ?');
      variables.add(Variable.withString(artistId));
    }
    if (query.favoritesOnly) {
      where.add('EXISTS (SELECT 1 FROM favorites fav WHERE fav.track_id = t.id)');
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
            _database.favorites,
          },
        )
        .watch()
        .map((rows) => [for (final row in rows) _readTrack(row)]);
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
          readsFrom: {_database.tracks, _database.audioFiles, _database.artists},
        )
        .get();
    if (rows.isEmpty) return null;
    return _readTrack(rows.single);
  }

  Track _readTrack(QueryRow row) {
    return Track(
      id: row.read<String>('id'),
      title: row.read<String>('title'),
      artistName: row.read<String?>('artist_name') ?? '未知歌手',
      uri: row.read<String>('uri'),
      availability: row.read<String>('availability'),
      albumName: row.read<String?>('album_name'),
      durationMs: row.read<int?>('duration_ms'),
      artworkRef: row.read<String?>('artwork_ref'),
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

  Future<TrackDetail?> findTrackDetail(String trackId) async {
    final sql = [
      'SELECT t.id, t.title, t.album_name, t.duration_ms, t.artwork_ref,',
      ' t.mime_type, t.container, t.codec, t.title_source, t.artist_source,',
      ' t.album_source, t.scanned_title, t.scanned_artist_name,',
      ' t.scanned_album_name,',
      ' t.lyrics_text, t.lyrics_source, t.lyrics_file_name,',
      ' a.name AS artist_name, f.uri, f.relative_path, f.size_bytes, f.availability,',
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
    return TrackDetail(
      trackId: row.read<String>('id'),
      title: row.read<String>('title'),
      artistName: row.read<String?>('artist_name') ?? '',
      availability: row.read<String>('availability'),
      sourceName: row.read<String>('display_name'),
      sourceType: row.read<String>('source_type'),
      sourceStatus: row.read<String>('source_status'),
      relativePath: row.read<String>('relative_path'),
      sizeBytes: row.read<int?>('size_bytes'),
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
          readsFrom: {_database.tracks, _database.audioFiles, _database.artists},
        )
        .watch()
        .map((rows) => rows.isEmpty ? null : _readTrack(rows.single));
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
