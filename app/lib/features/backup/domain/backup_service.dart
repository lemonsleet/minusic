import 'package:minusic/features/backup/data/backup_repository.dart';
import 'package:minusic/features/backup/domain/backup_models.dart';

export 'backup_models.dart' show RestoreConcurrentModification;

/// Thrown when the pre-replacement safety backup could not be written (SAF
/// failure or user cancel). The current user data is left untouched (DATA.md 7).
class SafetyBackupFailed implements Exception {
  const SafetyBackupFailed(this.reason);
  final String reason;
  @override
  String toString() => 'SafetyBackupFailed: $reason';
}

/// Thrown when a backup references tracks the current library does not contain.
/// No rows are written; the user must scan/reconnect first.
class UnresolvedReferences implements Exception {
  const UnresolvedReferences(this.trackIds);
  final List<String> trackIds;
  @override
  String toString() => 'UnresolvedReferences: ${trackIds.join(', ')}';
}

/// Orchestrates the safe restore: re-validate references, capture one consistent
/// read snapshot, write it as the safety backup, read pending sources, then
/// replace in a transaction that aborts if current data diverged. Nothing is
/// awaited after the commit, so a committed restore can never be misreported as
/// failed (review C2). UI never calls the bulk replace directly (AGENTS.md 4.3).
class BackupService {
  BackupService({required BackupRepository repository}) : _repository = repository;

  final BackupRepository _repository;

  Future<BackupArtifact> createSafetyBackup(String requestId) =>
      _repository.exportBackup(requestId, safety: true);

  Future<RestoreResult> replaceAll(String requestId, BackupPayload payload) async {
    final present = await _repository.existingTrackIds();
    final referenced = <String>{
      ...payload.favorites.map((f) => f.trackId),
      ...payload.playlistItems.map((i) => i.trackId),
      ...payload.genreOverrides.map((g) => g.trackId),
      ...payload.history.map((h) => h.trackId),
    };
    final unresolved = referenced.difference(present).toList()..sort();
    if (unresolved.isNotEmpty) throw UnresolvedReferences(unresolved);

    final current = await _repository.readCurrentPayload();
    final String? safetyUri;
    try {
      safetyUri = await _repository.writeSafetyBackup(requestId, current);
    } catch (error) {
      throw SafetyBackupFailed('$error');
    }
    if (safetyUri == null) throw const SafetyBackupFailed('user_cancelled');

    // Read pending-source metadata before the commit so a later failure can
    // never misreport a committed restore as "current data unchanged".
    final pending = await _repository.pendingSourceNames();
    await _repository.replaceUserData(payload, expectedCurrent: current);
    return RestoreResult(safetyBackupUri: safetyUri, pendingSourceNames: pending);
  }
}
