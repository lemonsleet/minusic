part of 'just_audio_playback_gateway.dart';

enum SongTransition { off, gapless, crossfade }

abstract interface class PlaylistDeck implements PlaybackPlayer {
  Future<void> stage(Track? next);
}

/// Exposes one transport to the gateway. Only the foreground deck publishes
/// events. The queue still owns navigation, even at an automatic boundary.
class SongTransitionPlayer implements PlaybackPlayer {
  SongTransitionPlayer(this._front, this._factory) {
    _listen();
  }
  final PlaybackPlayerFactory _factory;
  PlaylistDeck _front;
  PlaylistDeck? _ready, _tail;
  late StreamSubscription<PlaybackPlayerEvent> _subscription;
  final _events = StreamController<PlaybackPlayerEvent>.broadcast(sync: true);
  @override
  Stream<PlaybackPlayerEvent> get events => _events.stream;

  SongTransition _mode = SongTransition.gapless;
  Track? _next;
  int _duration = 0, _nextDuration = 0, _overlap = 3000, _window = 0, _generation = 0;
  double _volume = 1, _mix = 1;
  bool _playing = false, _disposed = false, _staged = false, _loaded = false;
  bool _boundary = false, _continuing = false;
  bool _boundaryFailed = false;
  bool _adopting = false;
  bool get handoffPending => _boundary;
  bool get continuing => _continuing;
  Timer? _timer;
  Future<void> _edits = Future.value();

  void _listen() {
    _subscription = _front.events.listen((event) {
      if (_disposed) return;
      if (_boundary || _adopting) {
        if (event.type == PlaybackAudioEventType.failure) _boundaryFailed = true;
        if (event.type == PlaybackAudioEventType.duration && event.durationMs > 0) {
          _nextDuration = event.durationMs;
          if (_adopting) _duration = event.durationMs;
        }
        return;
      }
      if (event.advanced) {
        if (!_staged || _next == null) return;
        _nextDuration = event.durationMs > 0 ? event.durationMs : _next!.durationMs ?? 0;
        _signalBoundary();
        return;
      }
      if (event.type == PlaybackAudioEventType.duration && event.durationMs > 0) {
        _duration = event.durationMs;
      }
      _events.add(event);
      if (event.type != PlaybackAudioEventType.position ||
          !_playing ||
          !_loaded ||
          _next == null ||
          _duration <= 0 ||
          _tail != null) {
        return;
      }
      final remaining = _duration - event.positionMs;
      if (_mode != SongTransition.crossfade || remaining <= 0) return;
      if (_ready == null && remaining <= _overlap + 5000) _prepare();
      if (!_loadedNext) return;
      var limit = _overlap.clamp(0, _duration ~/ 2);
      if (_nextDuration > 0) limit = limit.clamp(0, _nextDuration ~/ 2);
      if (remaining <= limit && remaining >= 80) {
        _window = remaining;
        _signalBoundary();
      }
    });
  }

  void _signalBoundary() {
    _boundary = true;
    _events.add(const PlaybackPlayerEvent(type: PlaybackAudioEventType.completed));
  }

  void configure(SongTransition mode, int overlapMs) {
    if (mode == _mode && overlapMs == _overlap) return;
    _overlap = overlapMs;
    if (mode == _mode) return;
    _mode = mode;
    _finishMix();
    _plan(_next);
  }

  void preview(Track? next) {
    if (_disposed || !_loaded || _boundary) return;
    if (_next?.id == next?.id && _next?.uri == next?.uri) return;
    _plan(next);
  }

  void _plan(Track? next) {
    _generation++;
    _next = next;
    _boundary = false;
    _boundaryFailed = false;
    _window = 0;
    _discardReady();
    final stage = next != null && _mode == SongTransition.gapless;
    if (!stage && !_staged) return;
    _staged = stage;
    final deck = _front;
    final version = _generation;
    _edits = _edits.then((_) async {
      if (_disposed || deck != _front || (stage && version != _generation)) return;
      try {
        await deck.stage(stage ? next : null);
      } catch (_) {
        // A failed speculative append must not fail the current song.
        if (version == _generation) _staged = false;
      }
    });
  }

