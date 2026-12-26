import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_engine.dart';
import 'package:minusic/features/player/domain/playback_models.dart';

class PlayerUiState {
  const PlayerUiState({required this.snapshot, this.track, this.isFavorite = false});

  final PlaybackSnapshot snapshot;
  final Track? track;
  final bool isFavorite;

  PlayerUiState copyWith({
    PlaybackSnapshot? snapshot,
    Object? track = _unchanged,
    bool? isFavorite,
  }) {
    return PlayerUiState(
      snapshot: snapshot ?? this.snapshot,
      track: identical(track, _unchanged) ? this.track : track as Track?,
      isFavorite: isFavorite ?? this.isFavorite,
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
  PlaybackMode? _pendingMode;
  var _favoritePending = false;

  @override
  PlayerUiState build() {
    final engine = ref.watch(playbackEngineProvider).value;
    final snapshot =
        ref.watch(playbackSnapshotProvider).value ?? engine?.snapshot ?? const PlaybackSnapshot();
    final track = engine?.currentTrack;
    final favorite = track == null
        ? false
        : (ref.watch(favoriteStreamProvider(track.id)).value ?? false);
    return PlayerUiState(snapshot: snapshot, track: track, isFavorite: favorite);
  }

  PlaybackEngine get _engine => ref.read(playbackEngineProvider).requireValue;
  String _request(String prefix) => 'ui-$prefix-${++_requestSerial}';

  Future<void> togglePlay() => _engine.togglePlayPause(_request('toggle'));
  Future<void> next() => _engine.next(_request('next'));
  Future<void> previous() => _engine.previous(_request('previous'));
  Future<void> seek(int positionMs) => _engine.seek(_request('seek'), positionMs);
  Future<void> retry() => _engine.retryCurrent(_request('retry'));

  Future<void> cycleMode() async {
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
      final next = await repository.setFavorite(track.id, !previous);
      if (state.track?.id == track.id) {
        state = state.copyWith(isFavorite: next);
      }
    } finally {
      _favoritePending = false;
    }
  }

  Future<void> addToPlaylist(String playlistId, String name) async {
    final track = state.track;
    if (track == null) return;
    await ref.read(playlistRepositoryProvider).addTrack(playlistId, track.id);
  }
}
