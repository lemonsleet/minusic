import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:minusic/features/library/data/library_models.dart' hide AudioSource;
import 'package:minusic/features/player/domain/playback_audio_gateway.dart';

class PlaybackPlayerEvent {
  const PlaybackPlayerEvent({
    required this.type,
    this.positionMs = 0,
    this.durationMs = 0,
    this.error,
  });

  final PlaybackAudioEventType type;
  final int positionMs;
  final int durationMs;
  final Object? error;
}

abstract interface class PlaybackPlayer {
  Stream<PlaybackPlayerEvent> get events;
  Future<int> setTrack(Track track, int initialPositionMs);
  Future<void> play();
  Future<void> pause();
  Future<void> setVolume(double volume);
  Future<void> seek(int positionMs);
  Future<void> dispose();
}

abstract interface class PlaybackPlayerFactory {
  PlaybackPlayer create();
}

class JustAudioPlayerFactory implements PlaybackPlayerFactory {
  @override
  PlaybackPlayer create() => JustAudioPlayer(AudioPlayer());
}

class JustAudioPlayer implements PlaybackPlayer {
  JustAudioPlayer(this._player) {
    _subscriptions = [
      _player.positionStream.listen(
        (position) => _emit(
          PlaybackPlayerEvent(
            type: PlaybackAudioEventType.position,
            positionMs: position.inMilliseconds,
          ),
        ),
      ),
      _player.durationStream.listen((duration) {
        if (duration != null) {
          _emit(
            PlaybackPlayerEvent(
              type: PlaybackAudioEventType.duration,
              durationMs: duration.inMilliseconds,
            ),
          );
        }
      }),
      _player.playingStream.listen(
        (playing) => _emit(
          PlaybackPlayerEvent(
            type: playing ? PlaybackAudioEventType.playing : PlaybackAudioEventType.paused,
          ),
        ),
      ),
      _player.processingStateStream.listen((state) {
        if (state == ProcessingState.completed) {
          _emit(const PlaybackPlayerEvent(type: PlaybackAudioEventType.completed));
        }
      }),
      _player.playbackEventStream.listen(
        (_) {},
        onError: (Object error) =>
            _emit(PlaybackPlayerEvent(type: PlaybackAudioEventType.failure, error: error)),
      ),
    ];
  }

  final AudioPlayer _player;
  final _events = StreamController<PlaybackPlayerEvent>.broadcast(sync: true);
  late final List<StreamSubscription<Object?>> _subscriptions;
  var _disposed = false;

  void _emit(PlaybackPlayerEvent event) {
    if (!_events.isClosed) _events.add(event);
  }

  @override
  Stream<PlaybackPlayerEvent> get events => _events.stream;

  @override
  Future<int> setTrack(Track track, int initialPositionMs) async {
    final artwork = track.artworkRef == null ? null : Uri.tryParse(track.artworkRef!);
    final duration = await _player.setAudioSource(
      AudioSource.uri(
        Uri.parse(track.uri),
        tag: MediaItem(
          id: track.id,
          title: track.title,
          artist: track.artistName,
          album: track.albumName,
          duration: track.durationMs == null ? null : Duration(milliseconds: track.durationMs!),
          artUri: artwork,
        ),
      ),
      initialPosition: Duration(milliseconds: initialPositionMs),
    );
    return duration?.inMilliseconds ?? track.durationMs ?? 0;
  }

  @override
  Future<void> play() async {
    unawaited(
      _player.play().catchError((Object error) {
        _emit(PlaybackPlayerEvent(type: PlaybackAudioEventType.failure, error: error));
      }),
    );
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume.clamp(0, 1));

  @override
  Future<void> seek(int positionMs) => _player.seek(Duration(milliseconds: positionMs));

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _player.dispose();
    await _events.close();
  }
}

abstract interface class AudioSessionDriver {
  Stream<PlaybackAudioEventType> get events;
  Future<void> setActive(bool active);
  Future<void> dispose();
}

class AndroidAudioSessionDriver implements AudioSessionDriver {
  AndroidAudioSessionDriver._(this._session, this._subscriptions);

  final AudioSession _session;
  final List<StreamSubscription<Object?>> _subscriptions;
  final _events = StreamController<PlaybackAudioEventType>.broadcast(sync: true);

  static Future<AndroidAudioSessionDriver> create() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    final driver = AndroidAudioSessionDriver._(session, []);
    driver._subscriptions.addAll([
      session.becomingNoisyEventStream.listen(
        (_) => driver._events.add(PlaybackAudioEventType.deviceLost),
      ),
      session.interruptionEventStream.listen(
        (event) => driver._events.add(
          event.begin ? PlaybackAudioEventType.focusLost : PlaybackAudioEventType.focusRegained,
        ),
      ),
    ]);
    return driver;
  }

  @override
  Stream<PlaybackAudioEventType> get events => _events.stream;

  @override
  Future<void> setActive(bool active) => _session.setActive(active);

  @override
  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _events.close();
  }
}

class JustAudioPlaybackGateway implements PlaybackAudioGateway {
  JustAudioPlaybackGateway({required this._factory, required this._session}) {
    _sessionSubscription = _session.events.listen(_onSessionEvent);
  }

