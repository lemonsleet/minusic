import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/l10n/app_localizations.dart';

final trackByIdProvider = FutureProvider.family<Track?, String>(
  (ref, trackId) => ref.read(libraryRepositoryProvider).findTrackById(trackId),
);

class TrackInfoPage extends ConsumerWidget {
  const TrackInfoPage({super.key, required this.trackId});

  final String trackId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final track = ref.watch(trackByIdProvider(trackId)).value;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 122 + MediaQuery.viewPaddingOf(context).bottom),
        child: ListView(
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.chevron_left),
                  tooltip: l10n.close,
                ),
                Expanded(
                  child: Text(
                    l10n.trackInfo,
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
            if (track == null)
              Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Text(l10n.trackInfoUnavailable, textAlign: TextAlign.center),
              )
            else ...[
              const SizedBox(height: 16),
              Text(
                track.title,
                style: Theme.of(
                  context,
                ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              _Row(
                label: l10n.allSongs,
                value: track.artistName.isEmpty ? l10n.unknownArtist : track.artistName,
              ),
              _Row(label: l10n.album, value: track.albumName ?? '--'),
              _Row(
                label: l10n.genres,
                value: track.genres.isEmpty ? l10n.unknownGenre : track.genres.join('、'),
              ),
              _Row(label: l10n.duration, value: _formatDuration(track.durationMs)),
              _Row(label: l10n.availability, value: track.availability),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDuration(int? ms) {
    if (ms == null || ms <= 0) return '--:--';
    final seconds = ms ~/ 1000;
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(label, style: TextStyle(color: colors.muted)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
