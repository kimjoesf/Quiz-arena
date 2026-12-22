import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/question_pack.dart';
import '../../features/auth/auth_view_model.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/recover_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/competition/competition_routes.dart';
import '../../features/home/home_screen.dart';
import '../../features/packs/pack_editor_screen.dart';
import '../../features/packs/packs_screen.dart';
import '../../features/packs/shared_packs_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/quiz/quiz_result.dart';
import '../../features/quiz/quiz_config.dart';
import '../../features/quiz/quiz_screen.dart';
import '../../features/quiz/results_screen.dart';
import '../../features/quiz/setup_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../theme/app_theme.dart';
import 'route_names.dart';

const _authPages = [RouteNames.login, RouteNames.register, RouteNames.recover];

// The redirect decides where the user may go:
//  * while the saved session is being restored -> splash ('/'),
//  * signed out -> login, register or recover only,
//  * signed in or guest -> not back to splash or login (go to home).
// refreshListenable re-runs it whenever AuthViewModel changes.
GoRouter createRouter(AuthViewModel auth) => GoRouter(
  initialLocation: RouteNames.splash,
  refreshListenable: auth,
  redirect: (context, state) {
    final path = state.matchedLocation;
    if (auth.status == AuthStatus.unknown) {
      return path == RouteNames.splash ? null : RouteNames.splash;
    }
    if (auth.status == AuthStatus.signedOut) {
      return _authPages.contains(path) ? null : RouteNames.login;
    }
    return (path == RouteNames.splash || _authPages.contains(path))
        ? RouteNames.home
        : null;
  },
  routes: [
    GoRoute(path: RouteNames.splash, builder: (_, _) => const SplashScreen()),
    GoRoute(path: RouteNames.login, builder: (_, _) => const LoginScreen()),
    GoRoute(
      path: RouteNames.register,
      builder: (_, _) => const RegisterScreen(),
    ),
    GoRoute(path: RouteNames.recover, builder: (_, _) => const RecoverScreen()),

    ShellRoute(
      builder: (context, state, child) =>
          _MainShell(location: state.uri.path, child: child),
      routes: [
        GoRoute(path: RouteNames.home, builder: (_, _) => const HomeScreen()),
        ...competitionRoutes(),
        GoRoute(
          path: RouteNames.profile,
          builder: (_, _) => const ProfileScreen(),
        ),
        GoRoute(
          path: RouteNames.settings,
          builder: (_, _) => const SettingsScreen(),
        ),
      ],
    ),

    GoRoute(
      path: RouteNames.setup,
      builder: (context, _) => _setup(context, QuizMode.solo),
    ),
    GoRoute(
      path: RouteNames.dailySetup,
      builder: (context, _) => _setup(context, QuizMode.daily),
    ),
    GoRoute(
      path: RouteNames.passAndPlay,
      builder: (context, _) => _setup(context, QuizMode.passPlay),
    ),
    GoRoute(path: RouteNames.packs, builder: (_, _) => const PacksScreen()),
    GoRoute(
      path: RouteNames.sharedPacks,
      builder: (_, _) => const SharedPacksScreen(),
    ),
    GoRoute(
      path: RouteNames.editPack,
      builder: (_, state) {
        final pack = state.extra;
        return PackEditorScreen(pack: pack is QuestionPack ? pack : null);
      },
    ),
    GoRoute(
      path: RouteNames.quiz,
      redirect: (_, state) =>
          state.extra is QuizConfig ? null : RouteNames.setup,
      builder: (context, state) {
        final config = state.extra! as QuizConfig;
        return QuizScreen(
          config: config,
          onResults: (result) =>
              context.pushReplacement(RouteNames.results, extra: result),
        );
      },
    ),
    GoRoute(
      path: RouteNames.results,
      redirect: (_, state) =>
          state.extra is QuizResult ? null : RouteNames.setup,
      builder: (context, state) {
        final result = state.extra! as QuizResult;
        return ResultsScreen(
          result: result,
          onReplay: () =>
              context.pushReplacement(RouteNames.quiz, extra: result.config),
          onSetup: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(RouteNames.home);
            }
          },
        );
      },
    ),
  ],
);

Widget _setup(BuildContext context, QuizMode mode) => SetupScreen(
  mode: mode,
  onStart: (config) => context.push(RouteNames.quiz, extra: config),
);

class _MainShell extends StatelessWidget {
  const _MainShell({required this.location, required this.child});
  final String location;
  final Widget child;

  static const paths = [
    RouteNames.home,
    RouteNames.arena,
    RouteNames.leaderboards,
    RouteNames.profile,
    RouteNames.settings,
  ];

  @override
  Widget build(BuildContext context) {
    final index = paths.indexWhere(
      (path) => location == path || location.startsWith('$path/'),
    );
    final selected = index < 0 ? 0 : index;

    void select(int value) => context.go(paths[value]);

    const destinations = [
      NavigationDestination(
        icon: Icon(Icons.home_outlined),
        selectedIcon: Icon(Icons.home_rounded),
        label: 'Home',
      ),
      NavigationDestination(
        icon: Icon(Icons.sports_mma_outlined),
        selectedIcon: Icon(Icons.sports_mma_rounded),
        label: 'Arena',
      ),
      NavigationDestination(
        icon: Icon(Icons.leaderboard_outlined),
        selectedIcon: Icon(Icons.leaderboard_rounded),
        label: 'Leaderboards',
      ),
      NavigationDestination(
        icon: Icon(Icons.person_outline),
        selectedIcon: Icon(Icons.person_rounded),
        label: 'Profile',
      ),
      NavigationDestination(
        icon: Icon(Icons.settings_outlined),
        selectedIcon: Icon(Icons.settings_rounded),
        label: 'Settings',
      ),
    ];

    return Scaffold(
      body: context.isWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: selected,
                  onDestinationSelected: select,
                  labelType: NavigationRailLabelType.all,
                  destinations: [
                    for (final d in destinations)
                      NavigationRailDestination(
                        icon: d.icon,
                        selectedIcon: d.selectedIcon,
                        label: Text(d.label),
                      ),
                  ],
                ),
                Expanded(child: child),
              ],
            )
          : child,
      bottomNavigationBar: context.isWide
          ? null
          : NavigationBar(
              selectedIndex: selected,
              onDestinationSelected: select,
              destinations: destinations,
            ),
    );
  }
}
