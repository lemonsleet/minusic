import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_engine.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/domain/playback_start_order.dart';
import 'package:minusic/features/player/ui/player_disc_flight.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/shared/widgets/floating_nav_bar.dart';

const _playerEntryCurve = Cubic(0.23, 1, 0.32, 1);

/// Last shell branch the user was on, so a bare `/player` navigation returns
/// to that branch instead of always landing in /library (wrong-branch back).
class LastBranchController extends Notifier<String> {
  @override
  String build() => '/library';
  void update(String branch) {
    if (state != branch) state = branch;
  }
}

final lastBranchProvider = NotifierProvider<LastBranchController, String>(LastBranchController.new);

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell, required this.location});

  final StatefulNavigationShell shell;
  final String location;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> with SingleTickerProviderStateMixin {
  final _stackKey = GlobalKey();
  late final AnimationController _discFlightController;
  var _serial = 0;
  var _openingPlayer = false;
  var _startingAllMusic = false;
  var _discFlying = false;
  var _flightStarted = false;

  @override
  void initState() {
    super.initState();
    _discFlightController = AnimationController(vsync: this, duration: playerDiscFlightDuration)
      ..addStatusListener(_onFlightStatus);
  }

  @override
  void dispose() {
    _discFlightController.dispose();
    super.dispose();
  }

  String _request(String prefix) => 'shell-$prefix-${++_serial}';

  void _onFlightStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _finishDiscFlight();
    });
  }

  void _beginDiscFlight() {
    _discFlightController.stop();
    _discFlightController.value = 0;
    _flightStarted = false;
    ref.read(playerDiscFlightProvider.notifier).begin();
    setState(() => _discFlying = true);
    // Watchdog: if the player disc anchor is never measured (route failed,
    // disc not laid out), do not latch _discFlying/_openingPlayer forever;
    // the real disc must reappear and the mini disc must stay tappable.
    final epoch = ref.read(playerDiscFlightProvider).epoch;
    Future<void>.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      final flight = ref.read(playerDiscFlightProvider);
      if (_discFlying && flight.epoch == epoch && flight.destinationRect == null) {
        _finishDiscFlight();
        _openingPlayer = false;
      }
    });
  }

  void _finishDiscFlight() {
    _discFlightController.stop();
    if (mounted && _discFlying) setState(() => _discFlying = false);
    ref.read(playerDiscFlightProvider.notifier).end();
    _discFlightController.value = 0;
    _flightStarted = false;
  }

  /// Cold start from the mini vinyl: all music in library order, with a
  /// random lead track for shuffle so every track stays reachable.
  Future<void> _startAllMusic(PlaybackEngine engine) async {
    if (_startingAllMusic) return;
    _startingAllMusic = true;
    try {
      final tracks = await ref
          .read(libraryRepositoryProvider)
          .loadTracks(const TrackQuery(limit: 100000));
      if (!mounted || tracks.isEmpty) return;
      // TOCTOU recheck: while loading, another action may have started
      // playback or set a current track; never stomp it with all-music.
      final now = engine.snapshot;
      if (now.currentTrackId != null ||
          now.status == PlaybackStatus.playing ||
          now.status == PlaybackStatus.loading ||
          now.status == PlaybackStatus.seeking) {
        return;
      }
      // Let the disc-flight first frame render before O(n) ordering/queue
      // building on a large library blocks the animation.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final rechecked = engine.snapshot;
      if (rechecked.currentTrackId != null ||
          rechecked.status == PlaybackStatus.playing ||
          rechecked.status == PlaybackStatus.loading) {
        return;
      }
      final ordered = orderAllMusicForMode(tracks, rechecked.mode);
      if (ordered.isEmpty) return;
      final snapshot = await engine.playTracks(_request('play-all'), ordered, ordered.first.id);
      if (snapshot.error != null && mounted) {
        ref
            .read(undoControllerProvider.notifier)
            .pushMessage(
              playbackErrorMessage(AppLocalizations.of(context)!, snapshot.error),
              tone: UndoTone.warning,
            );
      }
    } finally {
      _startingAllMusic = false;
    }
  }

  /// Non-player tap must actually start music when it is not playing:
  /// paused/error with a current track resumes it; no current track starts all
  /// music in the active playback mode; already playing/loading is left alone.
  Future<void> _ensurePlaybackStarted() async {
    try {
      final engine = await ref.read(playbackEngineProvider.future);
      final snapshot = engine.snapshot;
      if (snapshot.status == PlaybackStatus.playing ||
          snapshot.status == PlaybackStatus.loading ||
          snapshot.status == PlaybackStatus.seeking) {
        return;
      }
      if (snapshot.currentTrackId != null) {
        // togglePlayPause is not idempotent: recheck after the await above
        // so a track that started meanwhile is not paused by this tap.
        final now = engine.snapshot;
        if (now.status == PlaybackStatus.playing ||
            now.status == PlaybackStatus.loading ||
            now.status == PlaybackStatus.seeking ||
            now.currentTrackId != snapshot.currentTrackId) {
          return;
        }
        await engine.togglePlayPause(_request('resume'));
      } else {
        await _startAllMusic(engine);
      }
    } catch (_) {
      // PlaybackController reports decode/load failures through its snapshot;
      // a provider/plugin failure must not crash navigation.
    }
  }

  /// Any page other than the player opens Now Playing without pausing a
  /// playing track. When not playing, playback starts/resumes concurrently.
  void _openPlayerFromNav() {
    if (_openingPlayer) return;
    _openingPlayer = true;
    final prefix = widget.location.startsWith('/mine') ? '/mine' : '/library';
    final animate = !MediaQuery.disableAnimationsOf(context);
    if (animate) _beginDiscFlight();
    Future<void> open() async {
      try {
        unawaited(_ensurePlaybackStarted());
        if (!mounted) return;
        await context.push('$prefix/player');
      } catch (_) {
        // A failed push or disposed route must not leave the guard latched.
      } finally {
        if (mounted) {
          _openingPlayer = false;
          if (_discFlying) _finishDiscFlight();
        }
      }
    }

    unawaited(open());
  }

  @override
  Widget build(BuildContext context) {
    final engine = ref.watch(playbackEngineProvider).value;
    final snapshot =
        ref.watch(playbackSnapshotProvider).value ?? engine?.snapshot ?? const PlaybackSnapshot();
    final flight = ref.watch(playerDiscFlightProvider);
    final engineTrack = engine?.currentTrack;
    final track = engineTrack == null
        ? null
        : (ref.watch(liveTrackProvider(engineTrack.id)).value ?? engineTrack);
    final location = widget.location;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref
            .read(lastBranchProvider.notifier)
            .update(location.startsWith('/mine') ? '/mine' : '/library');
      }
    });
    final inPlayer = location.endsWith('/player');
    final root = location == '/library' || location == '/mine';
    final mode = inPlayer ? NavMode.player : (root ? NavMode.tabbar : NavMode.fab);
    final inSettings = location.endsWith('/settings');
    final hasTrack = snapshot.currentTrackId != null;
    final isPlaying = snapshot.status == PlaybackStatus.playing;
    final isLoading =
        snapshot.status == PlaybackStatus.loading || snapshot.status == PlaybackStatus.seeking;
    final isUnavailable =
        snapshot.status == PlaybackStatus.error || snapshot.status == PlaybackStatus.deviceLost;
    if (_discFlying &&
        !_flightStarted &&
        flight.destinationRect != null &&
        !_discFlightController.isAnimating) {
      _flightStarted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _discFlying && !_discFlightController.isAnimating) {
          _discFlightController.forward(from: 0);
        }
      });
    }

    return Scaffold(
      extendBody: true,
      body: Stack(
        key: _stackKey,
        children: [
          Positioned.fill(child: widget.shell),
          // MOTION.md 设置页小唱片显隐: 140ms opacity, hidden side is
          // non-focusable / non-tappable / excluded from semantics at once.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              ignoring: inSettings,
              child: ExcludeSemantics(
                excluding: inSettings,
                child: ExcludeFocus(
                  excluding: inSettings,
                  child: AnimatedOpacity(
                    opacity: inSettings ? 0 : 1,
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 140),
                    curve: Curves.linear,
                    child: FloatingNavBar(
                      mode: mode,
                      libraryActive: location == '/library',
                      mineActive: location == '/mine',
                      hasTrack: hasTrack,
                      isPlaying: isPlaying,
                      isLoading: isLoading,
                      isUnavailable: isUnavailable,
                      onLibrary: () => widget.shell.goBranch(0, initialLocation: true),
                      onMine: () => widget.shell.goBranch(1, initialLocation: true),
                      onCenter: () {
                        if (mode == NavMode.player) {
                          if (!hasTrack || isLoading || isUnavailable) return;
                          unawaited(engine?.togglePlayPause(_request('center')));
                          return;
                        }
                        _openPlayerFromNav();
                      },
                      trackTitle: track?.title ?? '',
                      artworkPath: track?.artworkRef,
                      progress: snapshot.durationMs > 0
                          ? (snapshot.positionMs / snapshot.durationMs).clamp(0.0, 1.0).toDouble()
                          : 0.0,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_discFlying && flight.destinationRect != null)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _discFlightController,
                  builder: (context, _) {
                    final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
                    if (stackBox == null || !stackBox.hasSize) {
                      return const SizedBox.shrink();
                    }
                    final t = _playerEntryCurve.transform(_discFlightController.value);
                    final destinationGlobal = flight.destinationRect!;
                    final destinationTopLeft = stackBox.globalToLocal(destinationGlobal.topLeft);
                    final destination = destinationTopLeft & destinationGlobal.size;
                    final media = MediaQuery.of(context);
                    final source = Rect.fromLTWH(
                      stackBox.size.width / 2 - navDiscSize / 2,
                      stackBox.size.height -
                          (navBottomGap + media.viewPadding.bottom) -
                          navShellHeight +
                          navDiscTop,
                      navDiscSize,
                      navDiscSize,
                    );
                    final rect = Rect.lerp(source, destination, t)!;
                    return Stack(
                      children: [
                        Positioned.fromRect(
                          rect: rect,
                          child: PlayerDiscFlightVisual(
                            key: navDiscFlightKey,
                            size: rect.width,
                            progress: t,
                            playing: isPlaying,
                            artworkPath: track?.artworkRef,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
