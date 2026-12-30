// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/features/player/ui/player_page.dart';

/// Stable Navigator keys for the two top-level shell branches so shell chrome
/// (the bottom mini disc) can push Now Playing directly onto the active branch's
/// Navigator stack.
final libraryBranchNavigatorKey = GlobalKey<NavigatorState>();
final mineBranchNavigatorKey = GlobalKey<NavigatorState>();

/// Matches MOTION.md / buildPlayerPage entry curve and duration (260ms entry,
/// 220ms reverse, Cubic(0.23,1,0.32,1), 28dp lift when not flying the disc).
/// Pushed imperatively onto the branch Navigator so it stays above the current
/// branch page (detail/library/mine) in the stack and pops back to that page.
PageRoute<void> buildMiniDiscPlayerRoute({required bool discFlight, required bool reducedMotion}) {
  return PageRouteBuilder<void>(
    opaque: true,
    transitionDuration: Duration(milliseconds: reducedMotion ? 100 : 260),
    reverseTransitionDuration: Duration(milliseconds: reducedMotion ? 100 : 220),
    pageBuilder: (context, animation, secondaryAnimation) => const PlayerPage(),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      final curved = CurvedAnimation(parent: animation, curve: const Cubic(0.23, 1, 0.32, 1));
      return AnimatedBuilder(
        animation: curved,
        builder: (context, inner) => Opacity(
          opacity: curved.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (reducedMotion || discFlight) ? 0 : 28 * (1 - curved.value)),
            child: inner,
          ),
        ),
        child: child,
      );
    },
  );
}
