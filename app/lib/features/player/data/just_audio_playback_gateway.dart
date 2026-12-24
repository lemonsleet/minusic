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

class _BoundPlayer {
  _BoundPlayer(this.player, this.trackId, this.requestId, this.queueVersion);

  final PlaybackPlayer player;
  final String trackId;
  String requestId;
  int queueVersion;
  StreamSubscription<PlaybackPlayerEvent>? subscription;
}

class JustAudioPlaybackGateway implements PlaybackAudioGateway {
  JustAudioPlaybackGateway({
    required PlaybackPlayerFactory factory,
    required AudioSessionDriver session,
  }) : _factory = factory,
       _session = session {
    _sessionSubscription = _session.events.listen(_onSessionEvent);
  }

  static Future<JustAudioPlaybackGateway> create() async => JustAudioPlaybackGateway(
    factory: JustAudioPlayerFactory(),
    session: await AndroidAudioSessionDriver.create(),
  );

  final PlaybackPlayerFactory _factory;
  final AudioSessionDriver _session;
  final _events = StreamController<PlaybackAudioEvent>.broadcast(sync: true);
  late final StreamSubscription<PlaybackAudioEventType> _sessionSubscription;
  _BoundPlayer? _active;
  _BoundPlayer? _pending;
  var _disposed = false;

  @override
  Stream<PlaybackAudioEvent> get events => _events.stream;

  @override
  Future<int> load({
    required Track track,
    required String requestId,
    required int queueVersion,
    int initialPositionMs = 0,
    bool playAfterLoad = false,
  }) async {
    final previousPending = _pending;
    _pending = null;
    if (previousPending != null) await previousPending.player.dispose();
    final bound = _BoundPlayer(_factory.create(), track.id, requestId, queueVersion);
    bound.subscription = bound.player.events.listen((event) => _onPlayerEvent(bound, event));
    _pending = bound;
    try {
      final duration = await bound.player.setTrack(track, initialPositionMs);
      if (_disposed || !identical(_pending, bound)) {
        await bound.player.dispose();
        throw StateError('stale_request');
      }
      final previous = _active;
      if (previous != null) {
        await previous.player.pause();
        if (_disposed || !identical(_pending, bound)) {
          await previous.player.play();
          await bound.player.dispose();
          throw StateError('stale_request');
        }
      }
      _active = bound;
      if (identical(_pending, bound)) _pending = null;
      if (previous != null) {
        unawaited(previous.player.dispose().catchError((Object _) {}));
      }
      if (playAfterLoad) await bound.player.play();
      return duration;
    } catch (_) {
      if (identical(_pending, bound)) _pending = null;
      await bound.player.dispose();
      rethrow;
    }
  }

  @override
  Future<void> play(String requestId, int queueVersion) async {
    final active = _active;
    if (active == null) return;
    _retag(active, requestId, queueVersion);
    await _session.setActive(true);
    await active.player.play();
  }

  @override
  Future<void> pause(String requestId, int queueVersion) async {
    final active = _active;
    if (active == null) return;
    _retag(active, requestId, queueVersion);
    await active.player.pause();
    await _session.setActive(false);
  }

  @override
  Future<void> seek(String requestId, int queueVersion, int positionMs) async {
    final active = _active;
    if (active == null) return;
    _retag(active, requestId, queueVersion);
    await active.player.seek(positionMs);
  }

  @override
  Future<void> retag(String requestId, int queueVersion) async {
    final active = _active;
    if (active != null) _retag(active, requestId, queueVersion);
  }

  void _retag(_BoundPlayer active, String requestId, int queueVersion) {
    active.requestId = requestId;
    active.queueVersion = queueVersion;
  }

  @override
  Future<void> discard(String requestId) async {
    final pending = _pending;
    if (pending == null || pending.requestId != requestId) return;
    _pending = null;
    await pending.player.dispose();
  }

  void _onPlayerEvent(_BoundPlayer bound, PlaybackPlayerEvent event) {
    if (_disposed || (!identical(bound, _active) && !identical(bound, _pending))) return;
    _events.add(
      PlaybackAudioEvent(
        type: event.type,
        requestId: bound.requestId,
        queueVersion: bound.queueVersion,
        trackId: bound.trackId,
        positionMs: event.positionMs,
        durationMs: event.durationMs,
        error: event.error,
      ),
    );
  }

  void _onSessionEvent(PlaybackAudioEventType type) {
    final active = _active;
    if (active == null || _disposed) return;
    _events.add(
      PlaybackAudioEvent(
        type: type,
        requestId: active.requestId,
        queueVersion: active.queueVersion,
        trackId: active.trackId,
      ),
    );
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _sessionSubscription.cancel();
    final active = _active;
    final pending = _pending;
    _active = null;
    _pending = null;
    if (active != null) await active.player.dispose();
    if (pending != null) await pending.player.dispose();
    await _session.setActive(false);
    await _session.dispose();
    await _events.close();
  }
}