  static Future<JustAudioPlaybackGateway> create() async => JustAudioPlaybackGateway(
    factory: JustAudioPlayerFactory(),
    session: await AndroidAudioSessionDriver.create(),
  );

  /// just_audio_background exposes exactly one player per engine. This gateway
  /// therefore keeps one player for its whole lifetime: a new source replaces
  /// the old one only inside this player, and a failed load puts the previous
  /// source back at its last known position.
  final PlaybackPlayerFactory _factory;
  final AudioSessionDriver _session;
  final _events = StreamController<PlaybackAudioEvent>.broadcast(sync: true);
  late final StreamSubscription<PlaybackAudioEventType> _sessionSubscription;
  PlaybackPlayer? _player;
  StreamSubscription<PlaybackPlayerEvent>? _playerSubscription;
  Track? _currentTrack;
  var _currentPositionMs = 0;
  var _playing = false;
  var _requestId = '';
  var _queueVersion = 0;
  var _loadSerial = 0;
  var _disposed = false;

  // 歌曲淡入淡出 (PAGE-SETTINGS): start fade-in / pause fade-out volume
  // envelope, not dual-track crossfade mixing (docs/design DESIGN.md).
  var _crossfadeEnabled = false;
  var _crossfadeSeconds = 2.0;
  var _volume = 1.0;
  Timer? _fadeTimer;
  var _fadeSerial = 0;
  var _transportSerial = 0;
  var _pauseFadePending = false;

  void updateCrossfade({required bool enabled, required double seconds}) {
    _crossfadeEnabled = enabled;
    _crossfadeSeconds = seconds.clamp(0.5, 5.0);
    if (enabled) return;
    final pausePending = _pauseFadePending;
    _cancelFade();
    _volume = 1;
    _pauseFadePending = false;
    final player = _player;
    if (player == null) return;
    if (pausePending || !_playing) {
      unawaited(_finishPauseAfterFade(player));
    } else {
      unawaited(player.setVolume(1));
    }
  }

  void _cancelFade() {
    _fadeSerial++;
    _fadeTimer?.cancel();
    _fadeTimer = null;
  }

  /// Ramps volume from its current value to [target]; [onDone] runs only if
  /// no newer play/pause/load superseded this ramp.
  void _fadeTo(PlaybackPlayer player, double target, {void Function()? onDone}) {
    _cancelFade();
    final serial = _fadeSerial;
    final from = _volume;
    final totalMs = (_crossfadeSeconds * 1000).round();
    const stepMs = 50;
    final stopwatch = Stopwatch()..start();
    _fadeTimer = Timer.periodic(const Duration(milliseconds: stepMs), (timer) {
      if (_disposed || serial != _fadeSerial) {
        timer.cancel();
        stopwatch.stop();
        return;
      }
      final elapsed = stopwatch.elapsedMilliseconds;
      final progress = (elapsed / totalMs).clamp(0.0, 1.0);
      _volume = from + (target - from) * progress;
      unawaited(player.setVolume(_volume));
      if (progress >= 1) {
        timer.cancel();
        stopwatch.stop();
        if (identical(_fadeTimer, timer)) _fadeTimer = null;
        onDone?.call();
      }
    });
  }

  Future<void> _finishPauseAfterFade(PlaybackPlayer player) async {
    try {
      await player.pause();
      await _session.setActive(false);
    } catch (_) {
      // Background completion must never leak an unhandled async error.
    } finally {
      if (!_playing && !_disposed) {
        _volume = 1;
        try {
          await player.setVolume(1);
        } catch (_) {
          // Volume restoration is best-effort on a torn-down player/session.
        }
      }
    }
  }

  Future<void> _playWithFade(PlaybackPlayer player, int serial) async {
    bool isCurrent() => serial == _transportSerial && !_disposed && _playing;
    if (!_crossfadeEnabled) {
      if (!isCurrent()) return;
      _cancelFade();
      _volume = 1;
      await player.setVolume(1);
      if (!isCurrent()) return;
      await player.play();
      return;
    }
    if (!isCurrent()) return;
    _cancelFade();
    _volume = 0;
    await player.setVolume(0);
    if (!isCurrent()) return;
    await player.play();
    if (!isCurrent()) return;
    _fadeTo(player, 1);
  }

  @override
  Stream<PlaybackAudioEvent> get events => _events.stream;

  PlaybackPlayer _requirePlayer() {
    final existing = _player;
    if (existing != null) return existing;
    final created = _factory.create();
    _playerSubscription = created.events.listen((event) {
      if (event.type == PlaybackAudioEventType.position) {
        _currentPositionMs = event.positionMs;
      }
      _onPlayerEvent(event);
    });
    return _player = created;
  }

