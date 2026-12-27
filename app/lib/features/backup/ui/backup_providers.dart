import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/features/backup/data/backup_file_gateway.dart';
import 'package:minusic/features/backup/data/backup_repository.dart';
import 'package:minusic/features/backup/data/method_channel_backup_file_gateway.dart';
import 'package:minusic/features/backup/domain/backup_codec.dart';
import 'package:minusic/features/backup/domain/backup_models.dart';
import 'package:minusic/features/backup/domain/backup_service.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/collections/data/history_repository.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/collections/ui/playlist_detail_page.dart';
import 'package:minusic/features/library/data/classification_service.dart';
import 'package:minusic/features/library/data/sources_repository.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/player/ui/player_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/overlay/overlay_providers.dart';

final backupFileGatewayProvider = Provider<BackupFileGateway>(
  (ref) => MethodChannelBackupFileGateway(),
);

final backupRepositoryProvider = Provider<BackupRepository>(
  (ref) => DriftBackupRepository(
    database: ref.watch(appDatabaseProvider),
    gateway: ref.watch(backupFileGatewayProvider),
  ),
);

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(repository: ref.watch(backupRepositoryProvider)),
);

class LastRestoreResultController extends Notifier<RestoreResult?> {
  @override
  RestoreResult? build() => null;
  void show(RestoreResult result) => state = result;
  void clear() => state = null;
  void consume(RestoreResult expected) {
    if (identical(state, expected)) state = null;
  }
}

final lastRestoreResultProvider = NotifierProvider<LastRestoreResultController, RestoreResult?>(
  LastRestoreResultController.new,
);

/// After a committed restore, invalidate every user-data repository and the
/// cached derived queries (favorites count, track details, paged/search families)
/// so no surface keeps pre-restore data (review I1). AppDatabase stays open.
void invalidateUserDataProviders(ProviderContainer container) {
  container
    ..invalidate(hasTracksProvider)
    ..invalidate(favoriteCountProvider)
    ..invalidate(favoriteIdsProvider)
    ..invalidate(favoritesProvider)
    ..invalidate(recentProvider)
    ..invalidate(recentGroupsProvider)
    ..invalidate(playlistsProvider)
    ..invalidate(playlistItemsProvider)
    ..invalidate(pagedTracksProvider)
    ..invalidate(artistsProvider)
    ..invalidate(trackDetailProvider)
    ..invalidate(browseGenresProvider)
    ..invalidate(sourcesProvider)
    ..invalidate(scanFailuresProvider)
    ..invalidate(tracksProvider)
    // Rebuild UI track metadata (genres) from the same engine; playback queue is untouched.
    ..invalidate(playerUiControllerProvider);
  // Restore replaces favourites/playlists/genres: old undo entries are no longer valid (m4).
  try {
    container.read(importantAlertProvider.notifier).clear();
  } on StateError {
    // Container already disposed.
  }
}

/// Maps typed backup errors to a specific, actionable inline reason (review I4).
String _safErrorText(AppLocalizations l10n, BackupDocumentFailure error) {
  switch (error.code) {
    case 'picker_active':
      return l10n.backupPickerActive;
    case 'picker_start_failed':
      return l10n.backupPickerStartFailed;
    case 'backup_too_large':
      return l10n.backupTooLarge;
    default:
      return l10n.backupIoError;
  }
}

String backupErrorMessage(AppLocalizations l10n, Object error, {String? fallback}) {
  if (error is BackupDocumentFailure) return _safErrorText(l10n, error);
  if (error is BackupFormatException) return l10n.backupInvalid;
  if (error is SafetyBackupCancelled) return l10n.backupSafetyCancelled;
  if (error is SafetyBackupFailed) {
    final cause = error.cause;
    if (cause is BackupDocumentFailure) {
      return '${_safErrorText(l10n, cause)}；${l10n.currentDataUnchanged}';
    }
    return l10n.backupSafetyFailed;
  }
  if (error is UnresolvedReferences) return l10n.restoreUnresolved;
  if (error is RestoreConcurrentModification) return l10n.restoreConcurrent;
  return fallback ?? l10n.restoreFailed;
}
