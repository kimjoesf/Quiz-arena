import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/question_pack.dart';
import '../../features/arena/arena_screen.dart';
import '../../features/arena/challenge_detail_screen.dart';
import '../../features/auth/auth_view_model.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/recover_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/leaderboard/leaderboard_screen.dart';
import '../../features/packs/pack_editor_screen.dart';
import '../../features/packs/packs_screen.dart';
import '../../features/packs/shared_packs_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/quiz/quiz_config.dart';
import '../../features/quiz/quiz_screen.dart';
import '../../features/quiz/results_screen.dart';
import '../../features/quiz/setup_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/shared/main_shell.dart';
import '../../features/splash/splash_screen.dart';

const _authRoutes = ['/login', '/register', '/recover'];

// App routes are defined here. The redirect sends users to login or home
// depending on whether they are signed in.
GoRouter createRouter(AuthViewModel auth) => GoRouter(
  initialLocation: '/',
  refreshListenable: auth,
  redirect: (context, state) {
    final path = state.matchedLocation;
    if (auth.status == AuthStatus.unknown) return path == '/' ? null : '/';
    final signedIn = auth.status == AuthStatus.signedIn;
    if (!signedIn) return _authRoutes.contains(path) ? null : '/login';
    return (path == '/' || _authRoutes.contains(path)) ? '/home' : null;
  },
  routes: [
    GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
    GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
    GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
    GoRoute(path: '/recover', builder: (_, _) => const RecoverScreen()),
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => MainShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/arena', builder: (_, _) => const ArenaScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/leaderboard',
              builder: (_, _) => const LeaderboardScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/setup/:mode',
      builder: (_, state) => SetupScreen(
        mode: switch (state.pathParameters['mode']) {
          'passplay' => QuizMode.passPlay,
          'challenge' => QuizMode.challenge,
          _ => QuizMode.solo,
        },
      ),
    ),
    GoRoute(
      path: '/quiz',
      builder: (_, state) {
        final config = state.extra;
        if (config is! QuizConfig) return const MissingRouteStateScreen();
        return QuizScreen(config: config);
      },
    ),
    GoRoute(
      path: '/results',
      builder: (_, state) {
        final result = state.extra;
        if (result is! QuizResult) return const MissingRouteStateScreen();
        return ResultsScreen(result: result);
      },
    ),
    GoRoute(path: '/packs', builder: (_, _) => const PacksScreen()),
    GoRoute(
      path: '/packs/shared',
      builder: (_, _) => const SharedPacksScreen(),
    ),
    GoRoute(
      path: '/packs/edit',
      builder: (_, state) {
        final pack = state.extra;
        return PackEditorScreen(pack: pack is QuestionPack ? pack : null);
      },
    ),
    GoRoute(
      path: '/challenge/:id',
      builder: (_, state) =>
          ChallengeDetailScreen(challengeId: state.pathParameters['id']!),
    ),
    GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
  ],
);

class MissingRouteStateScreen extends StatelessWidget {
  const MissingRouteStateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('This page is no longer available.'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.go('/home'),
              child: const Text('Back to home'),
            ),
          ],
        ),
      ),
    );
  }
}