import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/l10n/app_localizations.dart';

class LibraryPage extends ConsumerWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(libraryControllerProvider);
    final tracks = ref.watch(tracksProvider);
    final progress = state.progress;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: 122 + MediaQuery.viewPaddingOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
              child: Text(
                l10n.allSongs,
                style: Theme.of(
                  context,
                ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            if (state.isScanning)
              Semantics(
                liveRegion: true,
                child: ListTile(
                  title: Text(
                    progress!.totalCount == null
                        ? l10n.scanProgress(progress.processedCount)
                        : l10n.scanProgressWithTotal(progress.processedCount, progress.totalCount!),
                  ),
                  trailing: TextButton(
                    onPressed: () => ref.read(libraryControllerProvider.notifier).cancel(),
                    child: Text(l10n.cancelScan),
                  ),
                ),
              ),
            if (progress != null && progress.failures.isNotEmpty)
              Semantics(
                liveRegion: true,
                child: ListTile(
                  leading: const Icon(Icons.error_outline),
                  title: Text(l10n.partialFailureSummary(progress.failures.length)),
                  trailing: TextButton(
                    onPressed: () => _showFailures(
                      context,
                      progress.failures,
                      () => ref.read(libraryControllerProvider.notifier).retryFailures(),
                    ),
                    child: Text(l10n.viewDetails),
                  ),
                ),
              ),
            if (state.error != null)
              ListTile(
                leading: const Icon(Icons.error_outline),
                title: Text(l10n.scanFailed),
                subtitle: Text(state.error!),
              ),
            Expanded(
              child: tracks.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => Center(child: Text(l10n.libraryReadFailed)),
                data: (items) => items.isEmpty
                    ? _EmptyLibrary(
                        onScan: () => ref.read(libraryControllerProvider.notifier).scanAll(),
                        onImport: () => ref.read(libraryControllerProvider.notifier).importFiles(),
                      )
                    : NotificationListener<ScrollNotification>(
                        onNotification: (notification) {
                          if (notification.metrics.extentAfter < 300) {
                            ref.read(tracksProvider.notifier).loadMore();
                          }
                          return false;
                        },
                        child: ListView.builder(
                          itemCount: items.length,
                          itemBuilder: (context, index) => _TrackTile(items[index]),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFailures(
    BuildContext context,
    List<ScanFailure> failures,
    Future<void> Function() onRetry,
  ) {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.failureDetailsTitle),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: failures.length,
            itemBuilder: (context, index) =>
                ListTile(title: Text(failures[index].reason), subtitle: Text(failures[index].uri)),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              onRetry();
            },
            child: Text(l10n.retryFailures),
          ),
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.close)),
        ],
      ),
    );
  }
}

class _TrackTile extends StatelessWidget {
  const _TrackTile(this.track);

  final Track track;

  @override
  Widget build(BuildContext context) {
    final artworkRef = track.artworkRef;
    final artwork = artworkRef != null
        ? Image.file(
            File(artworkRef),
            width: 48,
            height: 48,
            cacheWidth: 144,
            cacheHeight: 144,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => _placeholder(),
          )
        : _placeholder();
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: ClipRRect(borderRadius: BorderRadius.circular(8), child: artwork),
      title: Text(track.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(track.artistName, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }

  Widget _placeholder() =>
      const SizedBox(width: 48, height: 48, child: Icon(Icons.music_note_outlined));
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary({required this.onScan, required this.onImport});

  final VoidCallback onScan;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(l10n.emptyLibrary),
            const SizedBox(height: 16),
            FilledButton(onPressed: onScan, child: Text(l10n.rescan)),
            TextButton(onPressed: onImport, child: Text(l10n.manualPickFiles)),
          ],
        ),
      ),
    );
  }
}
