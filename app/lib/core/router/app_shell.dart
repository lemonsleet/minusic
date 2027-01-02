import 'package:minusic/features/settings/data/app_settings_repository.dart';

import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/router/player_open_route.dart';
import 'package:minusic/core/theme/mist_background.dart';
import 'package:minusic/features/player/ui/player_disc_flight.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/library/ui/immersive_detail_scaffold.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/shared/widgets/floating_nav_bar.dart';
import 'package:minusic/ui/haptics.dart';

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

class _AppShellState extends ConsumerState<AppShell> {
  bool _pushQueued = false;
  var _localPlayerRoutes = 0;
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
    AppHaptics.selectionClick();

    // Push Now Playing directly onto the active branch Navigator (above the
    // shell's outer GoRouter context). context.push/go from AppShell's context
    // on device intermittently left PlayerPage mounted yet unpresented under
    // heavy library scan refreshListenable churn; a direct branch Navigator
    // push is synchronous into that Navigator's Overlay and preserves the
    // underlying page (track detail, favorites, library or mine) on pop.
    final isMine = widget.location.startsWith('/mine');
    final branchNav = (isMine ? mineBranchNavigatorKey : libraryBranchNavigatorKey).currentState;
    if (branchNav == null) {
      unawaited(context.push('$prefix/player'));
      return;
    }
    setState(() => _localPlayerRoutes += 1);
    final route = buildMiniDiscPlayerRoute(
      origin: switch (widget.location) {
        '/library' => PlayerTabOrigin.library,
        '/mine' => PlayerTabOrigin.mine,
        _ => null,
      },
      reducedMotion: !animate,
      standard: ref.read(appSettingsProvider).value?.motionLevel == MotionLevel.standard,
    );
    branchNav.push(route);
    var cleanedUp = false;
    void onStatus(AnimationStatus status) {
      // Release at dismissed so the real mini disc mounts in the very frame
      // the route leaves the overlay, never a frame after the flight disc.
      if (status != AnimationStatus.dismissed || cleanedUp) return;
      cleanedUp = true;
      route.animation?.removeStatusListener(onStatus);
      if (!mounted) return;
      setState(() => _localPlayerRoutes = (_localPlayerRoutes - 1).clamp(0, 999));
    }

    route.animation?.addStatusListener(onStatus);
    route.completed.whenComplete(() {
      onStatus(AnimationStatus.dismissed);
    });
  }

  @override
  Widget build(BuildContext context) {
    final engine = ref.watch(playbackEngineProvider).value;
    final snapshot =
        ref.watch(playbackSnapshotProvider).value ?? engine?.snapshot ?? const PlaybackSnapshot();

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
    return Scaffold(
      // P0: tabbar must NOT ride up with the soft keyboard. Keeping body
      // size independent of viewInsets leaves the bottom nav anchored at the
      // physical screen bottom (covered by keyboard), while EditableText's
      // own viewInsets handling keeps focused inputs visible.
      resizeToAvoidBottomInset: false,
      extendBody: true,
      body: Stack(
        children: [
          Positioned.fill(child: widget.shell),
          if (mode == NavMode.tabbar)
            Positioned.fill(
              child: ValueListenableBuilder<int>(
                valueListenable: immersiveNav,
                builder: (_, count, _) => count == 0 ? const TabBarVeil() : const SizedBox.shrink(),
              ),
            ),
          // MOTION.md 设置页小唱片显隐: 140ms opacity, hidden side is
          // non-focusable / non-tappable / excluded from semantics at once.
          ValueListenableBuilder<int>(
            valueListenable: immersiveNav,
            builder: (context, immersiveCount, _) {
              // PlayerPage draws the single unified bottom control row (the
              // original mini-disc anchor turned into the 68dp play/pause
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
                          onCenter: _openPlayerFromNav,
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
        ],
      ),
    );
  }
}
