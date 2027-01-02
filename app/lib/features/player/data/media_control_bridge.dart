import 'package:audio_service/audio_service.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/domain/media_control_bridge.dart';
import 'package:minusic/features/player/domain/playback_engine.dart';
import 'package:minusic/features/player/domain/playback_models.dart';

/// The app's single [AudioHandler], registered via `AudioService.init` in
/// `playback_bootstrap.dart` and injected into [PlaybackController].
///
/// System media actions (notification buttons, lock screen, headset, Android
/// Auto) call the attached engine's transport methods. The engine then emits a
/// [PlaybackSnapshot], and [publish] translates it into `PlaybackState`,
/// `MediaItem` and `queue`. Publishing never calls back into the engine, so
/// there is no action/state feedback loop.
class AudioServiceMediaControlBridge extends BaseAudioHandler implements MediaControlBridge {
  PlaybackEngine? _engine;
  var _requestSerial = 0;
  String? Function(String? error)? errorMessageFormatter;

  /// Last display order published to `queue`, kept for `skipToQueueItem`.
  List<QueueEntry> _displayEntries = const [];
  int? _publishedQueueVersion;
  String? _publishedCurrentEntryId;
  MediaItem? _publishedMediaItem;
  int? _publishedDurationMs;

  @override
  void attach(PlaybackEngine engine) {
    _engine = engine;
  }

  @override
  void detach() {
    _engine = null;
  }

  String _nextRequestId(String action) => 'media-control-$action-${++_requestSerial}';

  @override
  Future<void> play() async {
    await _engine?.playExplicit(_nextRequestId('play'));
  }

  @override
  Future<void> pause() async {
    await _engine?.pauseExplicit(_nextRequestId('pause'));
  }

  @override
  Future<void> skipToNext() async {
    final engine = _engine;
    if (engine == null) return;
    if (engine is SystemMediaNavigation) {
      await (engine as SystemMediaNavigation).nextFromSystem(_nextRequestId('next'));
      return;
    }
    await engine.next(_nextRequestId('next'));
  }

  @override
  Future<void> skipToPrevious() async {
    final engine = _engine;
    if (engine == null) return;
    if (engine is SystemMediaNavigation) {
      await (engine as SystemMediaNavigation).previousFromSystem(_nextRequestId('previous'));
      return;
    }
    await engine.previous(_nextRequestId('previous'));
  }

  @override
  Future<void> seek(Duration position) async {
    await _engine?.seek(_nextRequestId('seek'), position.inMilliseconds);
  }

  @override
  Future<void> click([MediaButton button = MediaButton.media]) async {
    final engine = _engine;
    if (engine == null) return;
    switch (button) {
      case MediaButton.media:
        await engine.togglePlayPause(_nextRequestId('click'));
      case MediaButton.next:
        await skipToNext();
      case MediaButton.previous:
        await skipToPrevious();
    }
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    final engine = _engine;
    if (engine == null || index < 0 || index >= _displayEntries.length) return;
    await engine.jumpToEntry(_nextRequestId('queue'), _displayEntries[index].entryId);
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    final engine = _engine;
    if (engine == null) return;
    final current = engine.snapshot.mode;
    final mode = switch (repeatMode) {
      AudioServiceRepeatMode.one => PlaybackMode.one,
      AudioServiceRepeatMode.all =>
        current == PlaybackMode.shuffle ? PlaybackMode.shuffle : PlaybackMode.list,
      _ => current == PlaybackMode.shuffle ? PlaybackMode.shuffle : PlaybackMode.sequence,
    };
    await engine.setMode(_nextRequestId('repeat'), mode);
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final engine = _engine;
    if (engine == null) return;
    final mode = switch (shuffleMode) {
      AudioServiceShuffleMode.none =>
        engine.snapshot.mode == PlaybackMode.list ? PlaybackMode.list : PlaybackMode.sequence,
      _ => PlaybackMode.shuffle,
    };
    await engine.setMode(_nextRequestId('shuffle'), mode);
  }

