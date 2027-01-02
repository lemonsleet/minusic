import 'dart:async';
import 'dart:math' as math;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_engine.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/ui/player_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';

/// Maps a snapshot error code to user-facing text. Raw codes
/// (decode_failed, source_offline, ...) must never reach the UI.
String playbackErrorMessage(AppLocalizations l10n, String? error) => switch (error) {
  'playback_failed_restored_paused' => l10n.playbackFailedRestoredPaused,
  'unsupported_format' => l10n.failureUnsupportedFormat,
  'io_temporary' => l10n.failureIoTemporary,
  'source_offline' => l10n.failureSourceOffline,
  'queue_all_unplayable' => l10n.queueAllUnplayable,
  _ => l10n.failureDecodeFailed,
};

Locale _locale(Object source) => source is BuildContext
    ? Localizations.maybeLocaleOf(source) ?? const Locale('zh')
    : const Locale('zh');

ProviderContainer _container(Object source) {
  if (source is BuildContext) return ProviderScope.containerOf(source);
  if (source is ProviderContainer) return source;
  throw ArgumentError.value(source, 'source', 'Expected BuildContext or ProviderContainer');
}

void _feedback(ProviderContainer container, String message, {UndoTone tone = UndoTone.warning}) {
  try {
    container.read(undoControllerProvider.notifier).pushMessage(message, tone: tone);
  } on StateError {
    // The owning ProviderScope was disposed while an async request was in flight.
  }
}

PlaybackOrigin _originForReason(String reason) => switch (reason) {
  'favorites' => PlaybackOrigin.favorites,
  'recent' => PlaybackOrigin.recent,
  'playlist' => PlaybackOrigin.playlist,
  'search' => PlaybackOrigin.search,
  'album-detail' || 'album-search' => PlaybackOrigin.album,
  'artist' || 'artist-detail' => PlaybackOrigin.artist,
  _ => PlaybackOrigin.library,
};

Future<PlaybackEngine> _engine(ProviderContainer container, Locale locale) async {
  final ready = container.read(playbackEngineProvider).value;
  if (ready == null) {
    final l10n = await AppLocalizations.delegate.load(locale);
    _feedback(container, l10n.playbackPreparing, tone: UndoTone.success);
  }
  return container.read(playbackEngineProvider.future);
}

/// Starts playback from ALL music in the library (fixed default title order
/// as the query source; shuffle mode picks a random starting track). Skips
/// revoked/removed sources. Used by the cold mini disc and empty-player play
/// button (P0: cold disc tap plays all music directly).
Future<void> playAllMusicFromLibrary(Object source, {PlaybackMode? mode}) async {
  final container = _container(source);
  final l10n = await AppLocalizations.delegate.load(_locale(source));
  try {
    const params = TrackListParams(sort: TrackSort.title);
    final tracks = await container
        .read(libraryRepositoryProvider)
        .loadTracks(params.toQuery(limit: 100000));
    await _engine(container, _locale(source));
    final failed = container.read(failedTracksProvider).value;
    final playable = tracks
        .where((t) => !failed.contains(t.id))
        .where((t) => t.availability != 'revoked' && t.availability != 'removed')
        .toList(growable: false);
    if (playable.isEmpty) {
      _feedback(container, l10n.emptyLibraryPlayToast, tone: UndoTone.success);
      return;
    }
    var start = playable.first;
    if (mode == PlaybackMode.shuffle && playable.length > 1) {
      start = playable[math.Random().nextInt(playable.length)];
    }
    await launchPlayback(source, trackId: start.id, params: params, reason: 'library');
  } catch (_) {
    _feedback(container, l10n.playbackFailed, tone: UndoTone.warning);
  }
}

/// Starts playback using the same ordered list currently shown on screen.
Future<void> launchPlayback(
  Object source, {
  required String trackId,
  required TrackListParams params,
  List<Track>? tracks,
  String reason = 'list',
}) async {
  if (tracks != null) {
    return launchPlaybackFromTracks(source, tracks: tracks, trackId: trackId, reason: reason);
  }
  final container = _container(source);
  final locale = _locale(source);
  final request = 'launch-$reason-${DateTime.now().microsecondsSinceEpoch}';
  container.read(playbackOriginProvider.notifier).update(_originForReason(reason));
  try {
    final engine = await _engine(container, locale);
    final snapshot = await engine.play(request, trackId, params.toQuery(limit: 100000));
    if (snapshot.error != null) {
      final l10n = await AppLocalizations.delegate.load(locale);
      _feedback(container, playbackErrorMessage(l10n, snapshot.error), tone: UndoTone.warning);
    }
  } catch (_) {
    final l10n = await AppLocalizations.delegate.load(locale);
    _feedback(container, l10n.playbackFailed);
  }
}

/// Plays an explicit ordered list (library, playlist detail, search results):
/// the visible list becomes the queue in exactly its displayed order.
Future<void> launchPlaybackFromTracks(
  Object source, {
  required List<Track> tracks,
  required String trackId,
  List<String>? entryIds,
  String? selectedEntryId,
  bool playAll = false,
  String reason = 'tracks',
}) async {
  final container = _container(source);
  final locale = _locale(source);
  final selected = tracks.where((track) => track.id == trackId).firstOrNull;
  if (!playAll && (selected?.availability == 'revoked' || selected?.availability == 'removed')) {
    final l10n = await AppLocalizations.delegate.load(locale);
    _feedback(
      container,
      selected!.availability == 'removed' ? l10n.availabilityRemoved : l10n.availabilityRevoked,
    );
    return;
  }
  final request = 'launch-$reason-${DateTime.now().microsecondsSinceEpoch}';
  container.read(playbackOriginProvider.notifier).update(_originForReason(reason));
  try {
    final engine = await _engine(container, locale);
    if (playAll) {
      final failed = container.read(failedTracksProvider).value;
      final index = tracks.indexWhere(
        (t) => !failed.contains(t.id) && t.availability == 'available',
      );
      if (index < 0) throw StateError('unplayable');
      trackId = tracks[index].id;
      selectedEntryId = entryIds?[index];
    }
    final snapshot = await engine.playTracks(
      request,
      tracks,
      trackId,
      entryIds: entryIds,
      selectedEntryId: selectedEntryId,
    );
    if (snapshot.error != null) {
      final l10n = await AppLocalizations.delegate.load(locale);
      _feedback(container, playbackErrorMessage(l10n, snapshot.error), tone: UndoTone.warning);
    }
  } catch (_) {
    final l10n = await AppLocalizations.delegate.load(locale);
    _feedback(container, l10n.playbackFailed);
  }
}
