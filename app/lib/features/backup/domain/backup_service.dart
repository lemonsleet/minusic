import 'package:minusic/features/backup/data/backup_repository.dart';
import 'package:minusic/features/backup/domain/backup_models.dart';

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

/// Orchestrates the safe restore: re-validate references, write the current data
/// as a safety backup, then replace in one repository transaction. UI never calls
/// the bulk replace directly; this is the single restore writer (AGENTS.md 4.3).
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

    final String? safetyUri;
    try {
      safetyUri = await _repository.writeSafetyBackup(requestId);
    } catch (error) {
      throw SafetyBackupFailed('$error');
    }
    if (safetyUri == null) throw const SafetyBackupFailed('user_cancelled');

    await _repository.replaceUserData(payload);
    return RestoreResult(
      safetyBackupUri: safetyUri,
      pendingSourceNames: await _repository.pendingSourceNames(),
    );
  }
}