  @override
  void publish(PlaybackSnapshot snapshot, QueueSnapshot queueSnapshot) {
    final current = queueSnapshot.current;
    final hasTrack = current != null;
    final entries = _displayEntriesFor(queueSnapshot);
    _displayEntries = entries;

    // Queue and MediaItem only change on queue/mode/current/duration changes,
    // not on every position tick.
    final queueKey = queueSnapshot.version;
    final currentEntryId = current?.entryId;
    if (_publishedQueueVersion != queueKey || _publishedCurrentEntryId != currentEntryId) {
      _publishedQueueVersion = queueKey;
      _publishedCurrentEntryId = currentEntryId;
      queue.add([
        for (final entry in entries)
          toMediaItem(entry.track, durationMs: null, entryId: entry.entryId),
      ]);
    }
    final durationMs = snapshot.durationMs > 0 ? snapshot.durationMs : current?.track.durationMs;
    final mediaItem = hasTrack
        ? toMediaItem(current.track, durationMs: durationMs, entryId: current.entryId)
        : null;
    final durationKey = mediaItem?.duration?.inMilliseconds;
    if (mediaItem?.id != _publishedMediaItem?.id || durationKey != _publishedDurationMs) {
      _publishedMediaItem = mediaItem;
      _publishedDurationMs = durationKey;
      this.mediaItem.add(mediaItem);
    }

    final isPlaying = snapshot.status == PlaybackStatus.playing;
    final controls = hasTrack
        ? [
            MediaControl.skipToPrevious,
            isPlaying ? MediaControl.pause : MediaControl.play,
            MediaControl.skipToNext,
          ]
        : const <MediaControl>[];
    final queueIndex = hasTrack
        ? entries.indexWhere((entry) => entry.entryId == currentEntryId)
        : -1;
    final (repeatMode, shuffleMode) = _modesFor(snapshot.mode);
    playbackState.add(
      PlaybackState(
        processingState: _processingState(snapshot.status, hasTrack),
        playing: isPlaying,
        controls: controls,
        androidCompactActionIndices: hasTrack ? [0, 1, 2] : null,
        systemActions: hasTrack ? _systemActions : const <MediaAction>{},
        updatePosition: Duration(milliseconds: snapshot.positionMs > 0 ? snapshot.positionMs : 0),
        repeatMode: repeatMode,
        shuffleMode: shuffleMode,
        queueIndex: queueIndex >= 0 ? queueIndex : null,
        errorMessage: snapshot.status == PlaybackStatus.error
            ? (errorMessageFormatter?.call(snapshot.error) ?? snapshot.error)
            : null,
      ),
    );
  }

  static const Set<MediaAction> _systemActions = {
    MediaAction.play,
    MediaAction.pause,
    MediaAction.playPause,
    MediaAction.skipToPrevious,
    MediaAction.skipToNext,
    MediaAction.seek,
  };

  static AudioProcessingState _processingState(PlaybackStatus status, bool hasTrack) =>
      switch (status) {
        PlaybackStatus.idle when !hasTrack => AudioProcessingState.idle,
        PlaybackStatus.loading || PlaybackStatus.seeking => AudioProcessingState.buffering,
        PlaybackStatus.error => AudioProcessingState.error,
        _ => AudioProcessingState.ready,
      };

  static (AudioServiceRepeatMode, AudioServiceShuffleMode) _modesFor(PlaybackMode mode) =>
      switch (mode) {
        PlaybackMode.sequence => (AudioServiceRepeatMode.none, AudioServiceShuffleMode.none),
        PlaybackMode.list => (AudioServiceRepeatMode.all, AudioServiceShuffleMode.none),
        PlaybackMode.one => (AudioServiceRepeatMode.one, AudioServiceShuffleMode.none),
        PlaybackMode.shuffle => (AudioServiceRepeatMode.none, AudioServiceShuffleMode.all),
      };

  /// Mirrors `QueueEngine.displayEntries` from the persisted queue snapshot:
  /// source order with manual entries inserted after the source cursor.
  static List<QueueEntry> _displayEntriesFor(QueueSnapshot queue) {
    final entries = <QueueEntry>[];
    final current = queue.current;
    final cursor = queue.sourceCursor;
    final currentIsManual =
        current != null &&
        (cursor < 0 ||
            cursor >= queue.source.length ||
            queue.source[cursor].entryId != current.entryId);
    if (cursor < 0) {
      if (currentIsManual) entries.add(current);
      entries.addAll(queue.manual);
      entries.addAll(queue.source);
      return entries;
    }
    for (var i = 0; i < queue.source.length; i++) {
      entries.add(queue.source[i]);
      if (i == cursor) {
        if (currentIsManual) entries.add(current);
        entries.addAll(queue.manual);
      }
    }
    if (cursor >= queue.source.length) {
      if (currentIsManual) entries.add(current);
      entries.addAll(queue.manual);
    }
    return entries;
  }

  static MediaItem toMediaItem(Track track, {required int? durationMs, required String entryId}) =>
      MediaItem(
        id: track.id,
        title: track.title,
        artist: track.artistName,
        album: track.albumName,
        duration: durationMs == null || durationMs <= 0 ? null : Duration(milliseconds: durationMs),
        artUri: track.artworkRef == null ? null : Uri.tryParse(track.artworkRef!),
        extras: <String, dynamic>{'entryId': entryId},
      );
}
