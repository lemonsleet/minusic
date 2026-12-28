import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/preset_genres.dart';

/// The single writer for manual genre classification.
///
/// AGENTS.md 4.3: other features (collections, library UI) must go through this
/// service instead of touching genre tables themselves.
abstract interface class ClassificationService {
  Stream<List<GenreSummary>> watchGenres();

  /// Effective categories of a track: manual overrides first, else mapped tags.
  Future<Set<String>> effectiveGenreIds(String trackId);

  Stream<Set<String>> watchEffectiveGenreIds(String trackId);

  /// Persists the manual selection, including confirming the automatic
  /// result (which is then frozen as manual overrides). Returns changed=false,
  /// without writing, only when the identical manual selection is stored.
  /// `unclassified` is mutually exclusive with preset categories.
  Future<GenreEditResult> saveGenreOverrides(String trackId, Set<String> genreIds);
}

class DriftClassificationService implements ClassificationService {
  DriftClassificationService(this._database);

  final AppDatabase _database;

  @override
  Stream<List<GenreSummary>> watchGenres() => _database.libraryDao.watchBrowseGenres();

  @override
  Future<Set<String>> effectiveGenreIds(String trackId) =>
      _database.libraryDao.effectiveGenreIds(trackId);

  @override
  Stream<Set<String>> watchEffectiveGenreIds(String trackId) => _database
      .customSelect(
        // unclassified never coexists with an explicit category.
        'SELECT genre_id FROM genre_overrides go WHERE go.track_id = ?'
        " AND (go.genre_id != '$unclassifiedGenreId' OR NOT EXISTS"
        ' (SELECT 1 FROM genre_overrides x WHERE x.track_id = go.track_id'
        " AND x.genre_id != '$unclassifiedGenreId'))"
        ' UNION ALL'
        ' SELECT tg.genre_id FROM track_genres tg'
        ' WHERE tg.track_id = ? AND NOT EXISTS'
        ' (SELECT 1 FROM genre_overrides go WHERE go.track_id = tg.track_id)',
        variables: [Variable.withString(trackId), Variable.withString(trackId)],
        readsFrom: {_database.genreOverrides, _database.trackGenres},
      )
      .watch()
      .map((rows) => rows.map((row) => row.read<String>('genre_id')).toSet());

  @override
  Future<GenreEditResult> saveGenreOverrides(String trackId, Set<String> genreIds) =>
      _database.libraryDao.saveGenreOverrides(trackId, genreIds);
}

final classificationServiceProvider = Provider<ClassificationService>(
  (ref) => DriftClassificationService(ref.watch(appDatabaseProvider)),
);

final browseGenresProvider = StreamProvider<List<GenreSummary>>(
  (ref) => ref.watch(classificationServiceProvider).watchGenres(),
);
