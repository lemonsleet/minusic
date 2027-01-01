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
  return PageRouteBuilder<void>(
    settings: RouteSettings(arguments: origin),
    transitionDuration: reducedMotion
        ? Duration.zero
        : standard
        ? playerStandardEnterDuration
        : playerEnterDuration,
    reverseTransitionDuration: reducedMotion
        ? Duration.zero
        : standard
        ? const Duration(milliseconds: 180)
        : playerExitDuration,
    pageBuilder: (context, animation, secondaryAnimation) => const PlayerPage(),
    transitionsBuilder: (_, _, _, child) => child,
  );
}
