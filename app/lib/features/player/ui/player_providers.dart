import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_engine.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/domain/queue_engine.dart';
import 'package:minusic/ui/haptics.dart';

enum PlayerActionFeedback { favorited, unfavorited, undone, playlistAdded }

/// Where the current queue was started from, for the player top bar
/// ("播放自 / 来源名", DESIGN.md B scheme). Set by the queue launcher;
/// the playback snapshot itself carries no origin.
enum PlaybackOrigin { library, favorites, recent, playlist, search, album, artist }

final playbackOriginProvider = NotifierProvider<PlaybackOriginController, PlaybackOrigin>(
  PlaybackOriginController.new,
);

class PlaybackOriginController extends Notifier<PlaybackOrigin> {
  @override
  PlaybackOrigin build() => PlaybackOrigin.library;
  void update(PlaybackOrigin origin) {
    if (state != origin) state = origin;
  }
}

/// Display order for the current-playlist sheet: source order with manual
/// (play-next / appended) entries inserted after the cursor, and a manual
/// current entry shown at its playing position.
List<QueueEntry> queueDisplayEntries(QueueSnapshot queue) {
  final source = queue.source;
  final cursor = queue.sourceCursor;
  final current = queue.current;
  final currentIsManual =
      current != null &&
      (cursor < 0 || cursor >= source.length || source[cursor].entryId != current.entryId);
  final entries = <QueueEntry>[];
  if (cursor < 0) {
    // Manual segment sits before the whole source (e.g. the source
    // entry under the cursor was removed): current/manual first.
    // Matches QueueEngine.displayEntries.
    if (currentIsManual) entries.add(current);
    entries.addAll(queue.manual);
    entries.addAll(source);
    return entries;
  }
  for (var i = 0; i < source.length; i++) {
    entries.add(source[i]);
    if (i == cursor) {
      if (currentIsManual) entries.add(current);
      entries.addAll(queue.manual);
    }
  }
  if (cursor >= source.length) {
    if (currentIsManual) entries.add(current);
    entries.addAll(queue.manual);
  }
  return entries;
}

class PlayerUiState {
  const PlayerUiState({
    required this.snapshot,
    this.track,
    this.isFavorite = false,
    this.actionFeedback,
    this.feedbackPlaylistName,
    this.canUndo = false,
  });

  final PlaybackSnapshot snapshot;
  final Track? track;
  final bool isFavorite;
  final PlayerActionFeedback? actionFeedback;
  final String? feedbackPlaylistName;
  final bool canUndo;

  PlayerUiState copyWith({
    PlaybackSnapshot? snapshot,
    Object? track = _unchanged,
    bool? isFavorite,
    Object? actionFeedback = _unchanged,
    Object? feedbackPlaylistName = _unchanged,
    bool? canUndo,
  }) {
    return PlayerUiState(
      snapshot: snapshot ?? this.snapshot,
      track: identical(track, _unchanged) ? this.track : track as Track?,
      isFavorite: isFavorite ?? this.isFavorite,
      actionFeedback: identical(actionFeedback, _unchanged)
          ? this.actionFeedback
          : actionFeedback as PlayerActionFeedback?,
      feedbackPlaylistName: identical(feedbackPlaylistName, _unchanged)
          ? this.feedbackPlaylistName
          : feedbackPlaylistName as String?,
      canUndo: canUndo ?? this.canUndo,
    );
  }

  static const _unchanged = Object();
}

final favoriteStreamProvider = StreamProvider.family<bool, String>((ref, trackId) {
  return ref.watch(favoriteRepositoryProvider).watchFavorite(trackId);
});

final playerUiControllerProvider = NotifierProvider<PlayerUiController, PlayerUiState>(
  PlayerUiController.new,
);

class PlayerUiController extends Notifier<PlayerUiState> {
  var _requestSerial = 0;
  String? _undoTrackId;
  bool? _undoValue;
  DateTime? _undoAddedAt;
  PlayerActionFeedback? _feedback;
  String? _feedbackPlaylistName;
  String? _feedbackTrackId;
  PlaybackMode? _pendingMode;
  var _favoritePending = false;

  @override
  PlayerUiState build() {
    final engine = ref.watch(playbackEngineProvider).value;
    final snapshot =
        ref.watch(playbackSnapshotProvider).value ?? engine?.snapshot ?? const PlaybackSnapshot();
    final track = snapshot.displayTrack ?? engine?.currentTrack;
    final favorite = track == null
        ? false
        : (ref.watch(favoriteStreamProvider(track.id)).value ?? false);
    final sameTrackFeedback = track != null && _feedbackTrackId == track.id;
    return PlayerUiState(
      snapshot: snapshot,
      track: track,
      isFavorite: favorite,
      actionFeedback: sameTrackFeedback ? _feedback : null,
      feedbackPlaylistName: sameTrackFeedback ? _feedbackPlaylistName : null,
      canUndo: sameTrackFeedback && _undoTrackId != null && _undoTrackId == track.id,
    );
  }

  PlaybackEngine get _engine => ref.read(playbackEngineProvider).requireValue;
  String _request(String prefix) => 'ui-$prefix-${++_requestSerial}';

  Future<void> togglePlay() {
    AppHaptics.mediumImpact();
    return _engine.togglePlayPause(_request('toggle'));
  }

  Future<void> next() {
    AppHaptics.mediumImpact();
    return _engine.next(_request('next'));
  }

