import 'package:minusic/features/backup/data/backup_repository.dart';
import 'package:minusic/features/backup/domain/backup_models.dart';

export 'backup_models.dart' show RestoreConcurrentModification;

/// Thrown when the pre-replacement safety backup could not be written. Current
/// user data is untouched; [cause] preserves typed SAF errors (review I4).
class SafetyBackupFailed implements Exception {
  const SafetyBackupFailed(this.reason, {this.cause});
  final String reason;
  final Object? cause;
  @override
  String toString() => 'SafetyBackupFailed: $reason';
}

/// Thrown when the user cancels the safety-backup document picker. Distinct from
/// a failure so the UI never shows a false warning for a user choice (review I4).
class SafetyBackupCancelled implements Exception {
  const SafetyBackupCancelled();
  @override
  String toString() => 'SafetyBackupCancelled';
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
  BackupService({required this._repository});

  final BackupRepository _repository;

  Future<BackupArtifact> createSafetyBackup(String requestId) =>
      _repository.exportBackup(requestId, safety: true);

  Future<RestoreResult> replaceAll(String requestId, BackupPayload incoming) async {
    // Legacy backups reference tracks by content identity; resolve them
    // to current ids before the unresolved check.
    final payload = await _repository.resolveTrackReferences(incoming);
    final present = await _repository.existingTrackIds();
    // Same referenced-track definition as the repository preview and
    // resolver (A3), trackMetadata included: an ambiguous or ghost
    // metadata reference must block the restore here instead of being
    // silently dropped by the metadata replace.
    final unresolved = referencedTrackIds(payload).difference(present).toList()..sort();
    if (unresolved.isNotEmpty) throw UnresolvedReferences(unresolved);

    final current = await _repository.readCurrentPayload();
    final String? safetyUri;
    try {
      safetyUri = await _repository.writeSafetyBackup(requestId, current);
    } catch (error) {
      throw SafetyBackupFailed('safety write failed', cause: error);
    }
    if (safetyUri == null) throw const SafetyBackupCancelled();

    // Read pending-source metadata before the commit so a later failure can
    // never misreport a committed restore as "current data unchanged".
    final pending = await _repository.pendingSourceNames();
    await _repository.replaceUserData(payload, expectedCurrent: current);
    return RestoreResult(safetyBackupUri: safetyUri, pendingSourceNames: pending);
  }
}
