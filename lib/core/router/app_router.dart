import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_provider.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/pending_screen.dart';
import '../../features/library/album_screen.dart';
import '../../features/library/artist_screen.dart';
import '../../features/library/library_screen.dart';
import '../../features/player/mini_player.dart';
import '../../features/player/player_screen.dart';
import '../../features/playlist/playlist_screen.dart';
import '../../features/settings/settings_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final isAuthenticated = ref.watch(isAuthenticatedProvider);
  final isApproved = ref.watch(isApprovedProvider);

  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final loc = state.matchedLocation;

      if (!isAuthenticated) {
        return loc == '/login' ? null : '/login';
      }

      // 인증됨 but 미승인 → 대기 화면
      if (!isApproved) {
        return loc == '/pending' ? null : '/pending';
      }

      // 인증 + 승인 완료 → 로그인/대기 화면이면 홈으로
      if (loc == '/login' || loc == '/pending') return '/';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/pending',
        builder: (context, state) => const PendingApprovalScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) {
          return _ShellWithMiniPlayer(child: child);
        },
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => LibraryScreen(
              initialGenreName: state.uri.queryParameters['genreName'],
            ),
          ),
          GoRoute(
            path: '/artists/:id',
            builder: (context, state) => ArtistScreen(
              artistId: state.pathParameters['id']!,
            ),
          ),
          GoRoute(
            path: '/albums/:id',
            builder: (context, state) => AlbumScreen(
              albumId: state.pathParameters['id']!,
            ),
          ),
          GoRoute(
            path: '/playlists/:id',
            builder: (context, state) => PlaylistScreen(
              playlistId: state.pathParameters['id']!,
              playlistName:
                  state.uri.queryParameters['name'] ?? '플레이리스트',
            ),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/player',
        builder: (context, state) => const PlayerScreen(),
      ),
    ],
  );
});

class _ShellWithMiniPlayer extends StatelessWidget {
  final Widget child;

  const _ShellWithMiniPlayer({required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: const MiniPlayer(),
    );
  }
}
