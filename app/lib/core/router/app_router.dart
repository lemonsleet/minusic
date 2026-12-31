// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/router/app_shell.dart';
import 'package:minusic/core/router/page_transitions.dart';
import 'package:minusic/core/router/player_open_route.dart';
import 'package:minusic/core/router/tab_slide_container.dart';
import 'package:minusic/core/startup/startup_controller.dart';
import 'package:minusic/features/collections/ui/add_songs_page.dart';
import 'package:minusic/features/collections/ui/favorites_page.dart';
import 'package:minusic/features/collections/ui/mine_page.dart';
import 'package:minusic/features/collections/ui/playlist_detail_page.dart';
import 'package:minusic/features/collections/ui/recent_page.dart';
import 'package:minusic/features/library/ui/albums_page.dart';
import 'package:minusic/features/library/ui/artist_detail_page.dart';
import 'package:minusic/features/library/ui/artists_page.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/features/library/ui/search_page.dart';
import 'package:minusic/features/library/ui/sources_page.dart';
import 'package:minusic/features/library/ui/track_edit_page.dart';
import 'package:minusic/features/library/ui/track_info_page.dart';
import 'package:minusic/features/onboarding/ui/onboarding_page.dart';
import 'package:minusic/features/backup/ui/backup_page.dart';
import 'package:minusic/features/backup/ui/restore_page.dart';
import 'package:minusic/features/player/ui/player_disc_flight.dart';
import 'package:minusic/features/player/ui/player_page.dart';
import 'package:minusic/features/settings/ui/about_page.dart';
import 'package:minusic/features/settings/ui/appearance_page.dart';
import 'package:minusic/features/settings/ui/playback_settings_page.dart';
import 'package:minusic/features/settings/ui/settings_page.dart';

GoRouter createAppRouter({required Ref ref, required Listenable refreshListenable}) {
  // Startup/onboarding only: 180ms ease-out fade; reduced-motion direct replace.
  Page<void> fadePage(GoRouterState state, Widget child) {
    final reduced =
        WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    return CustomTransitionPage<void>(
      key: state.pageKey,
      transitionDuration: Duration(milliseconds: reduced ? 0 : 180),
      reverseTransitionDuration: Duration(milliseconds: reduced ? 0 : 180),
      child: child,
      transitionsBuilder: (context, animation, secondary, child) {
        // PageBackdrop keeps branch roots opaque while a child route slides
        // over them; the underlay half reacts to a push above the root.
        final page = PageBackdrop(child: child);
        if (MediaQuery.disableAnimationsOf(context)) return page;
        final faded = FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: page,
        );
        return buildLayeredUnderlay(context, secondary, faded);
      },
    );
  }

  Page<void> buildPlayerPage(GoRouterState state) {
    final reduceMotion =
        WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    final discFlight = ref.read(playerDiscFlightProvider).active;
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
              offset: Offset(0, (reduced || discFlight) ? 0 : 28 * (1 - curved.value)),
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
    // Branch roots fade in (startup/onboarding contract); Tab switches slide
    // horizontally via TabSlideContainer. Child routes use layered pages.
    pageBuilder: (context, state) => fadePage(state, rootPage),
    routes: [
      GoRoute(path: 'player', pageBuilder: (context, state) => buildPlayerPage(state)),
      GoRoute(
        path: 'tracks/:trackId',
        pageBuilder: (context, state) =>
            buildLayeredPage(state, TrackInfoPage(trackId: state.pathParameters['trackId']!)),
        routes: [
          GoRoute(
            path: 'edit',
            pageBuilder: (context, state) =>
                buildLayeredPage(state, TrackEditPage(trackId: state.pathParameters['trackId']!)),
          ),
        ],
      ),
      GoRoute(
        path: 'artists',
        pageBuilder: (context, state) => buildLayeredPage(state, const ArtistsPage()),
      ),
      GoRoute(
        path: 'artists/:artistId',
        pageBuilder: (context, state) =>
            buildLayeredPage(state, ArtistDetailPage(artistId: state.pathParameters['artistId']!)),
      ),
      GoRoute(
        path: 'albums',
        pageBuilder: (context, state) => buildLayeredPage(state, const AlbumsPage()),
      ),
      GoRoute(
        path: 'albums/unknown',
        pageBuilder: (context, state) =>
            buildLayeredPage(state, const AlbumDetailPage(albumName: null)),
      ),
      GoRoute(
        path: 'albums/name/:albumName',
        pageBuilder: (context, state) =>
            buildLayeredPage(state, AlbumDetailPage(albumName: state.pathParameters['albumName']!)),
      ),
      GoRoute(
        path: 'search',
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: SearchPage(
            initialScrollOffset: state.extra is double ? state.extra! as double : 0,
          ),
        ),
      ),
      GoRoute(
        path: 'settings',
        pageBuilder: (context, state) => buildLayeredPage(state, const SettingsPage()),
        routes: [
          GoRoute(
            path: 'appearance',
            pageBuilder: (context, state) => buildLayeredPage(state, const AppearancePage()),
          ),
          GoRoute(
            path: 'playback',
            pageBuilder: (context, state) => buildLayeredPage(state, const PlaybackSettingsPage()),
          ),
          GoRoute(
            path: 'about',
            pageBuilder: (context, state) => buildLayeredPage(state, const AboutPage()),
          ),
          GoRoute(
            path: 'backup',
            pageBuilder: (context, state) => buildLayeredPage(state, const BackupPage()),
          ),
          GoRoute(
            path: 'restore',
            pageBuilder: (context, state) => buildLayeredPage(state, const RestorePage()),
          ),
        ],
      ),
      GoRoute(
        path: 'sources',
        pageBuilder: (context, state) => buildLayeredPage(state, const SourcesPage()),
      ),
      GoRoute(
        path: 'favorites',
        pageBuilder: (context, state) => buildLayeredPage(state, const FavoritesPage()),
      ),
      GoRoute(
        path: 'recent',
        pageBuilder: (context, state) => buildLayeredPage(state, const RecentPage()),
      ),
      GoRoute(
        path: 'playlists/:playlistId',
        pageBuilder: (context, state) => buildLayeredPage(
          state,
          PlaylistDetailPage(playlistId: state.pathParameters['playlistId']!),
        ),
        routes: [
          GoRoute(
            path: 'add-songs',
            pageBuilder: (context, state) => buildLayeredPage(
              state,
              AddSongsPage(
                playlistId: state.pathParameters['playlistId']!,
                playlistName: state.extra as String?,
              ),
            ),
          ),
        ],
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
        pageBuilder: (context, state) =>
            fadePage(state, const Scaffold(body: Center(child: CircularProgressIndicator()))),
      ),
      GoRoute(
        path: '/onboarding',
        pageBuilder: (context, state) => fadePage(state, const Scaffold(body: OnboardingPage())),
      ),
      GoRoute(
        path: '/player',
        redirect: (context, state) => '${ref.read(lastBranchProvider)}/player',
      ),
      StatefulShellRoute(
        builder: (context, state, shell) => AppShell(shell: shell, location: state.uri.path),
        navigatorContainerBuilder: (context, shell, children) =>
            TabSlideContainer(currentIndex: shell.currentIndex, children: children),
        branches: [
          StatefulShellBranch(
            navigatorKey: libraryBranchNavigatorKey,
            routes: [branchRoute('/library', const LibraryPage())],
          ),
          StatefulShellBranch(
            navigatorKey: mineBranchNavigatorKey,
            routes: [branchRoute('/mine', const MinePage())],
          ),
        ],
      ),
    ],
  );
}
