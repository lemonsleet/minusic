import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_service/audio_service.dart' show MediaItem;
import 'package:minusic/features/library/data/library_models.dart' hide AudioSource;
import 'package:minusic/features/player/domain/playback_audio_gateway.dart';

part 'song_transition_player.dart';

class PlaybackPlayerEvent {
  const PlaybackPlayerEvent({
    required this.type,
    this.advanced = false,
    this.positionMs = 0,
    this.durationMs = 0,
    this.error,
  });

  final bool advanced;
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

class JustAudioPlayer implements PlaylistDeck {
  JustAudioPlayer(this._player) {
    _subscriptions = [
      _player.errorStream.listen(
        (error) => _emit(PlaybackPlayerEvent(type: PlaybackAudioEventType.failure, error: error)),
      ),
      _player.currentIndexStream.listen((index) {
        if (index == 1 && _player.currentIndex == 1) {
          _emit(
            PlaybackPlayerEvent(
              type: PlaybackAudioEventType.completed,
              advanced: true,
              durationMs: _player.duration?.inMilliseconds ?? 0,
            ),
          );
        }
      }),
      _player.positionStream.listen(
        (position) => _emit(
          PlaybackPlayerEvent(
            type: PlaybackAudioEventType.position,
            positionMs: position.inMilliseconds,
          ),
        ),
      ),
      _player.durationStream.listen((duration) {
        if (duration != null && duration.inMilliseconds > 0) {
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

  AudioSource _source(Track track) {
    final artwork = track.artworkRef == null ? null : Uri.tryParse(track.artworkRef!);
    return AudioSource.uri(
      Uri.parse(track.uri),
      tag: MediaItem(
        id: track.id,
        title: track.title,
        artist: track.artistName,
        album: track.albumName,
        duration: track.durationMs == null ? null : Duration(milliseconds: track.durationMs!),
        artUri: artwork,
      ),
    );
  }

  // Keep only the active item and its immediate successor.
  @override
  Future<void> stage(Track? next) async {
    if (_player.currentIndex == 1) await _player.removeAudioSourceAt(0);
    if (_player.audioSources.length > 1) await _player.removeAudioSourceAt(1);
    if (next != null) await _player.addAudioSource(_source(next));
  }

  @override
  Future<int> setTrack(Track track, int initialPositionMs) async {
    // No timeout here: the gateway owns the load timeout so it can also
    // handle this future settling late, after the timeout already fired
    // (see JustAudioPlaybackGateway._setTrackWithLoadTimeout).
    final duration = await _player.setAudioSource(
      _source(track),
      initialPosition: Duration(milliseconds: initialPositionMs),
    );
    return duration?.inMilliseconds ?? track.durationMs ?? 0;
  }

  @override
  Future<void> play() {
    // just_audio's play() future completes when playback finishes or is
    // paused, NOT when it starts: awaiting it would hang the caller for
    // the whole track (and then misreport a start failure at the end).
    // Fire it unawaited and wait for the first playing=true instead, with
    // errors and a timeout surfaced explicitly.
    return waitForPlaybackStart(
      playingStream: _player.playingStream,
      playFuture: _player.play(),
      isPlaying: () => _player.playing,
      timeout: playStartTimeout,
      errorStream: _player.errorStream,
    );
  }

  /// How long [play] waits for playback to actually start before failing.
  static const Duration playStartTimeout = Duration(seconds: 10);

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
      session.interruptionEventStream.listen((event) {
        // Duck interruptions (e.g. a navigation prompt) only lower the
        // volume; they must not pause playback like a phone call does.
        final type = switch ((event.begin, event.type)) {
          (true, AudioInterruptionType.duck) => PlaybackAudioEventType.duckStart,
          (false, AudioInterruptionType.duck) => PlaybackAudioEventType.duckEnd,
          (true, _) => PlaybackAudioEventType.focusLost,
          (false, _) => PlaybackAudioEventType.focusRegained,
        };
        driver._events.add(type);
      }),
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

class JustAudioPlaybackGateway implements PlaybackAudioGateway, SongTransitionGateway {
  JustAudioPlaybackGateway({
    required this._factory,
    required this._session,
    this._loadTimeout = defaultLoadTimeout,
  }) {
    _sessionSubscription = _session.events.listen(_onSessionEvent);
  }

  /// How long a load waits for the platform to load a source before
  /// failing. Enforced here, not in the player, so a source that lands
  /// after the timeout can be recovered (see [_recoverLateSource]).
  /// Injectable so tests can use a short timeout with a gated fake.
  static const Duration defaultLoadTimeout = Duration(seconds: 15);

  static Future<JustAudioPlaybackGateway> create() async => JustAudioPlaybackGateway(
    factory: JustAudioPlayerFactory(),
    session: await AndroidAudioSessionDriver.create(),
  );

  SongTransition _mode = SongTransition.gapless;
  int _overlapMs = 3000;
  SongTransitionPlayer? get _mixer => switch (_player) {
    final SongTransitionPlayer player => player,
    _ => null,
  };
  void updateTransition({required SongTransition mode, required double seconds}) {
    _mode = mode;
    _overlapMs = (seconds.clamp(1, 10) * 1000).round();
    _mixer?.configure(_mode, _overlapMs);
  }

  @override
  bool get handoffPending => _mixer?.handoffPending ?? false;
  @override
  void previewNext(Track? next) => _mixer?.preview(next);

  final PlaybackPlayerFactory _factory;
  final AudioSessionDriver _session;
  final Duration _loadTimeout;
  final _events = StreamController<PlaybackAudioEvent>.broadcast(sync: true);
  late final StreamSubscription<PlaybackAudioEventType> _sessionSubscription;
  PlaybackPlayer? _player;
  StreamSubscription<PlaybackPlayerEvent>? _playerSubscription;
  Track? _currentTrack;
  Track? _loadingTrack;
  var _currentPositionMs = 0;
  var _playing = false;
  var _requestId = '';
  var _queueVersion = 0;
  var _loadSerial = 0;
  // Source-landing bookkeeping for loads that settle after their timeout:
  // every gateway setTrack call gets an id, the last one to actually land
  // on the player is recorded, and the call whose source the gateway
  // currently expects is remembered. A late landing that is neither the
  // expected source nor already overwritten by a newer landing must be
  // recovered, or the wrong track stays loaded under the current tags.
  var _sourceCallSerial = 0;
  var _lastLandedSourceCall = 0;
  var _expectedSourceCall = 0;
  var _disposed = false;
  var _ducked = false;
  Future<void> _loadChain = Future.value();
  // Identity of the committed source, written only when a load commits
  // or a restore puts a source back, and cleared on invalidation.
  // Unlike _requestId it is never rewritten by play/pause/seek/retag,
  // so a queued discard cannot be falsely superseded by a transport
  // command that merely retagged the events (wrong source left loaded).
  String? _sourceOwnerRequestId;
  // Source replaced by the latest successful load, kept so discard() can
  // put it back when that load turns out to belong to a stale request.
  Track? _previousTrack;
  var _previousPositionMs = 0;
  var _previousRequestId = '';
  var _previousQueueVersion = 0;

  // 歌曲淡入淡出 (PAGE-SETTINGS): start fade-in / pause fade-out volume
  // envelope, not dual-track crossfade mixing (docs/design DESIGN.md).
  var _crossfadeEnabled = false;
  var _crossfadeSeconds = 2.0;
  var _volume = 1.0;
  Timer? _fadeTimer;
  var _fadeSerial = 0;
  var _transportSerial = 0;
  var _pauseFadePending = false;
  // Source ownership is separate from the transport generation: play,
  // pause and device loss bump _transportSerial without producing a new
  // expected source, so they must never veto invalidating a wrong
  // source. _sourceGeneration only moves when a source is committed,
  // restored, adopted, cleared or invalidated; source changes are
  // serialized on _loadChain, so a queued load cannot commit (and move
  // it) while a discard/recovery is still running.
  var _sourceGeneration = 0;
  // Explicit play() calls only, so a restore can tell "the user pressed
  // play while I was restoring" (resume the restored source) from
  // "was playing before the failure" (stay paused, confirmed toast
  // behaviour) and from a merely queued load bumping transport serial.
  var _explicitPlaySerial = 0;
  // Last superseded play serial whose settle-time pause already ran,
  // so layered cleanup (_playWithFade + play) pauses only once.
  var _lastStaleCleanupSerial = 0;
  // Play serials that actually reached player.play() and have not
  // settled through cleanup yet; only those can land late audibly.
  final _inFlightPlaySerials = <int>{};

  double get _effectiveVolume => _ducked ? _volume * 0.2 : _volume;

  Future<void> _applyVolume(PlaybackPlayer player) => player.setVolume(_effectiveVolume);

  void updateCrossfade({required bool enabled, required double seconds}) {
    if (_crossfadeEnabled == enabled && _crossfadeSeconds == seconds) return;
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
      unawaited(_applyVolume(player));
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
      unawaited(_applyVolume(player));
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
          await _applyVolume(player);
        } catch (_) {
          // Volume restoration is best-effort on a torn-down player/session.
        }
      }
    }
  }

  /// Starts playback or throws: a play superseded by a newer transport
  /// command (pause, load, device loss) is an explicit stale failure, never
  /// a silent success the caller would report as "playing".
  Future<void> _playWithFade(PlaybackPlayer player, int serial) async {
    bool isCurrent() => serial == _transportSerial && !_disposed && _playing;
    void requireCurrent() {
      if (!isCurrent()) throw StateError('stale_request');
    }

    try {
      requireCurrent();
      _cancelFade();
      final fadeIn = _crossfadeEnabled && !(_mixer?.continuing ?? false);
      _volume = fadeIn ? 0 : 1;
      await _applyVolume(player);
      requireCurrent();
      _inFlightPlaySerials.add(serial);
      await player.play();
      // Both paths re-check the generation after the start await: a device
      // loss (or pause/load) during start must turn this into an explicit
      // stale failure, never a "playing" report on a vanished output.
      requireCurrent();
      _inFlightPlaySerials.remove(serial);
      if (fadeIn) {
        _fadeTo(player, 1);
      }
    } catch (_) {
      // A start that timed out or failed while still current must not
      // leave _playing set, the fade-in volume at 0, the session active,
      // or the underlying player free to start late on its own. A stale
      // failure only pauses a late-landed start when no newer intent
      // wants playback (see _cleanupFailedPlay).
      await _cleanupFailedPlay(player, serial);
      _inFlightPlaySerials.remove(serial);
      rethrow;
    }
  }

  /// Best-effort teardown after a failed start, only while [serial] is
  /// still the current transport generation. The pause also cancels a
  /// platform start that lands late, after the start timeout fired.
  /// No-op once cleanup already ran (or a newer command took over), so
  /// callers may layer it around [_playWithFade] safely.
  Future<void> _cleanupFailedPlay(PlaybackPlayer player, int serial) async {
    if (_disposed) return;
    if (serial != _transportSerial) {
      // Superseded (discard/invalidation/pause/device loss) while the
      // platform start was still gated: when it finally lands nobody
      // else stops it, because invalidation already issued its one
      // pause before the start landed. If no newer intent wants
      // playback, pause now that the start has settled. A pending
      // pause fade owns its own final pause, so leave that alone.
      if (!_playing &&
          !_pauseFadePending &&
          _inFlightPlaySerials.contains(serial) &&
          _lastStaleCleanupSerial != serial) {
        _lastStaleCleanupSerial = serial;
        try {
          await player.pause();
        } catch (_) {
          // Best-effort stop of a late-landed superseded start.
        }
      }
      return;
    }
    // Already cleaned up by an inner layer for this serial.
    if (!_playing) return;
    _playing = false;
    _pauseFadePending = false;
    _cancelFade();
    _volume = 1;
    try {
      await player.pause();
    } catch (_) {
      // Best-effort: the original start failure is what the caller sees.
    }
    // A newer command may have taken over during the pause; do not tear
    // down its volume or session.
    if (serial != _transportSerial || _disposed || _playing) return;
    try {
      await _applyVolume(player);
    } catch (_) {
      // Volume restoration is best-effort on a torn-down player.
    }
    if (serial != _transportSerial || _disposed || _playing) return;
    try {
      await _session.setActive(false);
    } catch (_) {
      // Releasing audio focus is best-effort after a failed start.
    }
  }

  /// Marks the loaded source unusable after a restore failed while the
  /// player still holds a different (wrong) source: forget the current
  /// track so a later play() fails explicitly instead of playing the
  /// wrong source under the expected tags, stop it even if a concurrent
  /// play already started it, release the session, and notify listeners
  /// with a failure event tagged for [notifyTrack] (the track the
  /// controller still shows) so it can mark itself error/needs-reload
  /// instead of silently dropping later events for a cleared track.
  ///
  /// Guarded only by source ownership ([generation]), never by the
  /// transport serial: play/pause/device-loss during a gated restore
  /// produce no new expected source and must not skip the clear. A
  /// newer source committed in the meantime (generation moved) is left
  /// alone. Returns whether this call invalidated the source.
  Future<bool> _invalidateSource(
    PlaybackPlayer player, {
    required int generation,
    Track? notifyTrack,
    Object? cause,
  }) async {
    if (_disposed || generation != _sourceGeneration) return false;
    final notify = notifyTrack ?? _currentTrack;
    _sourceGeneration++;
    // Any in-flight play of this source is now stale; its settle-time
    // cleanup pauses it if it lands after the pause below.
    ++_transportSerial;
    _currentTrack = null;
    _sourceOwnerRequestId = null;
    _previousTrack = null;
    _expectedSourceCall = 0;
    _playing = false;
    _pauseFadePending = false;
    _cancelFade();
    _volume = 1;
    if (notify != null && !_events.isClosed) {
      _events.add(
        PlaybackAudioEvent(
          type: PlaybackAudioEventType.failure,
          requestId: _requestId,
          queueVersion: _queueVersion,
          trackId: notify.id,
          error: PlaybackSourceInvalidatedException(cause),
        ),
      );
    }
    try {
      await player.pause();
    } catch (_) {
      // Best-effort stop of the wrong source.
    }
    // A play that started the wrong source during the pause above, or
    // any newer explicit play, must not survive invalidation: the
    // source it would play is not the expected one. (A queued load is
    // unaffected; it commits its own source when its turn comes.)
    if (_playing) {
      _playing = false;
      try {
        await player.pause();
      } catch (_) {
        // Best-effort stop of the wrong source.
      }
    }
    if (_disposed || _playing) return true;
    try {
      await _applyVolume(player);
    } catch (_) {
      // Volume restoration is best-effort on a torn-down player.
    }
    if (_disposed || _playing) return true;
    try {
      await _session.setActive(false);
    } catch (_) {
      // Releasing audio focus is best-effort here.
    }
    return true;
  }

  @override
  Stream<PlaybackAudioEvent> get events => _events.stream;

  PlaybackPlayer _requirePlayer() {
    final existing = _player;
    if (existing != null) return existing;
    final deck = _factory.create();
    final created = deck is PlaylistDeck
        ? (SongTransitionPlayer(deck, _factory)..configure(_mode, _overlapMs))
        : deck;
    _playerSubscription = created.events.listen((event) {
      if (event.type == PlaybackAudioEventType.position) {
        _currentPositionMs = event.positionMs;
      }
      _onPlayerEvent(event);
    });
    return _player = created;
  }

  /// Loads [track] on [player] under the gateway load timeout, returning
  /// the duration and this call's source id (committed to
  /// [_expectedSourceCall] by the caller on success).
  ///
  /// The timeout does not cancel the underlying platform load: it may
  /// still land afterwards and overwrite whatever source the failure
  /// handling restored. So on timeout a settle handler is attached; a
  /// late landing is recovered by [_recoverLateSource]. [isRestore]
  /// marks calls that put the expected source back, whose late landing
  /// is the desired source rather than a wrong one.
  Future<(int, int)> _setTrackWithLoadTimeout(
    PlaybackPlayer player,
    Track track,
    int positionMs, {
    bool isRestore = false,
  }) async {
    final callId = ++_sourceCallSerial;
    final future = player.setTrack(track, positionMs);
    unawaited(
      future.then((_) {
        _lastLandedSourceCall = callId;
      }, onError: (Object _) {}),
    );
    try {
      final durationMs = await future.timeout(_loadTimeout);
      return (durationMs, callId);
    } on TimeoutException {
      unawaited(
        future.then(
          (_) => _scheduleLateSourceRecovery(callId, track, isRestore: isRestore),
          onError: (Object _) {},
        ),
      );
      rethrow;
    }
  }

  /// Queues late-source recovery on the load chain so it never races a
  /// load/discard already in flight, and later loads wait for it.
  void _scheduleLateSourceRecovery(int callId, Track track, {required bool isRestore}) {
    if (_disposed) return;
    final result = _loadChain.then((_) => _recoverLateSource(callId, track, isRestore: isRestore));
    _loadChain = result.then<void>((_) {}, onError: (Object _) {});
  }

  /// A timed-out load landed late. If a newer source already landed after
  /// it, the platform holds the right source and there is nothing to do.
  /// Otherwise the late source is what the player now holds, under tags
  /// that belong to [_currentTrack]: put the expected source back (or
  /// pause when there is none) so the wrong track cannot play, or keep
  /// playing, under the current request. Runs on the load chain, so a
  /// newer load can only queue behind it, never commit mid-recovery;
  /// play/pause/device-loss may intervene and are matched by transport
  /// state, but they never veto invalidating a wrong source.
  Future<void> _recoverLateSource(int callId, Track track, {required bool isRestore}) async {
    if (_disposed || _lastLandedSourceCall != callId || _expectedSourceCall == callId) {
      return;
    }
    final player = _player;
    if (player == null) return;
    final generation = _sourceGeneration;
    final expected = _currentTrack;
    try {
      if (expected == null) {
        // No expected source (e.g. a restore already timed out and
        // invalidated): the late landing must stay silent and must not
        // auto-resume, even if a concurrent play started it.
        _playing = false;
        _pauseFadePending = false;
        _cancelFade();
        _volume = 1;
        try {
          await player.pause();
        } catch (_) {
          // Best-effort: nothing is expected to be audible.
        }
        if (_disposed || _playing) return;
        try {
          await _applyVolume(player);
        } catch (_) {
          // Volume restoration is best-effort on a torn-down player.
        }
        if (_disposed || _playing) return;
        try {
          await _session.setActive(false);
        } catch (_) {
          // Releasing audio focus is best-effort here.
        }
        return;
      }
      if (isRestore && track.id == expected.id) {
        // The expected source itself landed late; adopt it and match the
        // transport state instead of reloading it.
        _sourceGeneration++;
        _expectedSourceCall = callId;
        await _matchTransportAfterRestore(player, resumeIfPlaying: true);
        return;
      }
      final int restoreCallId;
      try {
        (_, restoreCallId) = await _setTrackWithLoadTimeout(
          player,
          expected,
          _currentPositionMs,
          isRestore: true,
        );
      } catch (error) {
        // The expected source could not be put back and the player
        // still holds the late (wrong) source. Invalidate it even
        // when paused, and even if play/pause/device-loss intervened
        // during the gated restore: otherwise a later play() would
        // play the wrong track under the expected tags. (A restore
        // that timed out also lands here; its late landing then finds
        // no expected source and is paused by the branch above.)
        await _invalidateSource(
          player,
          generation: generation,
          notifyTrack: expected,
          cause: error,
        );
        return;
      }
      if (_disposed) return;
      _sourceGeneration++;
      _expectedSourceCall = restoreCallId;
      await _matchTransportAfterRestore(player, resumeIfPlaying: true);
    } catch (_) {
      // Recovery is background best-effort and must never leak an
      // unhandled error. Reaching here means the expected source is
      // loaded (or was adopted) and only resuming/applying state
      // failed, so the source stays valid and a retry play() can use
      // it; a failed restore setTrack is handled separately above and
      // invalidates the wrong source. _playWithFade already cleaned
      // up a failed resume; if still marked playing, stop rather than
      // leave it audible under a failed state.
      if (!_disposed && _playing) {
        _playing = false;
        _pauseFadePending = false;
        _cancelFade();
        _volume = 1;
        try {
          await player.pause();
        } catch (_) {
          // Best-effort stop after a failed resume.
        }
        if (_disposed || _playing) return;
        try {
          await _applyVolume(player);
        } catch (_) {
          // Volume restoration is best-effort on a torn-down player.
        }
        if (_disposed || _playing) return;
        try {
          await _session.setActive(false);
        } catch (_) {
          // Releasing audio focus is best-effort here.
        }
      }
    }
  }

  /// After the expected/previous source is back on the player, match
  /// the current transport intent: resume it when [resumeIfPlaying]
  /// and playback is (still, or newly explicitly) wanted, otherwise
  /// keep it paused and release the session. Uses the transport serial
  /// current at settle time, so a play/pause that intervened during a
  /// gated restore is honoured instead of being treated as stale.
  Future<void> _matchTransportAfterRestore(
    PlaybackPlayer player, {
    required bool resumeIfPlaying,
  }) async {
    if (_disposed) return;
    if (resumeIfPlaying && _playing) {
      await _session.setActive(true);
      if (_disposed || !_playing) return;
      await _playWithFade(player, _transportSerial);
      return;
    }
    _playing = false;
    _pauseFadePending = false;
    _cancelFade();
    _volume = 1;
    try {
      await player.pause();
    } catch (_) {
      // Best-effort stop; the restored source stays paused.
    }
    if (_disposed || _playing) return;
    try {
      await _applyVolume(player);
    } catch (_) {
      // Volume restoration is best-effort on a torn-down player.
    }
    if (_disposed || _playing) return;
    try {
      await _session.setActive(false);
    } catch (_) {
      // Releasing audio focus is best-effort here.
    }
  }

  @override
  Future<int> load({
    required Track track,
    required String requestId,
    required int queueVersion,
    int initialPositionMs = 0,
    bool playAfterLoad = false,
  }) {
    final serial = ++_transportSerial;
    final loadSerial = ++_loadSerial;
    // Capture at enqueue, not execution: an explicit play pressed
    // while this load waits on the chain must still resume a restored
    // previous source instead of leaving it paused.
    final explicitPlayAtEnqueue = _explicitPlaySerial;
    // Serialize source changes on the single player: two concurrent
    // setTrack calls could otherwise finish out of order and leave the
    // stale track loaded under the newer request's tags.
    final result = _loadChain.then(
      (_) => _loadNow(
        track: track,
        requestId: requestId,
        queueVersion: queueVersion,
        initialPositionMs: initialPositionMs,
        playAfterLoad: playAfterLoad,
        serial: serial,
        loadSerial: loadSerial,
        explicitPlayAtStart: explicitPlayAtEnqueue,
      ),
    );
    _loadChain = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<int> _loadNow({
    required Track track,
    required String requestId,
    required int queueVersion,
    required int initialPositionMs,
    required bool playAfterLoad,
    required int serial,
    required int loadSerial,
    required int explicitPlayAtStart,
  }) async {
    if (_disposed) throw StateError('stale_request');
    final needsVolumeRestore = _volume != 1 || _pauseFadePending;
    _cancelFade();
    _pauseFadePending = false;
    final player = _requirePlayer();
    final previousTrack = _currentTrack;
    final previousPositionMs = _currentPositionMs;
    // The previous source's identity, not the mutable event tag a
    // transport command may have rewritten since it committed.
    final previousRequestId = _sourceOwnerRequestId ?? _requestId;
    final previousQueueVersion = _queueVersion;
    _loadingTrack = track;
    try {
      final int durationMs;
      final int sourceCall;
      try {
        final loaded = await _setTrackWithLoadTimeout(player, track, initialPositionMs);
        durationMs = loaded.$1;
        sourceCall = loaded.$2;
      } finally {
        _loadingTrack = null;
      }
      if (_disposed || loadSerial != _loadSerial) {
        throw StateError('stale_request');
      }
      _previousTrack = previousTrack;
      _previousPositionMs = previousPositionMs;
      _previousRequestId = previousRequestId;
      _previousQueueVersion = previousQueueVersion;
      _sourceGeneration++;
      _expectedSourceCall = sourceCall;
      _sourceOwnerRequestId = requestId;
      _currentTrack = track;
      _currentPositionMs = initialPositionMs;
      _requestId = requestId;
      _queueVersion = queueVersion;
      if (playAfterLoad) {
        if (serial != _transportSerial || _disposed) {
          throw StateError('stale_request');
        }
        _playing = true;
        await _playWithFade(player, serial);
      } else if (serial == _transportSerial && !_disposed) {
        _volume = 1;
        if (needsVolumeRestore) await _applyVolume(player);
      }
      return durationMs;
    } catch (error) {
      // A stale load belongs to a newer queued load, which owns the
      // player next on the chain. Only the latest load may put the
      // previous source back. Play/pause/device-loss intervening do
      // not make this load stale for source purposes: they produce no
      // new expected source.
      if (_disposed) rethrow;
      if (loadSerial != _loadSerial) throw StateError('stale_request');
      if (previousTrack != null) {
        final generationBeforeRestore = _sourceGeneration;
        final int restoreCall;
        try {
          (_, restoreCall) = await _setTrackWithLoadTimeout(
            player,
            previousTrack,
            previousPositionMs,
            isRestore: true,
          );
        } catch (restoreError) {
          // Double failure: neither the requested nor the previous
          // source is usable. Invalidate whatever wrong source the
          // player holds (stopping a concurrent play of it), notify
          // listeners, and throw a distinct type so the caller reports
          // decode_failed/needs-reload, never restored-paused. A
          // restore that timed out lands late into no expected source
          // and is paused by late-source recovery, never auto-resumed.
          await _invalidateSource(
            player,
            generation: generationBeforeRestore,
            notifyTrack: previousTrack,
            cause: restoreError,
          );
          throw PlaybackRestoreFailedException(originalError: error, restoreError: restoreError);
        }
        _sourceGeneration++;
        _expectedSourceCall = restoreCall;
        _sourceOwnerRequestId = previousRequestId;
        _previousTrack = null;
        _currentTrack = previousTrack;
        _currentPositionMs = previousPositionMs;
        // Tag the restored audio with the request that was playing it
        // before this failed load, so its position/completed events
        // keep flowing to the still-current track instead of being
        // dropped under the failed request's id. An explicit play that
        // intervened already retagged it; keep that newer tag.
        if (_explicitPlaySerial == explicitPlayAtStart) {
          _requestId = previousRequestId;
          _queueVersion = previousQueueVersion;
        }
        // Maintainer-confirmed: after a failed load the previous
        // source is restored but stays paused, never auto-resumed;
        // the caller toasts that playback failed and was restored
        // paused. Only an explicit play pressed during the load/
        // restore resumes the restored source.
        try {
          await _matchTransportAfterRestore(
            player,
            resumeIfPlaying: _explicitPlaySerial != explicitPlayAtStart,
          );
        } catch (_) {
          // Resuming the restored source failed; it stays valid and
          // paused for a retry, and the original load error is what
          // the caller sees.
        }
      } else if (_currentTrack != null) {
        // The new source committed but starting it failed and there is
        // no previous source to restore: clear it explicitly.
        await _invalidateSource(
          player,
          generation: _sourceGeneration,
          notifyTrack: track,
          cause: error,
        );
      } else {
        // No previous and no current source (e.g. invalidated while
        // this load was queued): nothing was restored, so surface the
        // invalidation type wrapping the original error. Rethrowing
        // the plain error would make the caller report restored-paused
        // and toggle would loop on a source that does not exist.
        _sourceGeneration++;
        _expectedSourceCall = 0;
        _currentTrack = null;
        _sourceOwnerRequestId = null;
        _previousTrack = null;
        _playing = false;
        throw PlaybackSourceInvalidatedException(error);
      }
      rethrow;
    } finally {
      _loadingTrack = null;
    }
  }

  @override
  Future<void> play(String requestId, int queueVersion) async {
    final serial = ++_transportSerial;
    _explicitPlaySerial++;
    final player = _player;
    if (player == null || _currentTrack == null) {
      throw StateError('no_audio_loaded');
    }
    _retag(requestId, queueVersion);
    _playing = true;
    _pauseFadePending = false;
    try {
      await _session.setActive(true);
      if (serial != _transportSerial || _disposed || !_playing) {
        throw StateError('stale_request');
      }
      await _playWithFade(player, serial);
    } catch (_) {
      // Session activation failing before _playWithFade gets the same
      // cleanup; after _playWithFade already cleaned up this is a no-op.
      await _cleanupFailedPlay(player, serial);
      rethrow;
    }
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
      // A newer play/load superseded this pause while it was in flight;
      // do not tear down its session or volume.
      if (serial != _transportSerial || _disposed) return;
      _volume = 1;
      await _applyVolume(player);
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
    if (serial != _transportSerial || _disposed) return;
    _volume = 1;
    await _applyVolume(player);
    await _session.setActive(false);
  }

  @override
  Future<void> seek(String requestId, int queueVersion, int positionMs) async {
    final player = _player;
    if (player == null) return;
    _retag(requestId, queueVersion);
    await player.seek(positionMs);
    _currentPositionMs = positionMs;
  }

  @override
  Future<void> retag(String requestId, int queueVersion) async {
    if (_player != null) _retag(requestId, queueVersion);
  }

  void _retag(String requestId, int queueVersion) {
    _requestId = requestId;
    _queueVersion = queueVersion;
  }

  /// Drops a load that finished after its request was superseded (or
  /// whose start failed): the source it replaced goes back at its last
  /// position, paused, so a later failure cannot strand the listener
  /// with the discarded track loaded. Returns [PlaybackDiscardResult]
  /// distinguishing restored/cleared from superseded (a newer load
  /// owns the player); a restore that itself fails invalidates the
  /// wrong source and throws [PlaybackRestoreFailedException], so the
  /// caller cannot toast restored-paused for a double failure.
  /// Serialized on the load chain: a newer load queues behind it.
  @override
  Future<PlaybackDiscardResult> discard(String requestId) {
    // Capture at enqueue like load(): an explicit play pressed while
    // the discard waits on the chain resumes the restored source.
    final explicitPlayAtEnqueue = _explicitPlaySerial;
    final result = _loadChain.then(
      (_) => _discardNow(requestId, explicitPlayAtStart: explicitPlayAtEnqueue),
    );
    _loadChain = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<PlaybackDiscardResult> _discardNow(
    String requestId, {
    required int explicitPlayAtStart,
  }) async {
    // Compare the committed-source identity, not the mutable event
    // tag: play/pause/seek/retag of the previous request while this
    // discard was queued must not falsely supersede it and leave the
    // discarded (wrong) source loaded and playable.
    if (_disposed || _sourceOwnerRequestId != requestId) {
      return PlaybackDiscardResult.superseded;
    }
    final player = _player;
    if (player == null) return PlaybackDiscardResult.superseded;
    ++_transportSerial;
    final generation = _sourceGeneration;
    _cancelFade();
    _pauseFadePending = false;
    final previousTrack = _previousTrack;
    if (previousTrack == null) {
      _sourceGeneration++;
      _expectedSourceCall = 0;
      _playing = false;
      _currentTrack = null;
      _sourceOwnerRequestId = null;
      _volume = 1;
      try {
        await player.pause();
      } catch (_) {
        // Best-effort stop of the discarded source.
      }
      if (!_disposed && !_playing) {
        try {
          await _applyVolume(player);
          await _session.setActive(false);
        } catch (_) {
          // Best-effort teardown after clearing the source.
        }
      }
      return PlaybackDiscardResult.cleared;
    }
    // Go through the load timeout like every other source change: a
    // hung restore must not hang the load chain forever. A timeout or
    // failure invalidates the source (the player may still hold the
    // discarded track, possibly started by a concurrent play) and
    // surfaces explicitly; the restore landing late is then paused by
    // late-source recovery, and later loads queued on the chain can
    // proceed without reviving the discarded source.
    final int callId;
    try {
      (_, callId) = await _setTrackWithLoadTimeout(
        player,
        previousTrack,
        _previousPositionMs,
        isRestore: true,
      );
    } catch (restoreError) {
      _previousTrack = null;
      await _invalidateSource(
        player,
        generation: generation,
        notifyTrack: previousTrack,
        cause: restoreError,
      );
      throw PlaybackRestoreFailedException(
        originalError: StateError('discarded_load'),
        restoreError: restoreError,
      );
    }
    _sourceGeneration++;
    _expectedSourceCall = callId;
    _sourceOwnerRequestId = _previousRequestId;
    _currentTrack = previousTrack;
    _currentPositionMs = _previousPositionMs;
    if (_explicitPlaySerial == explicitPlayAtStart) {
      _requestId = _previousRequestId;
      _queueVersion = _previousQueueVersion;
    }
    // Same confirmed behaviour as a failed load: the restored previous
    // source stays paused instead of auto-resuming (start failure of
    // the discarded track is toasted by the caller as restored-paused).
    // Only an explicit play pressed during the discard resumes it.
    _previousTrack = null;
    try {
      await _matchTransportAfterRestore(
        player,
        resumeIfPlaying: _explicitPlaySerial != explicitPlayAtStart,
      );
    } catch (_) {
      // Resuming the restored source failed; it stays valid and paused
      // for a retry. Discard itself restored the source.
    }
    return PlaybackDiscardResult.restored;
  }

  void _onPlayerEvent(PlaybackPlayerEvent event) {
    final track = _loadingTrack ?? _currentTrack;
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

  Future<void> _ignoreErrors(Future<void> future) async {
    try {
      await future;
    } catch (_) {
      // Session teardown is best-effort; the event itself is what matters.
    }
  }

  void _onSessionEvent(PlaybackAudioEventType type) {
    if (_disposed) return;
    switch (type) {
      case PlaybackAudioEventType.deviceLost:
        // Output vanished (headphones unplugged): stop now, before any
        // pending play can start on the loudspeaker. Bumping the transport
        // serial turns an in-flight play into an explicit stale failure.
        ++_transportSerial;
        _playing = false;
        _cancelFade();
        _pauseFadePending = false;
        final player = _player;
        if (player != null) {
          unawaited(_ignoreErrors(player.pause()));
          unawaited(_ignoreErrors(_session.setActive(false)));
        }
      case PlaybackAudioEventType.duckStart:
        _ducked = true;
        final player = _player;
        if (player != null) unawaited(_ignoreErrors(_applyVolume(player)));
      case PlaybackAudioEventType.duckEnd:
        _ducked = false;
        final player = _player;
        if (player != null) unawaited(_ignoreErrors(_applyVolume(player)));
      default:
        break;
    }
    _events.add(
      PlaybackAudioEvent(
        type: type,
        requestId: _requestId,
        queueVersion: _queueVersion,
        trackId: _currentTrack?.id ?? '',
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
    _sourceOwnerRequestId = null;
    _previousTrack = null;
    if (player != null) await player.dispose();
    await _session.setActive(false);
    await _session.dispose();
    await _events.close();
  }
}

/// Waits until playback has actually started.
///
/// [playFuture] is just_audio's `play()` future: it completes when
/// playback finishes or pauses, so it must never be awaited as a start
/// signal. Start is the first `true` on [playingStream] (or [isPlaying]
/// already true). A [playFuture] that completes or errors before start,
/// a stream error, or [timeout] elapsing all fail explicitly instead of
/// hanging or silently succeeding.
Future<void> waitForPlaybackStart({
  required Stream<bool> playingStream,
  required Future<void> playFuture,
  required bool Function() isPlaying,
  required Duration timeout,
  Stream<Object?>? errorStream,
}) async {
  final started = Completer<void>();
  Timer? confirmTimer;
  // A decoder can report playWhenReady=true while failing to decode its
  // source (e.g. encrypted audio): never trust an already-true playing
  // flag without a brief window that surfaces a platform decode error.
  if (isPlaying()) {
    confirmTimer = Timer(const Duration(milliseconds: 120), () {
      if (!started.isCompleted) started.complete();
    });
  }
  final subscription = playingStream.listen(
    (playing) {
      if (playing && !started.isCompleted && confirmTimer == null) {
        started.complete();
      }
    },
    onError: (Object error, StackTrace stackTrace) {
      if (!started.isCompleted) started.completeError(error, stackTrace);
    },
  );
  final errorSubscription = errorStream?.listen((error) {
    if (!started.isCompleted) started.completeError(error ?? StateError('playback_failed'));
  });
  unawaited(
    playFuture.then(
      (_) {
        if (!started.isCompleted && isPlaying() && confirmTimer == null) {
          started.complete();
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!started.isCompleted) started.completeError(error, stackTrace);
      },
    ),
  );
  try {
    await started.future.timeout(
      timeout,
      onTimeout: () => throw StateError('playback_start_timeout'),
    );
  } finally {
    confirmTimer?.cancel();
    await subscription.cancel();
    await errorSubscription?.cancel();
  }
}