  Track? swipePreview({required bool previous}) {
    // Navigate a copy so a cancelled drag cannot consume a manual queue entry.
    final queue = QueueEngine.fromSnapshot(_engine.queueSnapshot);
    final current = queue.current;
    if (current == null) return null;
    return queue
        .advancePlayable({current.track.id}, backwardsFrom: previous ? 0 : null)
        ?.entry
        .track;
  }

  Future<void> swipeBack() {
    final engine = _engine;
    if (engine is SwipeNavigation) {
      AppHaptics.mediumImpact();
      return (engine as SwipeNavigation).skipBack(_request('swipe-back'));
    }
    return previous();
  }

  Future<void> previous() {
    AppHaptics.mediumImpact();
    return _engine.previous(_request('previous'));
  }

  Future<void> seek(int positionMs) => _engine.seek(_request('seek'), positionMs);
  Future<void> retry() => _engine.retryCurrent(_request('retry'));

  Future<void> playExplicit() => _engine.playExplicit(_request('play'));
  Future<void> pauseExplicit() => _engine.pauseExplicit(_request('pause'));

  /// Current queue in display order from the engine's live in-memory
  /// snapshot, so removals and natural track changes are never stale.
  ({List<QueueEntry> entries, String? currentEntryId}) loadQueueEntries() {
    final queue = _engine.queueSnapshot;
    return (entries: queueDisplayEntries(queue), currentEntryId: _engine.currentEntryId);
  }

  /// Jump in place to a queue entry by id.
  Future<PlaybackSnapshot> playQueueEntry(QueueEntry entry) =>
      _engine.jumpToEntry(_request('queue-pick'), entry.entryId);

  /// Remove a queue entry in place by id, preserving play state.
  Future<QueueRemoveResult> removeQueueEntry(QueueEntry entry) =>
      _engine.removeQueueEntry(_request('queue-remove'), entry.entryId);

  Future<void> cycleMode() async {
    AppHaptics.lightImpact();
    final previousMode = _pendingMode ?? state.snapshot.mode;
    final nextMode = switch (previousMode) {
      PlaybackMode.sequence => PlaybackMode.shuffle,
      PlaybackMode.shuffle => PlaybackMode.list,
      PlaybackMode.list => PlaybackMode.one,
      PlaybackMode.one => PlaybackMode.sequence,
    };
    _pendingMode = nextMode;
    state = state.copyWith(snapshot: state.snapshot.copyWith(mode: nextMode));
    try {
      await _engine.setMode(_request('mode'), nextMode);
    } catch (_) {
      if (_pendingMode == nextMode) {
        _pendingMode = previousMode;
        state = state.copyWith(snapshot: state.snapshot.copyWith(mode: previousMode));
      }
    }
  }

  Future<void> toggleFavorite() async {
    final track = state.track;
    if (track == null || _favoritePending) return;
    _favoritePending = true;
    final previous = state.isFavorite;
    try {
      final repository = ref.read(favoriteRepositoryProvider);
      final previousAddedAt = previous ? await repository.favoriteAddedAt(track.id) : null;
      final next = await repository.setFavorite(track.id, !previous);
      AppHaptics.lightImpact();
      _undoTrackId = track.id;
      _undoValue = previous;
      _undoAddedAt = previousAddedAt;
      _feedback = next ? PlayerActionFeedback.favorited : PlayerActionFeedback.unfavorited;
      _feedbackPlaylistName = null;
      _feedbackTrackId = track.id;
      if (state.track?.id == track.id) {
        state = state.copyWith(
          isFavorite: next,
          actionFeedback: _feedback,
          feedbackPlaylistName: null,
          canUndo: true,
        );
      }
    } finally {
      _favoritePending = false;
    }
  }

  Future<void> addToPlaylist(String playlistId, String name) async {
    final track = state.track;
    if (track == null) return;
    await ref.read(playlistRepositoryProvider).addTrack(playlistId, track.id);
    AppHaptics.lightImpact();
    _undoTrackId = null;
    _undoValue = null;
    _undoAddedAt = null;
    _feedback = PlayerActionFeedback.playlistAdded;
    _feedbackPlaylistName = name;
    _feedbackTrackId = track.id;
    if (state.track?.id == track.id) {
      state = state.copyWith(actionFeedback: _feedback, feedbackPlaylistName: name, canUndo: false);
    }
  }

  Future<void> undo() async {
    if (_favoritePending) return;
    final trackId = _undoTrackId;
    final value = _undoValue;
    if (trackId == null || value == null) return;
    _favoritePending = true;
    final addedAt = _undoAddedAt;
    try {
      await ref.read(favoriteRepositoryProvider).setFavorite(trackId, value, addedAt: addedAt);
      _undoTrackId = null;
      _undoValue = null;
      _undoAddedAt = null;
      _feedback = PlayerActionFeedback.undone;
      _feedbackPlaylistName = null;
      _feedbackTrackId = trackId;
      if (state.track?.id == trackId) {
        state = state.copyWith(
          isFavorite: value,
          actionFeedback: _feedback,
          feedbackPlaylistName: null,
          canUndo: false,
        );
      }
    } finally {
      _favoritePending = false;
    }
  }

  void clearFeedback() {
    if (state.actionFeedback == null) return;
    _feedback = null;
    _feedbackPlaylistName = null;
    state = state.copyWith(actionFeedback: null, feedbackPlaylistName: null);
  }
}
