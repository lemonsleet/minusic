import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/library/ui/immersive_detail_scaffold.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/ui/player_disc_flight.dart';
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

  /// Any page other than the player opens Now Playing only: tapping
  /// the mini disc never resumes playback or starts all music
  /// (lemon decision B, pure enter-page).
  void _openPlayerFromNav() {
    if (_openingPlayer) return;
    _openingPlayer = true;
    final prefix = widget.location.startsWith('/mine') ? '/mine' : '/library';
    final animate = !MediaQuery.disableAnimationsOf(context);
    if (animate) _beginDiscFlight();
    Future<void> open() async {
      try {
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
    final inPlayer = RegExp(r'^/(library|mine)/player$').hasMatch(location);
    final root = location == '/library' || location == '/mine';
    final mode = inPlayer ? NavMode.player : (root ? NavMode.tabbar : NavMode.fab);
    // Every settings page (home and all subpages) hides the nav and the
    // mini disc; settings content uses 32dp + viewPadding.bottom at the bottom.
    final inSettings = RegExp(r'^/(library|mine)/settings(/|$)').hasMatch(location);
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
              final hideNav = inSettings || immersiveCount > 0;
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