  bool _loadedNext = false;
  bool _failed = false;
  void _prepare() async {
    if (_failed) return;
    final version = _generation;
    try {
      final deck = _factory.create() as PlaylistDeck;
      _ready = deck;
      final next = _next!;
      await deck.setVolume(0);
      if (version != _generation) return;
      final duration = await deck.setTrack(next, 0).timeout(const Duration(seconds: 10));
      if (version != _generation) return;
      _nextDuration = duration;
      _loadedNext = true;
    } catch (_) {
      if (version != _generation) return;
      _discardReady();
      _failed = true;
    }
  }

  void _discardReady() {
    final player = _ready;
    _ready = null;
    _failed = false;
    _loadedNext = false;
    if (player != null) unawaited(_retire(player));
  }

  Future<void> _retire(PlaybackPlayer player) async {
    try {
      await player.pause();
    } catch (_) {}
    try {
      await player.dispose();
    } catch (_) {}
  }

  @override
  Future<int> setTrack(Track track, int initialPositionMs) async {
    final adopt =
        _boundary &&
        !_boundaryFailed &&
        initialPositionMs == 0 &&
        track.id == _next?.id &&
        track.uri == _next?.uri;
    final nextTrack = _next;
    _loaded = false;
    _generation++;
    _next = null;
    _boundary = false;
    _boundaryFailed = false;
    _adopting = false;
    _continuing = adopt;
    _finishMix();
    if (adopt && _ready != null && _loadedNext) {
      final old = _front;
      _front = _ready!;
      _ready = null;
      _tail = old;
      _mix = 0;
      await _subscription.cancel();
      _listen();
    }
    _discardReady();
    final wasStaged = _staged;
    _staged = false;
    await _edits;
    if (_disposed) throw StateError('disposed');
    if (adopt) {
      // Index 1 is already playing. Drop the old item without seeking.
      // The staged source can fail asynchronously before or during
      // stage(null) removes the outgoing item; then reload explicitly.
      _adopting = true;
      try {
        if (wasStaged) await _front.stage(null);
      } finally {
        _adopting = false;
      }
      if (!_boundaryFailed) {
        final duration = _nextDuration > 0
            ? _nextDuration
            : (_duration > 0 ? _duration : nextTrack?.durationMs ?? 0);
        _duration = duration;
        _loaded = true;
        return duration;
      }
    }
    _playing = false;
    _boundary = false;
    _boundaryFailed = false;
    _adopting = false;
    _duration = await _front.setTrack(track, initialPositionMs);
    _loaded = true;
    return _duration;
  }

  @override
  Future<void> play() async {
    _playing = true;
    _continuing = false;
    final current = _front;
    try {
      await current.play();
    } catch (_) {
      if (current == _front) {
        _playing = false;
        _finishMix();
      }
      rethrow;
    }
    if (_tail == null || !_playing || _disposed || current != _front || _timer != null) return;
    // Base progress on elapsed ticks, not callbacks, so a delayed UI frame
    // cannot extend the old track beyond the requested overlap.
    final duration = _window;
    const step = 20;
    _timer = Timer.periodic(const Duration(milliseconds: step), (timer) {
      _mix = (timer.tick * step / duration).clamp(0, 1);
      if (_mix >= 1) {
        _finishMix();
        return;
      }
      unawaited(setVolume(_volume).catchError((Object _) => _finishMix()));
    });
  }

  @override
  Future<void> setVolume(double value) async {
    _volume = value;
    final tail = _tail;
    await Future.wait([
      _front.setVolume(value * _mix),
      if (tail != null) tail.setVolume(value * (1 - _mix)),
    ]);
  }

  void _finishMix() {
    _timer?.cancel();
    _timer = null;
    final tail = _tail;
    if (tail == null) return;
    _tail = null;
    _mix = 1;
    unawaited(_retire(tail));
    if (!_disposed) unawaited(_front.setVolume(_volume).catchError((Object _) {}));
  }

  @override
  Future<void> pause() async {
    _playing = false;
    _continuing = false;
    _finishMix();
    await _front.pause();
  }

  @override
  Future<void> seek(int positionMs) async {
    _finishMix();
    await _front.seek(positionMs);
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _generation++;
    _finishMix();
    _discardReady();
    await _subscription.cancel();
    await _front.dispose();
    await _events.close();
  }
}
