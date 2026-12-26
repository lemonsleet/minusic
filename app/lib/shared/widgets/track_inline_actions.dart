// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';

/// Page-inline track actions that used to live in the song menu sheet
/// (removed 2026-12-26). Feedback and undo stay on the page through
/// [undoControllerProvider]; nothing here opens a popup.
Future<void> toggleTrackFavoriteInline(
  BuildContext context,
  WidgetRef ref, {
  required String trackId,
  required String title,
  required bool isFavorite,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final repository = ref.read(favoriteRepositoryProvider);
  final notifier = ref.read(undoControllerProvider.notifier);
  try {
    final previousAddedAt = isFavorite ? await repository.favoriteAddedAt(trackId) : null;
    await repository.setFavorite(trackId, !isFavorite);
    notifier.push(
      UndoAction(
        message: isFavorite ? l10n.unfavorited(title) : l10n.favorited(title),
        revert: () => repository.setFavorite(
          trackId,
          isFavorite,
          addedAt: isFavorite ? previousAddedAt : null,
        ),
      ),
    );
  } catch (_) {
    notifier.pushMessage(l10n.favoriteFailed);
  }
}

/// Queue edits from the track info page, with the same undo contract the
/// old song menu had: only the last edit can be undone, and a queue that
/// has moved on reports that instead of guessing.
Future<void> enqueueTrackInline(
  BuildContext context,
  WidgetRef ref, {
  required String trackId,
  required bool playNext,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final notifier = ref.read(undoControllerProvider.notifier);
  try {
    final engine = await ref.read(playbackEngineProvider.future);
    final result = playNext ? await engine.queueNext(trackId) : await engine.appendQueue(trackId);
    notifier.push(
      UndoAction(
        message: playNext ? l10n.queueNextDone : l10n.queueAppendDone,
        revert: () async {
          final undone = await engine.undoQueueEdit(result.entryId);
          if (undone == null) {
            notifier.pushMessage(l10n.queueUndoUnavailable);
          }
        },
      ),
    );
  } catch (_) {
    notifier.pushMessage(l10n.queueEditFailed);
  }
}
