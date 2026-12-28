// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/router/app_shell.dart';
import 'package:minusic/core/startup/startup_controller.dart';
import 'package:minusic/features/collections/ui/favorites_page.dart';
import 'package:minusic/features/collections/ui/mine_page.dart';
import 'package:minusic/features/collections/ui/playlist_detail_page.dart';
import 'package:minusic/features/collections/ui/playlists_page.dart';
import 'package:minusic/features/collections/ui/recent_page.dart';
import 'package:minusic/features/library/ui/albums_page.dart';
import 'package:minusic/features/library/ui/artist_detail_page.dart';
import 'package:minusic/features/library/ui/artists_page.dart';
import 'package:minusic/features/library/ui/genre_detail_page.dart';
import 'package:minusic/features/library/ui/genres_page.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/features/library/ui/search_page.dart';
import 'package:minusic/features/library/ui/sources_page.dart';
import 'package:minusic/features/library/ui/tag_genres_page.dart';
import 'package:minusic/features/library/ui/track_edit_page.dart';
import 'package:minusic/features/library/ui/track_info_page.dart';
import 'package:minusic/features/onboarding/ui/onboarding_page.dart';
import 'package:minusic/features/backup/ui/backup_page.dart';
import 'package:minusic/features/backup/ui/restore_page.dart';
import 'package:minusic/features/player/ui/player_disc_flight.dart';
import 'package:minusic/features/player/ui/player_page.dart';
import 'package:minusic/features/settings/ui/about_page.dart';
import 'package:minusic/features/settings/ui/appearance_page.dart';
import 'package:minusic/features/settings/ui/settings_page.dart';

GoRouter createAppRouter({required Ref ref, required Listenable refreshListenable}) {
  // MOTION.md 一级页切换: 180ms ease-out fade; reduced-motion direct replace.
  Page<void> fadePage(GoRouterState state, Widget child) {
    final reduced =
        WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    return CustomTransitionPage<void>(
      key: state.pageKey,
      transitionDuration: Duration(milliseconds: reduced ? 0 : 180),
      reverseTransitionDuration: Duration(milliseconds: reduced ? 0 : 180),
      child: child,
      transitionsBuilder: (context, animation, secondary, child) =>
          MediaQuery.disableAnimationsOf(context)
          ? child
          : FadeTransition(
              opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
              child: child,
            ),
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
              offset: Offset(0, (reduced || discFlight) ? 0 : 16 * (1 - curved.value)),
              child: inner,
            ),
          ),
          child: child,
        );
      },
    );
  }

  Page<void> buildEditorPage(GoRouterState state) {
    final reduceMotion =
        WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    final trackId = state.pathParameters['trackId']!;
    return CustomTransitionPage<void>(
      key: state.pageKey,
      transitionDuration: Duration(milliseconds: reduceMotion ? 0 : 180),
      reverseTransitionDuration: Duration(milliseconds: reduceMotion ? 0 : 180),
      child: TrackEditPage(trackId: trackId),
      transitionsBuilder: (context, animation, secondary, child) =>
          MediaQuery.disableAnimationsOf(context)
          ? child
          : FadeTransition(
              opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
              child: child,
            ),
    );
  }

  GoRoute branchRoute(String rootPath, Widget rootPage) => GoRoute(
    path: rootPath,
    pageBuilder: (context, state) => fadePage(state, rootPage),
    routes: [
      GoRoute(path: 'player', pageBuilder: (context, state) => buildPlayerPage(state)),
      GoRoute(
        path: 'tracks/:trackId',
        pageBuilder: (context, state) =>
            fadePage(state, TrackInfoPage(trackId: state.pathParameters['trackId']!)),
        routes: [GoRoute(path: 'edit', pageBuilder: (context, state) => buildEditorPage(state))],
      ),
      GoRoute(
        path: 'artists',
        pageBuilder: (context, state) => fadePage(state, const ArtistsPage()),
      ),
      GoRoute(
        path: 'artists/:artistId',
        pageBuilder: (context, state) =>
            fadePage(state, ArtistDetailPage(artistId: state.pathParameters['artistId']!)),
      ),
      GoRoute(path: 'genres', pageBuilder: (context, state) => fadePage(state, const GenresPage())),
      GoRoute(
        path: 'genres/:genreId',
        pageBuilder: (context, state) =>
            fadePage(state, GenreDetailPage(genreId: state.pathParameters['genreId']!)),
      ),
      GoRoute(
        path: 'tag-genres',
        pageBuilder: (context, state) => fadePage(state, const TagGenresPage()),
      ),
      GoRoute(
        path: 'tag-genres/:tagId',
        pageBuilder: (context, state) =>
            fadePage(state, TagGenreDetailPage(tagId: state.pathParameters['tagId']!)),
      ),
      GoRoute(path: 'albums', pageBuilder: (context, state) => fadePage(state, const AlbumsPage())),
      GoRoute(
        path: 'albums/unknown',
        pageBuilder: (context, state) => fadePage(state, const AlbumDetailPage(albumName: null)),
      ),
      GoRoute(
        path: 'albums/name/:albumName',
        pageBuilder: (context, state) =>
            fadePage(state, AlbumDetailPage(albumName: state.pathParameters['albumName']!)),
      ),
      GoRoute(path: 'search', pageBuilder: (context, state) => fadePage(state, const SearchPage())),
      GoRoute(
        path: 'settings',
        pageBuilder: (context, state) => fadePage(state, const SettingsPage()),
        routes: [
          GoRoute(
            path: 'appearance',
            pageBuilder: (context, state) => fadePage(state, const AppearancePage()),
          ),
          GoRoute(
            path: 'about',
            pageBuilder: (context, state) => fadePage(state, const AboutPage()),
          ),
          GoRoute(
            path: 'backup',
            pageBuilder: (context, state) => fadePage(state, const BackupPage()),
          ),
          GoRoute(
            path: 'restore',
            pageBuilder: (context, state) => fadePage(state, const RestorePage()),
          ),
        ],
      ),
      GoRoute(
        path: 'sources',
        pageBuilder: (context, state) => fadePage(state, const SourcesPage()),
      ),
      GoRoute(
        path: 'favorites',
        pageBuilder: (context, state) => fadePage(state, const FavoritesPage()),
      ),
      GoRoute(path: 'recent', pageBuilder: (context, state) => fadePage(state, const RecentPage())),
      GoRoute(
        path: 'playlists',
        pageBuilder: (context, state) => fadePage(state, const PlaylistsPage()),
      ),
      GoRoute(
        path: 'playlists/:playlistId',
        pageBuilder: (context, state) =>
            fadePage(state, PlaylistDetailPage(playlistId: state.pathParameters['playlistId']!)),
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
