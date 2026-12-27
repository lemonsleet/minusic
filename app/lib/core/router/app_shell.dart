import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/shared/widgets/floating_nav_bar.dart';
import 'package:minusic/features/library/ui/library_controller.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell, required this.location});

  final StatefulNavigationShell shell;
  final String location;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  var _serial = 0;
  var _openingPlayer = false;

  String _request(String prefix) => 'shell-$prefix-${++_serial}';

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
    final inPlayer = location.endsWith('/player');
    final root = location == '/library' || location == '/mine';
    final mode = inPlayer ? NavMode.player : (root ? NavMode.root : NavMode.fab);
    final inSettings = location.endsWith('/settings');

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          Positioned.fill(child: widget.shell),
          if (!inSettings)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: FloatingNavBar(
                mode: mode,
                libraryActive: location == '/library',
                mineActive: location == '/mine',
                hasTrack: snapshot.currentTrackId != null,
                isPlaying: snapshot.status == PlaybackStatus.playing,
                isLoading:
                    snapshot.status == PlaybackStatus.loading ||
                    snapshot.status == PlaybackStatus.seeking,
                isUnavailable:
                    snapshot.status == PlaybackStatus.error ||
                    snapshot.status == PlaybackStatus.deviceLost,
                onLibrary: () => widget.shell.goBranch(0, initialLocation: true),
                onMine: () => widget.shell.goBranch(1, initialLocation: true),
                onHome: () => context.go('/library'),
                onPrevious: () => unawaited(engine?.previous(_request('previous'))),
                onNext: () => unawaited(engine?.next(_request('next'))),
                onCenter: () {
                  if (mode == NavMode.root) {
                    if (_openingPlayer) return;
                    _openingPlayer = true;
                    final prefix = location.startsWith('/mine') ? '/mine' : '/library';
                    unawaited(
                      context.push('$prefix/player').whenComplete(() {
                        if (mounted) _openingPlayer = false;
                      }),
                    );
                  } else {
                    unawaited(engine?.togglePlayPause(_request('center')));
                  }
                },
                trackTitle: track?.title ?? '',
                artworkPath: track?.artworkRef,
                progress: snapshot.durationMs > 0
                    ? (snapshot.positionMs / snapshot.durationMs).clamp(0.0, 1.0).toDouble()
                    : 0.0,
              ),
            ),
        ],
      ),
    );
  }
}
