// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/features/player/ui/player_page.dart';
import 'package:minusic/features/player/ui/player_disc_flight.dart';

/// Stable Navigator keys for the two top-level shell branches so shell chrome
/// (the bottom mini disc) can push Now Playing directly onto the active branch's
/// Navigator stack.
final libraryBranchNavigatorKey = GlobalKey<NavigatorState>();
final mineBranchNavigatorKey = GlobalKey<NavigatorState>();

PageRoute<void> buildMiniDiscPlayerRoute({
  required bool reducedMotion,
  bool standard = false,
  PlayerTabOrigin? origin,
}) {
  final duration = reducedMotion
      ? Duration.zero
      : standard
      ? playerStandardEnterDuration
      : playerEnterDuration;
  return _PlayerRoute(RouteSettings(arguments: origin), duration);
}

class PlayerRoutePage extends Page<void> {
  const PlayerRoutePage({required super.key, required this.duration});
  final Duration duration;

  @override
  Route<void> createRoute(BuildContext context) => _PlayerRoute(this, duration);
}

class _PlayerRoute extends PageRouteBuilder<void> {
  _PlayerRoute(RouteSettings settings, Duration duration)
    : super(
        settings: settings,
        opaque: false,
        transitionDuration: duration,
        reverseTransitionDuration: duration,
        pageBuilder: (context, animation, secondaryAnimation) => const PlayerPage(),
      );

  // Keep the previous route painted without driving its horizontal underlay.
  @override
  bool canTransitionFrom(TransitionRoute<dynamic> previousRoute) => false;
}
