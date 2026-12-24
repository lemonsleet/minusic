import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/router/app_shell.dart';
import 'package:minusic/core/startup/startup_controller.dart';
import 'package:minusic/features/collections/ui/mine_page.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/features/library/ui/track_info_page.dart';
import 'package:minusic/features/onboarding/ui/onboarding_page.dart';
import 'package:minusic/features/player/ui/player_page.dart';

GoRouter createAppRouter({required Ref ref, required Listenable refreshListenable}) {
  Page<void> buildPlayerPage(GoRouterState state) {
    final reduceMotion =
        WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    return CustomTransitionPage<void>(
      key: state.pageKey,
      transitionDuration: Duration(milliseconds: reduceMotion ? 100 : 260),
      reverseTransitionDuration: Duration(milliseconds: reduceMotion ? 100 : 220),
      child: const PlayerPage(),
      transitionsBuilder: (context, animation, secondary, child) {
        final reduced = MediaQuery.disableAnimationsOf(context);
        final curved = CurvedAnimation(parent: animation, curve: const Cubic(0.23, 1, 0.32, 1));
        return AnimatedBuilder(
          animation: curved,
          builder: (context, inner) => Opacity(
            opacity: curved.value.clamp(0, 1),
            child: Transform.translate(
              offset: Offset(0, reduced ? 0 : 16 * (1 - curved.value)),
              child: inner,
            ),
          ),
          child: child,
        );
      },
    );
  }

  GoRoute branchRoute(String rootPath, Widget rootPage) => GoRoute(
    path: rootPath,
    builder: (context, state) => rootPage,
    routes: [
      GoRoute(path: 'player', pageBuilder: (context, state) => buildPlayerPage(state)),
      GoRoute(
        path: 'tracks/:trackId',
        builder: (context, state) => TrackInfoPage(trackId: state.pathParameters['trackId']!),
      ),
    ],
  );

  return GoRouter(
    initialLocation: '/startup',
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final startup = ref.read(startupControllerProvider);
      final path = state.matchedLocation;
      if (path == '/startup') {
        if (startup.showLibrary) return '/library';
        if (!startup.isResolving) return '/onboarding';
        return null;
      }
      if (!startup.showLibrary && path != '/onboarding') return '/onboarding';
      if (startup.showLibrary && path == '/onboarding') return '/library';
      return null;
    },
    routes: [
      GoRoute(
        path: '/startup',
        builder: (context, state) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const Scaffold(body: OnboardingPage()),
      ),
      GoRoute(path: '/player', redirect: (context, state) => '/library/player'),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell, location: state.uri.path),
        branches: [
          StatefulShellBranch(routes: [branchRoute('/library', const LibraryPage())]),
          StatefulShellBranch(routes: [branchRoute('/mine', const MinePage())]),
        ],
      ),
    ],
  );
}
