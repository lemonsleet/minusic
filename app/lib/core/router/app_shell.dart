import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/router/player_open_route.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/library/ui/immersive_detail_scaffold.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/ui/player_disc_flight.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/shared/widgets/floating_nav_bar.dart';
import 'package:minusic/ui/haptics.dart';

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
  bool _pushQueued = false;
  var _discFlying = false;
  var _flightStarted = false;
  var _localPlayerRoutes = 0;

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

  /// Mini-disc tap behavior (2026-12-30 maintainer rule, supersedes the
  /// 2026-12-29 pure-enter decision B):
  /// - no current track / empty queue: start all music in current mode, then
  ///   open Now Playing (empty library still opens empty player + toast);
  /// - paused with a track: resume explicitly, then open Now Playing;
  /// - error / deviceLost: retry current, then open Now Playing;
  /// - playing: open Now Playing only (never pauses);
  /// - loading / seeking: do not re-submit play commands, still open page.
  void _onMiniDiscTap({
    required bool hasTrack,
    required bool isPlaying,
    required bool isLoading,
    required bool isUnavailable,
    required PlaybackStatus status,
  }) {
    // Open Now Playing first and independently of playback command outcome.
    _openPlayerFromNav();
    if (isLoading) return;
    if (!hasTrack) {
      AppHaptics.mediumImpact();
      unawaited(_runPlaybackSafely(_startAllMusic()));
    } else if (isUnavailable ||
        status == PlaybackStatus.error ||
        status == PlaybackStatus.deviceLost) {
      final engine = ref.read(playbackEngineProvider).value;
      AppHaptics.mediumImpact();
      unawaited(_runPlaybackSafely(engine?.retryCurrent(_request('mini-retry'))));
    } else if (!isPlaying) {
      final engine = ref.read(playbackEngineProvider).value;
      AppHaptics.mediumImpact();
      unawaited(_runPlaybackSafely(engine?.playExplicit(_request('mini-resume'))));
    }
  }

  Future<void> _runPlaybackSafely(Future<Object?>? command) async {
    if (command == null) return;
    try {
      await command;
    } catch (error) {
      debugPrint('[minusic] mini-disc playback command failed: $error');
    }
  }

  Future<void> _startAllMusic() async {
    final mode = ref.read(playbackEngineProvider).value?.snapshot.mode;
    await playAllMusicFromLibrary(context, mode: mode);
  }

  void _openPlayerFromNav() {
    // Frame-level re-entrancy guard: ignores duplicate taps in the same frame
    // burst, resets on the next frame (never holds for route lifetime / pop).
    if (_pushQueued) return;
    _pushQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pushQueued = false;
    });
    final prefix = widget.location.startsWith('/mine') ? '/mine' : '/library';
    final animate = !MediaQuery.disableAnimationsOf(context);
    if (animate) _beginDiscFlight();

    // Push Now Playing directly onto the active branch Navigator (above the
    // shell's outer GoRouter context). context.push/go from AppShell's context
    // on device intermittently left PlayerPage mounted yet unpresented under
    // heavy library scan refreshListenable churn; a direct branch Navigator
    // push is synchronous into that Navigator's Overlay and preserves the
    // underlying page (track detail, favorites, library or mine) on pop.
    final isMine = widget.location.startsWith('/mine');
    final branchNav = (isMine ? mineBranchNavigatorKey : libraryBranchNavigatorKey).currentState;
    if (branchNav == null) {
      if (_discFlying) _finishDiscFlight();
      unawaited(context.push('$prefix/player'));
      return;
    }
    setState(() => _localPlayerRoutes += 1);
    final route = buildMiniDiscPlayerRoute(discFlight: animate, reducedMotion: !animate);
    branchNav.push(route).whenComplete(() {
      if (!mounted) return;
      setState(() => _localPlayerRoutes = (_localPlayerRoutes - 1).clamp(0, 999));
      if (_discFlying) _finishDiscFlight();
    });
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
    final inPlayer =
        RegExp(r'^/(library|mine)/player$').hasMatch(location) || _localPlayerRoutes > 0;
    final root = location == '/library' || location == '/mine';
    final mode = inPlayer ? NavMode.player : (root ? NavMode.tabbar : NavMode.fab);
    // Every settings page (home and all subpages) hides the nav and the
    // mini disc; settings content uses 32dp + viewPadding.bottom at the bottom.
    final inSettings = RegExp(r'^/(library|mine)/settings(/|$)').hasMatch(location);
    final inSources = RegExp(r'^/(library|mine)/sources$').hasMatch(location);
    // Immersive multi-select and the track editor also hide the nav/mini disc.
    final immersiveNav = ref.watch(immersiveNavHiddenProvider);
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
      // P0: tabbar must NOT ride up with the soft keyboard. Keeping body
      // size independent of viewInsets leaves the bottom nav anchored at the
      // physical screen bottom (covered by keyboard), while EditableText's
      // own viewInsets handling keeps focused inputs visible.
      resizeToAvoidBottomInset: false,
      extendBody: true,
      body: Stack(
        key: _stackKey,
        children: [
          Positioned.fill(child: widget.shell),
          // MOTION.md 设置页小唱片显隐: 140ms opacity, hidden side is
          // non-focusable / non-tappable / excluded from semantics at once.
          ValueListenableBuilder<int>(
            valueListenable: immersiveNav,
            builder: (context, immersiveCount, _) {
              // PlayerPage draws the single unified bottom control row (the
              // original mini-disc anchor turned into the 56dp play/pause
              // button). Not building shell nav here avoids a second hidden
              // FloatingNavBar duplicating navCenterKey/navPlayerButtonKey.
              if (inPlayer) return Positioned.fill(child: const SizedBox.shrink());
              final hideNav = inSettings || inSources || immersiveCount > 0;
              return Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: IgnorePointer(
                  ignoring: hideNav,
                  child: ExcludeSemantics(
                    excluding: hideNav,
                    child: ExcludeFocus(
                      excluding: hideNav,
                      child: AnimatedOpacity(
                        opacity: hideNav ? 0 : 1,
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
                          onLibrary: () {
                            if (widget.shell.currentIndex != 0) {
                              AppHaptics.selectionClick();
                            }
                            widget.shell.goBranch(0, initialLocation: true);
                          },
                          onMine: () {
                            if (widget.shell.currentIndex != 1) {
                              AppHaptics.selectionClick();
                            }
                            widget.shell.goBranch(1, initialLocation: true);
                          },
                          onCenter: () {
                            _onMiniDiscTap(
                              hasTrack: hasTrack,
                              isPlaying: isPlaying,
                              isLoading: isLoading,
                              isUnavailable: isUnavailable,
                              status: snapshot.status,
                            );
                          },
                          trackTitle: track?.title ?? '',
                          artworkPath: track?.artworkRef,
                          progress: snapshot.durationMs > 0
                              ? (snapshot.positionMs / snapshot.durationMs)
                                    .clamp(0.0, 1.0)
                                    .toDouble()
                              : 0.0,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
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