  @override
  Future<int> load({
    required Track track,
    required String requestId,
    required int queueVersion,
    int initialPositionMs = 0,
    bool playAfterLoad = false,
  }) async {
    final serial = ++_transportSerial;
    final loadSerial = ++_loadSerial;
    final needsVolumeRestore = _volume != 1 || _pauseFadePending;
    _cancelFade();
    _pauseFadePending = false;
    final player = _requirePlayer();
    final previousTrack = _currentTrack;
    final previousPositionMs = _currentPositionMs;
    final wasPlaying = _playing;
    try {
      final durationMs = await player.setTrack(track, initialPositionMs);
      if (_disposed || loadSerial != _loadSerial) {
        throw StateError('stale_request');
      }
      _currentTrack = track;
      _currentPositionMs = initialPositionMs;
      _requestId = requestId;
      _queueVersion = queueVersion;
      if (playAfterLoad) {
        if (serial == _transportSerial && !_disposed) {
          _playing = true;
          await _playWithFade(player, serial);
        }
      } else if (serial == _transportSerial && !_disposed) {
        _volume = 1;
        if (needsVolumeRestore) await player.setVolume(1);
      }
      return durationMs;
    } catch (_) {
      // A stale load belongs to a newer request, which owns the player. Only
      // the latest load may put the previous source back.
      if (_disposed) rethrow;
      if (loadSerial != _loadSerial) throw StateError('stale_request');
      if (!_disposed && loadSerial == _loadSerial && previousTrack != null) {
        try {
          await player.setTrack(previousTrack, previousPositionMs);
          _cancelFade();
          _volume = 1;
          await player.setVolume(1);
          if (!_disposed && loadSerial == _loadSerial && wasPlaying) {
            await player.play();
          }
          // The caller already moved its active requestId to this failed
          // request and kept the old queueVersion; tag the restored audio the
          // same way so progress events stay accepted instead of being
          // discarded as stale.
          if (!_disposed && loadSerial == _loadSerial) _requestId = requestId;
        } catch (_) {
          // The previous source is gone as well; the caller reports the failure.
        }
      }
      rethrow;
    }
  }

  @override
  Future<void> play(String requestId, int queueVersion) async {
    final serial = ++_transportSerial;
    final player = _player;
    if (player == null) return;
    _retag(requestId, queueVersion);
    _playing = true;
    _pauseFadePending = false;
    await _session.setActive(true);
    if (serial != _transportSerial || _disposed || !_playing) return;
    await _playWithFade(player, serial);
  }

  @override
  Future<void> pause(String requestId, int queueVersion, {bool immediate = false}) async {
    final serial = ++_transportSerial;
    final player = _player;
    if (player == null) return;
    _retag(requestId, queueVersion);
    _playing = false;
    if (immediate) {
      _cancelFade();
      _pauseFadePending = false;
      await player.pause();
      _volume = 1;
      await player.setVolume(1);
      await _session.setActive(false);
      return;
    }
    if (_crossfadeEnabled && _volume > 0) {
      // Report paused immediately; audio fades out, then really pauses.
      // A play/load in between supersedes the ramp via _fadeSerial.
      _pauseFadePending = true;
      _fadeTo(
        player,
        0,
        onDone: () async {
          if (serial != _transportSerial || _playing || _disposed || !_pauseFadePending) {
            return;
          }
          _pauseFadePending = false;
          try {
            await _finishPauseAfterFade(player);
          } catch (_) {
            // Never surface an unhandled async error from the timer callback.
          }
        },
      );
      return;
    }
    _cancelFade();
    _pauseFadePending = false;
    await player.pause();
    _volume = 1;
    await player.setVolume(1);
    await _session.setActive(false);
  }

  @override
  Future<void> seek(String requestId, int queueVersion, int positionMs) async {
    final player = _player;
    if (player == null) return;
    _retag(requestId, queueVersion);
    await player.seek(positionMs);
  }

  @override
  Future<void> retag(String requestId, int queueVersion) async {
    if (_player != null) _retag(requestId, queueVersion);
  }

  void _retag(String requestId, int queueVersion) {
    _requestId = requestId;
    _queueVersion = queueVersion;
  }

  /// There is no separate candidate to discard: a stale load releases nothing
  /// and never restores over the newer request.
  @override
  Future<void> discard(String requestId) async {}

  void _onPlayerEvent(PlaybackPlayerEvent event) {
    final track = _currentTrack;
    if (_disposed || track == null) return;
    _events.add(
      PlaybackAudioEvent(
        type: event.type,
        requestId: _requestId,
        queueVersion: _queueVersion,
        trackId: track.id,
        positionMs: event.positionMs,
        durationMs: event.durationMs,
        error: event.error,
      ),
    );
  }

  void _onSessionEvent(PlaybackAudioEventType type) {
    final track = _currentTrack;
    if (_disposed || track == null || _player == null) return;
    _events.add(
      PlaybackAudioEvent(
        type: type,
        requestId: _requestId,
        queueVersion: _queueVersion,
        trackId: track.id,
      ),
    );
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    ++_transportSerial;
    _pauseFadePending = false;
    _cancelFade();
    await _sessionSubscription.cancel();
    await _playerSubscription?.cancel();
    final player = _player;
    _player = null;
    _currentTrack = null;
    if (player != null) await player.dispose();
    await _session.setActive(false);
    await _session.dispose();
    await _events.close();
  }
}
