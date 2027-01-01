// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/features/library/data/track_removal.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/app_dialog.dart';
import 'package:minusic/shared/widgets/app_list_row.dart';
import 'package:minusic/ui/haptics.dart';

Future<bool> confirmRemoval(
  BuildContext context,
  WidgetRef ref,
  Iterable<String> trackIds, {
  String? playlistId,
  String? playlistName,
}) async {
  final ids = trackIds.toSet();
  final s = AppLocalizations.of(context)!;
  final playlist = playlistId != null;
  var checked = false;
  AppHaptics.endFlow();
  final files = await showAppDialog<bool>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, update) => AppDialog(
        title: playlist ? s.playlistDelete : s.removeTracksTitle(ids.length),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(playlist ? playlistName! : s.multiSelectTitle(ids.length)),
            if (!checked)
              Text(playlist ? s.playlistDeleteConfirm(playlistName!) : s.removeTracksBody),
            if (ids.isNotEmpty)
              AppCheckRow(
                label: s.removeFilesOption,
                value: checked,
                onChanged: (value) => update(() {
                  checked = value == true;
                  AppHaptics.lightImpact();
                }),
              ),
            if (checked) Text(playlist ? s.removePlaylistFilesWarning : s.removeFilesWarning),
          ],
        ),
        actions: [
          AppDialogAction(label: s.cancel, autofocus: true, onPressed: () => Navigator.pop(dialog)),
          AppDialogAction(
            label: checked
                ? s.removeFilesAction
                : playlist
                ? s.playlistDelete
                : s.removeTracksAction,
            danger: true,
            onPressed: () {
              AppHaptics.heavyImpactOnce();
              Navigator.pop(dialog, checked);
            },
          ),
        ],
      ),
    ),
  );
  AppHaptics.endFlow();
  if (files == null || !context.mounted) return false;
  try {
    if (playlist && !files) {
      await ref.read(playlistRepositoryProvider).deletePlaylist(playlistId);
    } else {
      final db = ref.read(appDatabaseProvider);
      final engine = await ref.read(playbackEngineProvider.future);
      final removed = await TrackRemoval(db, engine).run(ids, files: files, playlistId: playlistId);
      if (!removed) return false;
    }
    if (context.mounted) {
      ref
          .read(undoControllerProvider.notifier)
          .pushMessage(playlist ? s.playlistDeleted(playlistName!) : s.tracksRemoved(ids.length));
    }
    return true;
  } catch (error) {
    if (context.mounted) {
      ref
          .read(undoControllerProvider.notifier)
          .pushMessage(
            error is UnsupportedAudioDeletion ? s.removeFilesUnsupported : s.removalFailed,
            tone: UndoTone.warning,
          );
    }
    return false;
  }
}
